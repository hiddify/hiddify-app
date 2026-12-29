import Foundation
import HiddifyCore
import NetworkExtension
import notify
import os
import os.log

// Packet tunnel provider, following sing-box-for-apple's Library/Network/ExtensionProvider.swift,
// adapted to Hiddify's model: the extension only sets up hiddify-core with its gRPC server
// (HiddifyCore.setupWithPlatform); the app then starts the core through gRPC. Only when the system starts the
// tunnel (Always-on, or the switch in the iOS Settings) does the extension start the core itself.
open class ExtensionProvider: NEPacketTunnelProvider {
    public static let errorFile = FilePath.workingDirectory.appendingPathComponent("network_extension_error.log")
    /// How much of the log of earlier runs is kept at a start.
    private static let maxErrorFileSize = 64 * 1024
    /// The app's log in the same shared folder (log_path_resolver.dart), the "App and core log" users
    /// share from the Logs page. The app's log alone only showed that the extension went away
    /// (#2838), so the extension writes there how its runs end.
    private static let appLogFile = FilePath.workingDirectory.appendingPathComponent("app.log")
    /// When this run started and, every [runRecordInterval], the extension's memory. Removed when
    /// the tunnel stops, so finding it at a start means iOS ended the previous run without
    /// stopping it: over its memory limit, a crash or a hang.
    private static let runFile = FilePath.workingDirectory.appendingPathComponent("packet_tunnel_run.json")
    private static let runRecordInterval: DispatchTimeInterval = .seconds(30)
    private let runQueue = DispatchQueue(label: "apple.hiddify.com.HiddifyPacketTunnel.run", qos: .utility)
    private var runRecordTimer: DispatchSourceTimer?
    private var runStarted = Date()
    private var asleep = false
    private let logger = Logger(subsystem: "apple.hiddify.com.HiddifyPacketTunnel", category: "PacketTunnel")

    private var platformInterface: ExtensionPlatformInterface!
    public var tunnelOptions: [String: NSObject]?

    // as sing-box-for-apple, with Hiddify's defaults; the app may override them in the start options
    public struct OverridePreferences {
        public var includeAllNetworks: Bool = false
        public var systemProxyEnabled: Bool = false
        public var excludeDefaultRoute: Bool = false
        public var autoRouteUseSubRangesByDefault: Bool = true
        public var excludeAPNsRoute: Bool = false
    }

    public var overridePreferences: OverridePreferences?

    override public init() {
        HiddifyCore.prepareCrashSignalHandlers()
        HiddifyCore.reinstallCrashSignalHandlers()
        super.init()
    }

    private func applyStartOptions(_ options: [String: NSObject]?) {
        tunnelOptions = options
        let defaults = OverridePreferences()
        func flag(_ key: String, _ fallback: Bool) -> Bool {
            (options?[key] as? NSNumber)?.boolValue ?? fallback
        }
        overridePreferences = OverridePreferences(
            includeAllNetworks: flag("includeAllNetworks", defaults.includeAllNetworks),
            systemProxyEnabled: flag("systemProxyEnabled", defaults.systemProxyEnabled),
            excludeDefaultRoute: flag("excludeDefaultRoute", defaults.excludeDefaultRoute),
            autoRouteUseSubRangesByDefault: flag("autoRouteUseSubRangesByDefault", defaults.autoRouteUseSubRangesByDefault),
            excludeAPNsRoute: flag("excludeAPNsRoute", defaults.excludeAPNsRoute)
        )
    }

    override open func startTunnel(options: [String: NSObject]?) async throws {
        // Kept, not deleted: when iOS ended the extension and the tunnel came up again, the start
        // removed the only record of the run that ended (#2838).
        Self.trimErrorFile()
        let start = TunnelStart(options: options)
        writeMessage("(packet-tunnel) starting, \(start == .system ? "by the system" : "by the app")")
        applyStartOptions(options)

        let grpcServiceModePort = (options?["GrpcServiceModePort"] as? NSNumber)?.intValue ?? Self.savedGrpcServiceModePort()

        do {
            try createRequiredDirectories()
        } catch {
            throw startupError("(packet-tunnel) error: create directories: \(error.localizedDescription)")
        }
        reportUnfinishedRun()
        startRunRecord()

        if platformInterface == nil {
            platformInterface = ExtensionPlatformInterface(self)
        }

        // hiddify-core with its gRPC server: the app starts the core through it
        // The app keeps its client identity in the shared folder exactly while it runs the core with
        // mTLS, and the core reads the certificate from there itself: nothing is passed in.
        let useMtls = FileManager.default.fileExists(
            atPath: FilePath.sharedDirectory.appendingPathComponent("grpc/client.crt").path
        )
        let setupOptions = SetupOptions(
            basePath: FilePath.sharedDirectory.relativePath,
            workingDir: FilePath.workingDirectory.relativePath,
            tempDir: FilePath.cacheDirectory.relativePath,
            listen: "127.0.0.1:\(grpcServiceModePort)",
            secret: "",
            debug: false,
            mode: useMtls ? 2 : 4, // GRPC_BACKGROUND or GRPC_BACKGROUND_INSECURE
            fixAndroidStack: false,
            memoryLimit: 0,
            lowMemory: false,
            // names the build in the core's OOM reports, as sing-box for Apple does
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "",
            appMarketingVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        )
        do {
            try HiddifyCore.setupWithPlatform(setupOptions, platformInterface)
        } catch {
            throw startupError("(packet-tunnel) error: setup service: \(error.localizedDescription)")
        }
        saveServerCertificate(useMtls: useMtls)
        // The core tells the tunnel when it stops by itself (a start, stop or reload that failed):
        // only the app saw that before, and with the app closed (an on-demand start, the Settings
        // switch) the tunnel stayed up, taking the device's traffic with no core behind it.
        HiddifyCore.setCoreStoppedListener(TunnelCoreStoppedListener(self))
        // the widget follows the ping and the server while the app is suspended or closed (#3110)
        HiddifyCore.setConnectionListener(WidgetConnectionListener())
        // iOS ends a packet tunnel that outgrows its memory budget, so the limit is always on here,
        // whatever the app's setting; the core turns it on at every start as well (hcore start.go).
        // Setup runs the OOM killer here, as sing-box for Apple does, and the limit is the one it
        // derives from the extension's 50 MB (hcore oom.go).
        HiddifyCore.setMemoryLimit(true)
        // the screen turning on ends the core's sleep pause (see wake())
        screenObserver.start()

        // The app passes options; the system passes none, and no app is there to start the core.
        // An empty request makes the core start from the last one the app made, as on Android.
        if start == .system {
            writeMessage("(packet-tunnel) started by the system, starting the core from the last request")
            do {
                try HiddifyCore.start("", "")
            } catch {
                // iOS calls no stopTunnel for a tunnel that failed to start, and may keep the
                // process: without this the core, its gRPC server and the screen observer stayed
                stopService()
                throw startupError("(packet-tunnel) error: start core: \(error.localizedDescription)")
            }
            return
        }
        writeMessage("(packet-tunnel) gRPC server ready on port \(grpcServiceModePort), waiting for the app to start the core")
    }

    /// Leaves the core's certificate beside the app's identity, as Android's BoxService does: a widget
    /// button runs the app's code without the app's own core, which has nothing to ask it from
    /// (home_widget_background.dart). Only this core's: without it the widget's buttons open the
    /// app (WidgetShared.coreReachable).
    private func saveServerCertificate(useMtls: Bool) {
        let file = FilePath.sharedDirectory.appendingPathComponent("grpc/server.pem")
        try? FileManager.default.removeItem(at: file)
        guard useMtls else { return }
        do {
            try HiddifyCore.getServerPublicKey().write(to: file, options: .atomic)
        } catch {
            logError("(packet-tunnel) server certificate not written: \(error.localizedDescription)")
        }
    }

    private func createRequiredDirectories() throws {
        FilePath.prepareWorkingDirectory()
        for directory in [FilePath.sharedDirectory, FilePath.workingDirectory, FilePath.cacheDirectory] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
        }
    }

    private func startupError(_ message: String) -> NSError {
        logError(message)
        logger.fault("\(message, privacy: .public)")
        // a tunnel that failed to start is not stopped: its record would read as a run iOS ended
        finishRunRecord()
        return NSError(domain: "ExtensionProvider", code: 0, userInfo: [NSLocalizedDescriptionKey: message])
    }

    /// Writes [message] to the extension's log and, as an error, to the app's log.
    func logError(_ message: String) {
        writeMessage(message)
        Self.append("\(Self.timestamp(Date())) [ERROR] [packet-tunnel] \(message)\n", to: Self.appLogFile)
    }

    /// Appends with O_APPEND: the app writes to the same file line by line.
    private static func append(_ line: String, to url: URL) {
        let fd = Darwin.open(url.path, O_WRONLY | O_APPEND | O_CREAT, 0o644)
        guard fd >= 0 else { return }
        defer { Darwin.close(fd) }
        let bytes = Array(line.utf8)
        _ = bytes.withUnsafeBufferPointer { Darwin.write(fd, $0.baseAddress, $0.count) }
    }

    /// Local time with the date, as the app's log shows its runs: a line of the extension may come
    /// days after the app's last run.
    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS"
        return formatter
    }()

    private static func timestamp(_ date: Date) -> String {
        timestampFormatter.string(from: date)
    }

    /// The port the app chose for this core when it last started it (17079, or a free one when
    /// another program holds that: lib/hiddifycore/core_interface/core_ports.dart). A start by the
    /// system (On-Demand, Settings) has no options, and the app looks for the core there.
    private static func savedGrpcServiceModePort() -> Int {
        let file = FilePath.sharedDirectory.appendingPathComponent("grpc_ports.json")
        guard
            let data = try? Data(contentsOf: file),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let port = json["back"] as? Int,
            port > 0, port < 65536
        else { return 17079 }
        return port
    }

    private static func trimErrorFile() {
        guard let data = try? Data(contentsOf: errorFile), data.count > maxErrorFileSize else { return }
        var kept = data.suffix(maxErrorFileSize)
        // from the first whole line: not half a line, nor half a character
        if let newline = kept.firstIndex(of: UInt8(ascii: "\n")) {
            kept = kept[kept.index(after: newline)...]
        }
        try? Data(kept).write(to: errorFile, options: .atomic)
    }

    // MARK: how a run ends

    /// The extension's memory as iOS counts it against the limit, and its highest since it started.
    private static func memory() -> (footprint: Double, peak: Double)? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return (Double(info.phys_footprint), Double(info.ledger_phys_footprint_peak))
    }

    private static func megabytes(_ bytes: Double?) -> String {
        bytes.map { String(format: "%.1f MB", $0 / 1_048_576) } ?? "?"
    }

    private static func describeMemory() -> String {
        let memory = memory()
        return "memory \(megabytes(memory?.footprint)), peak \(megabytes(memory?.peak)), "
            + "\(megabytes(Double(os_proc_available_memory()))) left before the limit"
    }

    /// Writes the run file: when the run started, now, whether the device sleeps, and the memory.
    /// On [runQueue].
    private func recordRun() {
        var run: [String: Any] = [
            "started": runStarted.timeIntervalSince1970,
            "seen": Date().timeIntervalSince1970,
            "asleep": asleep,
            "available": Double(os_proc_available_memory()),
        ]
        if let memory = Self.memory() {
            run["footprint"] = memory.footprint
            run["peak"] = memory.peak
        }
        if let data = try? JSONSerialization.data(withJSONObject: run) {
            try? data.write(to: Self.runFile, options: .atomic)
        }
    }

    private func startRunRecord() {
        runQueue.sync {
            runRecordTimer?.cancel()
            runStarted = Date()
            asleep = false
            recordRun()
            // not woken for it: while the device sleeps the record keeps the time it fell asleep
            let timer = DispatchSource.makeTimerSource(queue: runQueue)
            timer.schedule(deadline: .now() + Self.runRecordInterval, repeating: Self.runRecordInterval, leeway: .seconds(10))
            timer.setEventHandler { [weak self] in self?.recordRun() }
            timer.resume()
            runRecordTimer = timer
        }
    }

    private func finishRunRecord() {
        runQueue.sync {
            // no record of this run yet (a start that failed before it): the file is the previous
            // run's, which reportUnfinishedRun still has to report
            guard let runRecordTimer else { return }
            runRecordTimer.cancel()
            self.runRecordTimer = nil
            try? FileManager.default.removeItem(at: Self.runFile)
        }
    }

    /// The previous run left its record: nothing stopped it, iOS ended the process. Its peak memory
    /// near the limit (50 MB) says iOS ended it for memory; a Go crash is in crash_reports.
    private func reportUnfinishedRun() {
        guard let data = try? Data(contentsOf: Self.runFile) else { return }
        try? FileManager.default.removeItem(at: Self.runFile)
        let run = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        func time(_ key: String) -> String {
            (run[key] as? Double).map { Self.timestamp(Date(timeIntervalSince1970: $0)) } ?? "?"
        }
        let sleeping = (run["asleep"] as? Bool) == true ? " while the device slept" : ""
        logError(
            "(packet-tunnel) the previous run ended without being stopped (iOS ended the extension: over its memory limit, a crash or a hang; "
                + "or the device turned off): "
                + "started \(time("started")), last seen \(time("seen"))\(sleeping) with memory \(Self.megabytes(run["footprint"] as? Double)), "
                + "peak \(Self.megabytes(run["peak"] as? Double)), \(Self.megabytes(run["available"] as? Double)) left before the limit"
        )
    }

    /// NEProviderStopReason by its raw value, so a reason newer than the SDK still builds.
    private static func describe(_ reason: NEProviderStopReason) -> String {
        let names = [
            0: "none", 1: "user initiated", 2: "provider failed", 3: "no network available",
            4: "unrecoverable network change", 5: "provider disabled", 6: "authentication canceled",
            7: "configuration failed", 8: "idle timeout", 9: "configuration disabled",
            10: "configuration removed", 11: "superseded", 12: "user logout", 13: "user switch",
            14: "connection failed", 15: "sleep", 16: "app update", 17: "internal error",
        ]
        return "\(names[reason.rawValue] ?? "unknown") (\(reason.rawValue))"
    }

    func writeMessage(_ message: String) {
        logger.debug("\(message, privacy: .public)")
        // the same local time as the lines in the app's log; O_APPEND, as the core's thread
        // (writeFatalError) may write at the same time
        Self.append("[\(Self.timestamp(Date()))] \(message)\n", to: ExtensionProvider.errorFile)
    }

    public func writeFatalError(_ message: String) {
        logError("FATAL: \(message); \(Self.describeMemory())")
        // the extension ends the tunnel itself, a stop: stopTunnel is not called for it
        finishRunRecord()
        WidgetShared.saveServiceStatus("stopped")
        cancelTunnelWithError(NSError(domain: "ExtensionProvider", code: 0, userInfo: [NSLocalizedDescriptionKey: message]))
    }

    func stopService() {
        screenObserver.stop()
        HiddifyCore.clearCoreStoppedListener() // the tunnel's own close is not a stop to report
        HiddifyCore.clearConnectionListener()
        HiddifyCore.close(2) // GRPC_BACKGROUND (mTLS)
        HiddifyCore.close(4) // GRPC_BACKGROUND_INSECURE
        platformInterface?.reset()
    }

    override open func stopTunnel(with reason: NEProviderStopReason) async {
        let stopping = "(packet-tunnel) stopping, reason: \(Self.describe(reason)); \(Self.describeMemory())"
        // the user's or the app's own stop is no error; iOS stopping the tunnel is
        if reason == .userInitiated {
            writeMessage(stopping)
        } else {
            logError(stopping)
        }
        finishRunRecord()
        stopService()
        // as sing-box-for-apple: let the core finish closing before the extension goes away
        try? await Task.sleep(nanoseconds: 100 * NSEC_PER_MSEC)
    }

    override open func handleAppMessage(_ messageData: Data) async -> Data? {
        // Legacy echo (e.g. stats probes that the app still sends).
        return messageData
    }

    // MARK: - Sleep and wake, as sing-box-for-apple

    // The device sleeps: the core closes its idle connections (no stale socket to a server is reused
    // after the wake) and pauses its timers (URL tests, WARP failover, ...).
    override open func sleep() async {
        runQueue.async { [weak self] in
            guard let self, runRecordTimer != nil else { return }
            asleep = true
            recordRun()
        }
        // only the screen observer ends the pause: without it the core would stay paused for good
        guard screenObserver.isObserving else {
            writeMessage("(packet-tunnel) sleep: no screen observer, the core is not paused")
            return
        }
        writeMessage("(packet-tunnel) sleep: pausing the core")
        HiddifyCore.pause()
        // a screen that turned on while the core was pausing sent its notification before the pause
        if screenObserver.isScreenOn == true {
            HiddifyCore.wakeNow()
        }
    }

    // iOS calls wake() also for every push and background task while the device stays asleep, so it
    // does not end the pause (the core ignores it on iOS); the screen turning on does (screenObserver).
    override open func wake() {
        runQueue.async { [weak self] in
            guard let self, runRecordTimer != nil else { return }
            asleep = false
            recordRun()
        }
    }

    // every screen-on ends the pause, a no-op when the core is not paused: logged, not in the error file
    private lazy var screenObserver = ScreenStateObserver { [weak self] in
        self?.logger.debug("(packet-tunnel) screen on: ending the core's sleep pause, if any")
        HiddifyCore.wakeNow()
    }
}

/// Calls onScreenOn when the display turns on, as sing-box-for-apple's ScreenStateObserver.
private final class ScreenStateObserver {
    private static let displayStatus = "com.apple.iokit.hid.displayStatus"
    private let onScreenOn: () -> Void
    private let lock = NSLock()
    private var token: Int32 = NOTIFY_TOKEN_INVALID
    private var generation: UInt64 = 0

    init(onScreenOn: @escaping () -> Void) {
        self.onScreenOn = onScreenOn
    }

    deinit {
        stop()
    }

    func start() {
        lock.lock()
        defer { lock.unlock() }
        guard token == NOTIFY_TOKEN_INVALID else { return }
        generation &+= 1
        let registration = generation
        var newToken: Int32 = NOTIFY_TOKEN_INVALID
        let status = notify_register_dispatch(ScreenStateObserver.displayStatus, &newToken, DispatchQueue.global(qos: .utility)) { [weak self] token in
            guard let self else { return }
            // Cancellation does not wait for a handler already in flight. Keep the
            // registration valid through the wake so stop cannot return before it ends,
            // and an old callback cannot wake a replacement core after a restart.
            self.lock.lock()
            defer { self.lock.unlock() }
            guard self.token != NOTIFY_TOKEN_INVALID, self.token == token,
                  self.generation == registration else { return }
            var state: UInt64 = 0
            guard notify_get_state(token, &state) == NOTIFY_STATUS_OK, state != 0 else { return }
            self.onScreenOn()
        }
        if status == NOTIFY_STATUS_OK {
            token = newToken
        }
    }

    /// Whether start registered for the display notifications (and stop has not run since).
    var isObserving: Bool {
        lock.lock()
        defer { lock.unlock() }
        return token != NOTIFY_TOKEN_INVALID
    }

    /// Whether the display is on now, nil when not observing or the state is unknown.
    var isScreenOn: Bool? {
        lock.lock()
        defer { lock.unlock() }
        guard token != NOTIFY_TOKEN_INVALID else { return nil }
        var state: UInt64 = 0
        guard notify_get_state(token, &state) == NOTIFY_STATUS_OK else { return nil }
        return state != 0
    }

    func stop() {
        lock.lock()
        defer { lock.unlock() }
        guard token != NOTIFY_TOKEN_INVALID else { return }
        notify_cancel(token)
        token = NOTIFY_TOKEN_INVALID
    }
}

/// Hands the home screen widget the connection as the core tells it.
private final class WidgetConnectionListener: ConnectionListener, @unchecked Sendable {
    func onConnectionChanged(_ info: ConnectionInfo) {
        WidgetShared.saveConnection(WidgetConnection(
            status: info.state,
            ping: Int(info.ping),
            proxy: info.proxy,
            group: info.group,
            type: info.kind,
            country: info.country,
            insecure: info.insecure,
            hop: info.hop
        ))
    }
}

/// Ends the tunnel when its core stops by itself, with the core's reason (see startTunnel).
private final class TunnelCoreStoppedListener: CoreStoppedListener, @unchecked Sendable {
    private weak var provider: ExtensionProvider?

    init(_ provider: ExtensionProvider) {
        self.provider = provider
    }

    func onCoreStopped(_ messageType: Int32, _ message: String) {
        let reason = message.isEmpty ? "the core stopped (\(messageType))" : message
        provider?.writeFatalError("the core stopped by itself: \(reason)")
    }
}
