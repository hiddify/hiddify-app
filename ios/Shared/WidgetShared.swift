//
//  WidgetShared.swift
//  Shared by the app, the packet tunnel and the home screen widget.
//

import Foundation
import NetworkExtension
#if canImport(WidgetKit)
import WidgetKit
#endif

/// What the home screen widget shows, as the app sends it (lib/features/home_widget/home_widget_sync.dart).
/// It carries its own texts in the app's language, in [l].
public struct WidgetSnapshot: Codable, Equatable {
    public var status: String?
    public var statusText: String?
    public var ping: Int?
    public var profile: String?
    public var profileId: String?
    /// The active profile has a subscription to update.
    public var remote: Bool?
    /// The app updates the subscription now.
    public var updating: Bool?
    /// How the last update went, "ok" or "failed", shown for a while after it.
    public var updateResult: String?
    /// The kill switch's hold-to-stop is on: the Hi button stops only at a second tap.
    public var holdToStop: Bool?
    /// The profiles for the picker and the large widget's list, as the app sorts them.
    public var profiles: [WidgetProfile]?
    /// The settings the widget's buttons turn on or off, by their key: on or off. A key that is
    /// missing is one this device does not offer.
    public var toggles: [String: Bool]?
    /// The buttons that open the app instead of acting without it (widgetTogglesNeedingApp).
    public var needsApp: [String]?
    public var proxy: String?
    public var group: String?
    public var type: String?
    public var flag: String?
    public var insecure: Bool?
    public var usage: Double?
    public var usageText: String?
    public var remainText: String?
    public var subWarn: Bool?
    public var rtl: Bool?
    /// The app shows Persian in Shabnam: the widget does too.
    public var fa: Bool?
    /// The chain hop: "extra" or "unblocker"; its name and mode ("Extra security · WARP"), and its
    /// state: on, connecting, waiting, failed, off.
    public var chain: String?
    public var chainText: String?
    public var chainState: String?
    /// The hop's name alone ("Extra security"), on the large widget's proxy card.
    public var chainName: String?
    public var l: [String: String]?

    public init() {}

    /// The core is up, with or without a working ping.
    public var running: Bool { ["on", "waiting", "error"].contains(status) }

    /// Puts [status] in the place of the app's, without what the app said of the connection then.
    mutating func endConnection(status: String) {
        self.status = status
        statusText = nil
        ping = nil
        proxy = nil
        group = nil
        type = nil
        flag = nil
        insecure = nil
        chainState = nil
    }

    /// Connected or on the way to it: the next tap on the Hi button stops.
    var up: Bool { running || status == "connecting" }

    /// Makes this what the widget shows the moment the Hi button is tapped, before the tunnel answers,
    /// as WidgetVPN then does. Returns whether the tap only arms the kill switch's hold-to-stop;
    /// [armed] says that the tap before it did.
    mutating func tap(armed: Bool) -> Bool {
        // on its way down: a tap does nothing
        if status == "disconnecting" { return false }
        if up, holdToStop == true, !armed { return true }
        endConnection(status: up ? "disconnecting" : "connecting")
        return false
    }
}

/// The running connection as the packet tunnel's core tells it (ExtensionProvider), also while the
/// app does not run: the app's snapshot stays as it was when iOS suspended the app.
public struct WidgetConnection: Codable, Equatable {
    /// waiting, on, error
    public var status: String
    public var ping: Int
    public var proxy: String?
    /// The core's own name of the group that chose the server: "lowest", "balance", or a profile's group.
    public var group: String?
    public var type: String?
    public var flag: String?
    public var insecure: Bool
    /// The chain hop's state, as [WidgetSnapshot.chainState]; nil without a chain.
    public var hop: String?

    public init(
        status: String, ping: Int, proxy: String? = nil, group: String? = nil, type: String? = nil,
        country: String = "", insecure: Bool = false, hop: String? = nil
    ) {
        func some(_ text: String?) -> String? { text?.isEmpty == false ? text : nil }
        self.status = status
        self.ping = ping
        self.proxy = some(proxy)
        self.group = some(group)
        self.type = some(type)
        flag = Self.flag(of: country, name: proxy ?? "")
        self.insecure = insecure
        self.hop = some(hop)
    }

    /// What the widget must show soon. A new ping alone waits for its next look (HiddifyWidget
    /// reloadPolicy): iOS gives a widget a few dozen reloads a day.
    func tellsMore(than last: WidgetConnection?) -> Bool {
        guard var last else { return true }
        func kind(_ ping: Int) -> Int { ping <= 0 ? 0 : ping < 65000 ? 1 : 2 }
        guard kind(ping) == kind(last.ping) else { return true }
        last.ping = ping
        return self != last
    }

    /// The flag of [country], unless [name] starts with one (home_widget_sync.dart _flagOf).
    private static func flag(of country: String, name: String) -> String? {
        let letters = country.uppercased().unicodeScalars
        guard letters.count == 2, letters.allSatisfy({ ("A"..."Z").contains($0) }) else { return nil }
        if let first = name.unicodeScalars.first, (0x1F1E6...0x1F1FF).contains(first.value) { return nil }
        var flag = String.UnicodeScalarView()
        flag.append(contentsOf: letters.compactMap { UnicodeScalar(0x1F1E6 + $0.value - 0x41) })
        return String(flag)
    }
}

extension WidgetSnapshot {
    /// Puts the tunnel's [connection] in the place of the app's. [newer]: it changed after the app
    /// wrote. When it did not it still counts while the app only waited for a ping: iOS may suspend
    /// the app before it writes what came of that.
    mutating func follow(_ connection: WidgetConnection, newer: Bool) {
        guard running, newer || status == "waiting" || (ping ?? 0) <= 0 else { return }
        if status != connection.status {
            status = connection.status
            statusText = nil
        }
        ping = connection.ping
        if let hop = connection.hop, chain != nil { chainState = hop }
        guard let proxy = connection.proxy else { return }
        self.proxy = proxy
        // the core's own groups by the names the app gives them
        group = connection.group.map { l?["g_\($0)"] ?? $0 }
        type = connection.type
        flag = connection.flag
        insecure = connection.insecure ? true : nil
    }
}

/// A profile of the widget's list, as the app's profile card shows it (widgetProfileList).
public struct WidgetProfile: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var usage: Double?
    public var usageText: String?
    public var remainText: String?
    public var subWarn: Bool?
}

/// The widget's store in the app group. The app writes its snapshot, the packet tunnel its own
/// status and the connection its core tells; each write reloads the widget's timeline and the
/// Control Center toggle, but for a new ping alone ([saveConnection]).
public enum WidgetShared {
    public static let kind = "HiddifyWidget"
    /// The widget before iOS 17, without Edit Widget (HiddifyWidget.swift).
    public static let legacyKind = "HiddifyWidgetLegacy"
    /// The connect toggle in Control Center (iOS 18).
    public static let controlKind = "HiddifyControl"

    private static let snapshotKey = "widget.snapshot"
    private static let snapshotAtKey = "widget.snapshotAt"
    private static let serviceKey = "widget.service"
    private static let serviceAtKey = "widget.serviceAt"
    private static let connectionKey = "widget.connection"
    private static let connectionAtKey = "widget.connectionAt"
    private static let stoppedAtKey = "widget.stoppedAt"
    private static let startedProfileKey = "widget.startedProfile"
    private static let alwaysOnKey = "widget.alwaysOn"
    private static let openLinkKey = "widget.openLink"
    private static let openLinkAtKey = "widget.openLinkAt"
    private static let pickingKey = "widget.picking"
    private static let pickingPageKey = "widget.pickingPage"
    private static let stopArmedAtKey = "widget.stopArmedAt"
    private static let updatingAtKey = "widget.updatingAt"
    private static let updateResultAtKey = "widget.updateResultAt"
    /// How long a first tap on the Hi button keeps the stop armed, as on Android (STOP_WINDOW_MS).
    public static let stopWindow: TimeInterval = 5

    private static var defaults: UserDefaults? { UserDefaults(suiteName: FilePath.groupName) }

    /// Stores the app's snapshot.
    public static func saveSnapshot(_ json: String) {
        store(Data(json.utf8), at: Date())
    }

    /// Merges [json]'s keys into the stored snapshot (a null removes one) and reloads the widget:
    /// a widget button that ran without the app's UI shows its outcome before the app sends its
    /// whole snapshot again. The snapshot keeps its time: its status is as old as it was, and the
    /// tunnel's, when that changed after it, still counts.
    public static func patchSnapshot(_ json: String) {
        guard let defaults, let patch = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else { return }
        var stored = defaults.data(forKey: snapshotKey).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        for (key, value) in patch {
            stored[key] = value is NSNull ? nil : value
        }
        guard let merged = try? JSONSerialization.data(withJSONObject: stored) else { return }
        store(merged, at: nil)
    }

    private static func store(_ snapshot: Data, at time: Date?) {
        guard let defaults, (try? JSONDecoder().decode(WidgetSnapshot.self, from: snapshot)) != nil else { return }
        let last = load()
        defaults.set(snapshot, forKey: snapshotKey)
        if let time { defaults.set(time.timeIntervalSince1970, forKey: snapshotAtKey) }
        // a profile picked while the core runs: it restarts with that one
        let next = load()
        if last.running, next.running || next.status == "connecting", let id = next.profileId, id != last.profileId {
            saveStartedProfile(id)
        }
        if next.updating == true, last.updating != true { defaults.set(Date(), forKey: updatingAtKey) }
        if let result = next.updateResult, result != last.updateResult { defaults.set(Date(), forKey: updateResultAtKey) }
        reload()
    }

    /// Longer than an update runs: one still under way then ended with the app's process.
    public static let updateLimit: TimeInterval = 60

    /// Since when the subscription's update runs; nil when none does.
    public static var updatingSince: Date? {
        guard load().updating == true, let at = defaults?.object(forKey: updatingAtKey) as? Date else { return nil }
        return at.addingTimeInterval(updateLimit) > Date() ? at : nil
    }

    /// Until when an update's outcome shows: about as long as on Android (two seconds), and the
    /// time iOS may take to draw it.
    public static var updateResultUntil: Date? {
        (defaults?.object(forKey: updateResultAtKey) as? Date)?.addingTimeInterval(4)
    }

    /// Whether the running app does the update a widget button asked for at [start]: its snapshots
    /// say when it ends.
    public static func appUpdates(since start: Date) -> Bool {
        load().updating == true && (defaults?.double(forKey: snapshotAtKey) ?? 0) > start.timeIntervalSince1970
    }

    /// The size (WidgetFamily) whose widgets show the profile list in their place, nil when none does:
    /// opened by the profile's card, closed by its button or a pick. One for every widget of a size:
    /// iOS tells a widget's intent nothing of which widget it came from.
    public static var picking: String? { defaults?.string(forKey: pickingKey) }

    /// The page that list was turned to, nil until it is: it opens at the active profile's.
    public static var pickingPage: Int? { defaults?.object(forKey: pickingPageKey) as? Int }

    public static func setPicking(_ size: String?, page: Int? = nil) {
        defaults?.set(size, forKey: pickingKey)
        defaults?.set(page, forKey: pickingPageKey)
        reload()
    }

    /// With the kill switch's hold-to-stop, until when a first tap on the Hi button keeps the stop
    /// armed: a widget has no long press, so a second tap in the window is its hold. Nil when not armed.
    public static var stopArmedUntil: Date? {
        guard let at = defaults?.object(forKey: stopArmedAtKey) as? Date else { return nil }
        let until = at.addingTimeInterval(stopWindow)
        return until > Date() ? until : nil
    }

    public static func armStop(_ armed: Bool) {
        if armed { defaults?.set(Date(), forKey: stopArmedAtKey) } else { defaults?.removeObject(forKey: stopArmedAtKey) }
        reload()
    }

    /// Keeps the link of a widget button that opened the app (WidgetOpenIntent) for the app to
    /// take, and tells a running app at once.
    public static func saveOpenLink(_ link: String) {
        guard let defaults else { return }
        defaults.set(link, forKey: openLinkKey)
        defaults.set(Date().timeIntervalSince1970, forKey: openLinkAtKey)
        NotificationCenter.default.post(name: openLinkNotification, object: nil)
    }

    /// The link a widget button left for the app, once: nil when there is none, or when it is
    /// older than a minute, from a tap the app never came up for.
    public static func takeOpenLink() -> String? {
        guard let defaults, let link = defaults.string(forKey: openLinkKey) else { return nil }
        let at = defaults.double(forKey: openLinkAtKey)
        defaults.removeObject(forKey: openLinkKey)
        defaults.removeObject(forKey: openLinkAtKey)
        return Date().timeIntervalSince1970 - at < 60 ? link : nil
    }

    /// Posted in the app's process when a widget button left a link for it.
    public static let openLinkNotification = Notification.Name("hiddify.widget.openLink")

    // MARK: What a start from the widget needs

    /// The profile the core was last started with: a start without the app starts that one again.
    public static func saveStartedProfile(_ id: String) {
        defaults?.set(id, forKey: startedProfileKey)
    }

    /// As above, from the path of its config, which is named by the profile's id.
    public static func saveStartedProfile(config path: String) {
        saveStartedProfile(URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent)
    }

    public static var knowsStartedProfile: Bool { defaults?.string(forKey: startedProfileKey) != nil }

    /// Whether a start without the app starts the active profile: not after another one was picked
    /// while the VPN was off. The app then connects, as on Android (HomeWidget.toggleIntent).
    public static var startsActiveProfile: Bool {
        guard let id = load().profileId else { return false }
        return id == defaults?.string(forKey: startedProfileKey)
    }

    /// The app's Always-on setting: a stop turns the VPN's On-Demand off, and the next start turns
    /// it on again.
    public static var alwaysOn: Bool {
        get { defaults?.bool(forKey: alwaysOnKey) ?? false }
        set { defaults?.set(newValue, forKey: alwaysOnKey) }
    }

    /// Whether the app's code can send a change to the running core without the app's UI: with
    /// mutual TLS it needs the certificate the tunnel leaves (ExtensionProvider). Without it the
    /// widget's buttons open the app, as on Android (HomeWidget.coreReachable).
    public static var coreReachable: Bool {
        let folder = FilePath.sharedDirectory.appendingPathComponent("grpc", isDirectory: true)
        func has(_ file: String) -> Bool { FileManager.default.fileExists(atPath: folder.appendingPathComponent(file).path) }
        return !has("client.crt") || has("server.pem")
    }

    // MARK: Status

    /// The packet tunnel's status: "started", "stopped", and "connecting" or "disconnecting" from
    /// the widget's own tap until the tunnel answers. The widget follows it while the app does not
    /// run, as when the VPN is turned off in Settings or stops by itself.
    public static func saveServiceStatus(_ status: String) {
        setServiceStatus(status)
        reload()
    }

    private static func setServiceStatus(_ status: String) {
        let now = Date().timeIntervalSince1970
        defaults?.set(status, forKey: serviceKey)
        defaults?.set(now, forKey: serviceAtKey)
        if status == "stopped" { defaults?.set(now, forKey: stoppedAtKey) }
    }

    /// Keeps the running [connection]; the tunnel's core tells each change of it. The widget is
    /// reloaded only for what it must show soon.
    public static func saveConnection(_ connection: WidgetConnection) {
        guard let defaults, let data = try? JSONEncoder().encode(connection) else { return }
        let last = self.connection
        defaults.set(data, forKey: connectionKey)
        defaults.set(Date().timeIntervalSince1970, forKey: connectionAtKey)
        if connection.tellsMore(than: last) { reload() }
    }

    /// A tunnel starts: what the last one told is over, also when iOS ended it without a word.
    public static func forgetConnection() {
        defaults?.removeObject(forKey: connectionKey)
        defaults?.removeObject(forKey: connectionAtKey)
    }

    /// The connection the running tunnel's core told last; nil before it did and once the tunnel stopped.
    public static var connection: WidgetConnection? {
        guard let defaults, let data = defaults.data(forKey: connectionKey),
              defaults.double(forKey: connectionAtKey) > defaults.double(forKey: stoppedAtKey) else { return nil }
        return try? JSONDecoder().decode(WidgetConnection.self, from: data)
    }

    /// How long "connecting" and "disconnecting" are believed without an answer ([follow]).
    public static let answerWindow: TimeInterval = 30

    /// Corrects the status by whether the tunnel really is [up], as iOS says when the widget is
    /// drawn: nothing writes a status when iOS ends the tunnel's process, or never starts it. No
    /// reload: the widget is being drawn.
    public static func follow(up: Bool) {
        guard let defaults else { return }
        let wrong = switch phase(load().status) {
        case .stopped: up
        case .running: !up
        case .starting, .stopping:
            Date().timeIntervalSince1970 - max(defaults.double(forKey: snapshotAtKey), defaults.double(forKey: serviceAtKey)) > answerWindow
        }
        if wrong { setServiceStatus(up ? "started" : "stopped") }
    }

    /// The app's snapshot, with the tunnel's status and connection when they changed after it. The one
    /// place that decides what the widget shows as the status.
    public static func load() -> WidgetSnapshot {
        guard let defaults else { return WidgetSnapshot() }
        var snapshot = defaults.data(forKey: snapshotKey).flatMap { try? JSONDecoder().decode(WidgetSnapshot.self, from: $0) } ?? WidgetSnapshot()
        let snapshotAt = defaults.double(forKey: snapshotAtKey)
        // the tunnel stopped after the snapshot: its connection is over, also when a new one is up
        if defaults.double(forKey: stoppedAtKey) > snapshotAt { snapshot.endConnection(status: "off") }
        if let service = defaults.string(forKey: serviceKey), defaults.double(forKey: serviceAtKey) > snapshotAt {
            let status = service == "started" ? "on" : service == "stopped" ? "off" : service
            if phase(status) != phase(snapshot.status) { snapshot.endConnection(status: status) }
        }
        if let connection { snapshot.follow(connection, newer: defaults.double(forKey: connectionAtKey) > snapshotAt) }
        return snapshot
    }

    private enum Phase { case stopped, starting, running, stopping }

    private static func phase(_ status: String?) -> Phase {
        switch status ?? "off" {
        case "off": return .stopped
        case "connecting": return .starting
        case "disconnecting": return .stopping
        default: return .running
        }
    }

    private static func reload() {
        #if canImport(WidgetKit)
        if #available(iOS 14.0, macOS 11.0, *) {
            WidgetCenter.shared.reloadTimelines(ofKind: kind)
            WidgetCenter.shared.reloadTimelines(ofKind: legacyKind)
        }
        #if os(iOS)
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadControls(ofKind: controlKind)
        }
        #endif
        #endif
    }
}

/// Who started the tunnel. Only the app passes the port of the tunnel's core, and only the app sends that
/// core a Start next. Other options do not tell: iOS passes its own in an On-Demand start
/// ("is-on-demand"), and none in a start from the Settings or the widget.
enum TunnelStart {
    static let portOption = "GrpcServiceModePort"

    case system, app

    init(options: [String: NSObject]?) {
        self = options?[Self.portOption] == nil ? .system : .app
    }
}

extension NEVPNManager {
    /// Always-on is iOS On-Demand with a rule that connects on any network. It has no probeURL: iOS
    /// would then not connect where that address is blocked, and leave the traffic out of the VPN.
    func setOnDemand(_ on: Bool) {
        if on {
            let rule = NEOnDemandRuleConnect()
            rule.interfaceTypeMatch = .any
            onDemandRules = [rule]
        } else {
            onDemandRules = []
        }
        isOnDemandEnabled = on
    }
}
