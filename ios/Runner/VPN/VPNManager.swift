//
//  VPNManager.swift
//  Runner
//
//  Created by GFWFighter on 7/25/1402 AP.
//

import Foundation
import Combine
import NetworkExtension
#if targetEnvironment(simulator)
import HiddifyCore
#endif

enum VPNManagerAlertType: String {
    case RequestVPNPermission
    case RequestNotificationPermission
    case EmptyConfiguration
    case StartCommandServer
    case CreateService
    case StartService
}

/// The user, or a restriction of the device, did not let the app add its VPN profile.
struct VPNPermissionError: LocalizedError {
    let reason: String
    var errorDescription: String? { reason }
}

struct VPNManagerAlert {
    let alert: VPNManagerAlertType?
    let message: String?
}

/// A stop the app asked for: the user's, or its own, to clean up or before it connects again.
struct VPNStop {
    private let byUser: Bool

    init(arguments: Any? = nil) {
        let args = arguments as? [String: Any]
        byUser = args?["byUser"] as? Bool ?? true
    }

    func shouldStop(status: NEVPNStatus) -> Bool {
        // The app's own stop can come after the tunnel has already ended: the user did not turn
        // Always-on off, so On-Demand stays. A live tunnel must still be disarmed, or iOS starts it
        // again at once.
        byUser || status != .disconnected
    }
}

class VPNManager: ObservableObject {
    private var observer: NSObjectProtocol?
    private var manager = NEVPNManager.shared()
    private var loaded: Bool = false
    private var setupError: Error?
    private var timer: Timer?
            
    static let shared: VPNManager = VPNManager()
        
    @Published private(set) var state: NEVPNStatus = .invalid
    @Published private(set) var alert: VPNManagerAlert = .init(alert: nil, message: nil)
    
    @Published private(set) var upload: Int64 = 0
    @Published private(set) var download: Int64 = 0
    @Published private(set) var elapsedTime: TimeInterval = 0
    
    private var _connectTime: Date?
    private var connectTime: Date? {
        set {
            UserDefaults(suiteName: FilePath.groupName)?.set(newValue?.timeIntervalSince1970, forKey: "SingBoxConnectTime")
            _connectTime = newValue
        }
        get {
            if let _connectTime {
                return _connectTime
            }
            guard let interval = UserDefaults(suiteName: FilePath.groupName)?.value(forKey: "SingBoxConnectTime") as? TimeInterval else {
                return nil
            }
            return Date(timeIntervalSince1970: interval)
        }
    }
    private var readingWS: Bool = false
#if targetEnvironment(simulator)
    /// The iOS Simulator runs no Network Extension, so there the VPN's core runs in the app's own
    /// process, as a proxy only, behind the same gRPC port and the same statuses as the packet
    /// tunnel. Starts and stops run one after another on this queue, which also owns
    /// simulatorCoreMode.
    private let simulatorQueue = DispatchQueue(label: "apple.hiddify.com.simulator-core", qos: .userInitiated)
    private var simulatorCoreMode: Int32?
#endif
    
    @Published var isConnectedToAnyVPN: Bool = false
    
    init() {
        observer = NotificationCenter.default.addObserver(forName: .NEVPNStatusDidChange, object: nil, queue: nil) { [weak self] notification in
            guard let self else { return }
            guard let connection = notification.object as? NEVPNConnection else { return }
            // Ignore other apps' VPN sessions; only mirror our loaded manager.
            guard connection === self.manager.connection else { return }
            let previous = self.state
            self.state = connection.status
            if previous == .connecting && connection.status == .disconnected {
                self.tellWhyItEnded(connection)
            }
        }
        
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            updateStats()
            elapsedTime = -1 * (connectTime?.timeIntervalSinceNow ?? 0)
        }
    }
                
    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        timer?.invalidate()
    }
    
    func setup() async throws {
#if targetEnvironment(simulator)
        // No VPN profile: the simulator can not save one. loaded stays false, so the kill switch
        // and Always-on leave the profile alone.
        if state == .invalid { state = .disconnected }
#else
        // guard !loaded else { return }
        loaded = true
        WidgetShared.alwaysOn = VPNConfig.shared.alwaysOn
        // a connection made before the widget kept it
        if !WidgetShared.knowsStartedProfile, !VPNConfig.shared.activeConfigPath.isEmpty {
            WidgetShared.saveStartedProfile(config: VPNConfig.shared.activeConfigPath)
        }
        do {
            try await loadVPNPreference()
            setupError = nil
        } catch {
            // the app opens without the VPN profile too; connect says why there is none
            setupError = error
        }
#endif
    }
    
    private func loadVPNPreference() async throws {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        if let manager = managers.first {
            self.manager = manager
            // After relaunch NEVPNStatusDidChange may not fire; read the live tunnel status.
            self.state = manager.connection.status
            return
        }
        let newManager = NETunnelProviderManager()
        let `protocol` = NETunnelProviderProtocol()
        `protocol`.providerBundleIdentifier = Bundle.main.baseBundleIdentifier + ".HiddifyPacketTunnel"
        `protocol`.serverAddress = "localhost"
        newManager.protocolConfiguration = `protocol`
        newManager.localizedDescription = "Hiddify"
        do {
            try await newManager.saveToPreferences() // iOS asks the user
        } catch {
            throw VPNPermissionError(reason: error.localizedDescription)
        }
        try await newManager.loadFromPreferences()
        self.manager = newManager
        self.state = newManager.connection.status
    }

    /// The tunnel ended before it was up, and nobody stopped it: iOS tells why only when asked. Without this the
    /// app waited 20 seconds and then said nothing of the cause.
    private func tellWhyItEnded(_ connection: NEVPNConnection) {
        let tell = { [weak self] (reason: String) in
            DispatchQueue.main.async {
                self?.alert = .init(alert: .StartService, message: reason)
                // told once: a published value is sent again to who listens next, when the app comes back
                self?.alert = .init(alert: nil, message: nil)
            }
        }
        if #available(iOS 16.0, *) {
            connection.fetchLastDisconnectError { error in
                tell(error?.localizedDescription ?? "iOS ended the VPN before it was up")
            }
        } else {
            tell("iOS ended the VPN before it was up")
        }
    }
    
    private func enableVPNManager() async throws {
        manager.isEnabled = true
        // not before the app's own start (turnOnAlwaysOn): iOS would start the tunnel at once, with the
        // last profile and not the one the app is connecting
        manager.setOnDemand(false)
        applyKillSwitch()
        try await manager.saveToPreferences()
        try await manager.loadFromPreferences()
    }
    
    /// The stop before a connect leaves On-Demand on when the tunnel is already down (VPNStop), so iOS
    /// can bring the tunnel up between the two. That one runs the last profile and never gets this
    /// connect's options, and the core then answers the app that it is started already: the VPN would
    /// stay on the old profile. So On-Demand goes off until the app's own start (turnOnAlwaysOn), and a
    /// tunnel that iOS started meanwhile ends first.
    private func endSystemStart() async throws {
        guard manager.isOnDemandEnabled else { return }
        manager.setOnDemand(false)
        try await manager.saveToPreferences()
        try await manager.loadFromPreferences()
        let connection = manager.connection
        guard connection.status != .disconnected else { return }
        connection.stopVPNTunnel()
        // a tunnel that hangs does not hold the connect back for longer, as in reset
        for _ in 0..<50 where connection.status != .disconnected {
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }

    /// On-Demand for a connection the app has just started, when Always-on is set.
    private func turnOnAlwaysOn() async {
        guard VPNConfig.shared.alwaysOn else { return }
        manager.setOnDemand(true)
        do {
            try await manager.saveToPreferences()
        } catch {
            NSLog("hiddify: On-Demand was not turned on, iOS will not connect again by itself: %@", error.localizedDescription)
            manager.setOnDemand(false)
        }
    }

    /// The kill switch, the way Apple provides one to a VPN app: with includeAllNetworks, iOS sends
    /// all traffic into the tunnel and drops it while the tunnel is down, until the user
    /// disconnects; excludeLocalNetworks lets the local network through when the user allows it.
    /// iOS still leaves Apple's push notifications (APNs) out, unless excludeAPNs is off (16.4+).
    /// The settings are the app's own (ConfigOptions.killSwitch*), which Flutter's
    /// shared_preferences keeps in the standard user defaults with a "flutter." prefix.
    private func applyKillSwitch() {
        let defaults = UserDefaults.standard
        applyKillSwitch(
            on: defaults.object(forKey: "flutter.kill-switch") as? Bool ?? false,
            allowLan: defaults.object(forKey: "flutter.kill-switch-allow-lan") as? Bool ?? true,
            applePush: defaults.object(forKey: "flutter.kill-switch-apple-push") as? Bool ?? false
        )
    }

    private func applyKillSwitch(on: Bool, allowLan: Bool, applePush: Bool) {
        guard let proto = manager.protocolConfiguration else { return }
        proto.includeAllNetworks = on
        proto.excludeLocalNetworks = on && allowLan
        if #available(iOS 16.4, *) {
            proto.excludeAPNs = !(on && applePush)
        }
    }

    /// The user turned the kill switch on or off: the saved profile follows at once. Off, iOS stops
    /// holding the traffic back for a tunnel that is down (a crashed extension that On-Demand keeps
    /// trying to bring back), instead of only from the next connect.
    func setKillSwitch(on: Bool, allowLan: Bool, applePush: Bool) async {
        guard loaded else { return }
        applyKillSwitch(on: on, allowLan: allowLan, applePush: applePush)
        do {
            try await manager.saveToPreferences()
        } catch {
            print(error.localizedDescription)
        }
    }

    /// Always-on is On-Demand (NEVPNManager.setOnDemand). It is turned on only by connect, and
    /// disconnect() turns it off, so the system never brings the tunnel back after the user stopped
    /// it; only the app's own stop of a tunnel that is already down leaves it on (VPNStop). The
    /// widget's own connect and disconnect do the same (WidgetVPN).
    func setAlwaysOn(_ on: Bool) async {
        VPNConfig.shared.alwaysOn = on
        WidgetShared.alwaysOn = on
        guard loaded, manager.isOnDemandEnabled != on else { return }
        // Turning it on while disconnected waits for the next connect: On-Demand would
        // start the tunnel right away, without the user asking to connect.
        if on && state != .connected && state != .connecting && state != .reasserting { return }
        manager.setOnDemand(on)
        do {
            try await manager.saveToPreferences()
        } catch {
            print(error.localizedDescription)
        }
    }

    @MainActor private func set(upload: Int64, download: Int64) {
        self.upload = upload
        self.download = download
    }
    
    var isAnyVPNConnected: Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings() else { return false }
        let nsDict = cfDict.takeRetainedValue() as NSDictionary
        guard let keys = nsDict["__SCOPED__"] as? NSDictionary else {
            return false
        }
        for key: String in keys.allKeys as! [String] {
            if key == "tap" || key == "tun" || key == "ppp" || key == "ipsec" || key == "ipsec0" {
                return true
            } else if key.starts(with: "utun") {
                return true
            }
        }
        return false
    }
    
    /// Removes the VPN profile and makes a new one, for which iOS asks the user again. It returns once that is
    /// done: a connect before found the profile that was about to be removed.
    func reset() async throws {
#if targetEnvironment(simulator)
        disconnect()
#else
        loaded = false
        if state != .disconnected && state != .invalid {
            disconnect()
            // a tunnel that hangs is removed with its profile
            for _ in 0..<50 where state != .disconnected && state != .invalid {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
        for manager in try await NETunnelProviderManager.loadAllFromPreferences() {
            try await manager.removeFromPreferences()
        }
        manager = .shared()
        try await loadVPNPreference()
        loaded = true
#endif
    }
    
    
    private func updateStats() {
        let isAnyVPNConnected = self.isAnyVPNConnected
        if isConnectedToAnyVPN != isAnyVPNConnected {
            isConnectedToAnyVPN = isAnyVPNConnected
        }
        guard state == .connected else { return }
        guard let connection = manager.connection as? NETunnelProviderSession else { return }
        do {
            try connection.sendProviderMessage("stats".data(using: .utf8)!) { [weak self] response in
                guard
                    let response,
                    let response = String(data: response, encoding: .utf8)
                else { return }
                let responseComponents = response.components(separatedBy: ",")
                guard
                    responseComponents.count == 2,
                    let upload = Int64(responseComponents[0]),
                    let download = Int64(responseComponents[1])
                else { return }
                Task { [upload, download, weak self] () in
                    await self?.set(upload: upload, download: download)
                }
            }
        } catch {
            print(error.localizedDescription)
        }
    }
    
    func connect(with config: String, grpcServiceModePort: Int, disableMemoryLimit: Bool = false) async throws {
        
        await set(upload: 0, download: 0)
#if targetEnvironment(simulator)
        // the app starts the core through gRPC next, as it does in the packet tunnel
        try await startSimulatorCore(port: grpcServiceModePort)
#else
        // setup, which runs before each connect, could not make the profile. It has just asked the user: do not
        // ask again, but tell what is wrong
        if let setupError {
            self.setupError = nil
            throw setupError
        }
        if !(manager is NETunnelProviderManager) {
            try await loadVPNPreference()
        }
        try await endSystemStart()
        try await enableVPNManager()
        let options: [String: NSObject] = [
            "Config": config as NSString,
            TunnelStart.portOption: NSNumber(value: grpcServiceModePort),
            "DisableMemoryLimit": (disableMemoryLimit ? "YES" : "NO") as NSString,
        ]
        try manager.connection.startVPNTunnel(options: options)
        await turnOnAlwaysOn()
#endif
        connectTime = .now
    }
    
    /// [done] is called once the stop was asked for; in the simulator, once the core is closed.
    func disconnect(_ stop: VPNStop = VPNStop(), done: @escaping () -> Void = {}) {
#if targetEnvironment(simulator)
        stopSimulatorCore(done: done)
#else
        let manager = self.manager
        guard stop.shouldStop(status: manager.connection.status) else {
            done()
            return
        }
        guard manager.isOnDemandEnabled else {
            manager.connection.stopVPNTunnel()
            done()
            return
        }
        // On-Demand must be off in the saved profile before the tunnel stops, or iOS starts it again
        manager.setOnDemand(false)
        manager.saveToPreferences { error in
            if let error = error {
                NSLog("hiddify: On-Demand was not turned off, iOS may connect again: %@", error.localizedDescription)
                // it is still on in the saved profile: the next disconnect or connect turns it off
                manager.setOnDemand(true)
            }
            manager.connection.stopVPNTunnel()
            done()
        }
#endif
    }

#if targetEnvironment(simulator)
    private func startSimulatorCore(port: Int) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            simulatorQueue.async {
                self.closeSimulatorCore()
                self.state = .connecting
                // as ExtensionProvider.startTunnel: the app's client identity in the shared folder
                // says whether the core runs with mTLS
                let useMtls = FileManager.default.fileExists(
                    atPath: FilePath.sharedDirectory.appendingPathComponent("grpc/client.crt").path
                )
                let mode: Int32 = useMtls ? 2 : 4 // GRPC_BACKGROUND or GRPC_BACKGROUND_INSECURE
                let options = SetupOptions(
                    basePath: FilePath.sharedDirectory.relativePath,
                    workingDir: FilePath.workingDirectory.relativePath,
                    tempDir: FilePath.cacheDirectory.relativePath,
                    listen: "127.0.0.1:\(port)",
                    secret: "",
                    debug: false,
                    mode: mode,
                    fixAndroidStack: false,
                    memoryLimit: 0,
                    lowMemory: false,
                    appVersion: "",
                    appMarketingVersion: ""
                )
                do {
                    try HiddifyCore.setup(options)
                } catch {
                    self.state = .disconnected
                    WidgetShared.saveServiceStatus("stopped")
                    continuation.resume(throwing: error)
                    return
                }
                self.simulatorCoreMode = mode
                self.state = .connected
                WidgetShared.saveServiceStatus("started")
                continuation.resume()
            }
        }
    }

    private func stopSimulatorCore(done: @escaping () -> Void) {
        simulatorQueue.async {
            self.closeSimulatorCore()
            done()
        }
    }

    /// Stops the core and its gRPC server, as the packet tunnel's stop does. On [simulatorQueue].
    private func closeSimulatorCore() {
        guard let mode = simulatorCoreMode else { return }
        state = .disconnecting
        HiddifyCore.close(mode)
        simulatorCoreMode = nil
        state = .disconnected
        WidgetShared.saveServiceStatus("stopped")
    }
#endif

    /// Status map matching StatusEventHandler / Dart `CoreStatus.fromEvent`.
    func statusPayload() -> [String: String] {
        switch state {
        case .reasserting, .connecting:
            return ["status": "Starting"]
        case .connected:
            return ["status": "Started"]
        case .disconnecting:
            return ["status": "Stopping"]
        case .disconnected, .invalid:
            return ["status": "Stopped"]
        @unknown default:
            return ["status": "Stopped"]
        }
    }

}
