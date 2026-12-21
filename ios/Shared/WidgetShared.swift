//
//  WidgetShared.swift
//  Shared by the app, the packet tunnel and the home screen widget.
//

import Foundation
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
    /// The proxy is the one of the last connection: the core does not run now.
    public var proxyStale: Bool?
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
    /// The hop's row on the proxy card: its name ("Extra security"), half hidden IP and flag.
    public var chainName: String?
    public var chainIp: String?
    public var chainFlag: String?
    public var l: [String: String]?

    public init() {}
}

/// A profile of the widget's list, as the app's profile card shows it (widgetProfileList).
public struct WidgetProfile: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var remote: Bool?
    public var usage: Double?
    public var usageText: String?
    public var remainText: String?
    public var subWarn: Bool?
}

/// The widget's store in the app group. The app writes its snapshot, the packet tunnel its own
/// status; each write reloads the widget's timeline and the Control Center toggle, and nothing else
/// ever does.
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
    private static let openLinkKey = "widget.openLink"
    private static let openLinkAtKey = "widget.openLinkAt"
    private static let pickingKey = "widget.picking"
    private static let stopArmedAtKey = "widget.stopArmedAt"
    /// How long a first tap on the Hi button keeps the stop armed, as on Android (STOP_WINDOW_MS).
    public static let stopWindow: TimeInterval = 5

    private static var defaults: UserDefaults? { UserDefaults(suiteName: FilePath.groupName) }

    /// Stores the app's snapshot. While the core does not run the app sends no proxy, and the
    /// widget shows none: the next connection may pick another.
    public static func saveSnapshot(_ json: String) {
        guard let defaults, let data = json.data(using: .utf8),
              var next = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else { return }
        // while the core does not run the app sends no proxy: the last one is kept, marked, so the
        // widget still says which proxy connects next, while the profile is the same
        if next.proxy == nil, let last = loadSnapshot(defaults), last.proxy != nil, last.profile == next.profile {
            next.proxy = last.proxy
            next.group = last.group
            next.type = last.type
            next.flag = last.flag
            next.insecure = last.insecure
            next.proxyStale = true
        }
        guard let stored = try? JSONEncoder().encode(next) else { return }
        defaults.set(stored, forKey: snapshotKey)
        defaults.set(Date().timeIntervalSince1970, forKey: snapshotAtKey)
        reload()
    }

    /// Merges [json]'s keys into the stored snapshot (a null removes one) and reloads the widget:
    /// a widget button that ran without the app's UI shows its outcome before the app sends its
    /// whole snapshot again.
    public static func patchSnapshot(_ json: String) {
        guard let defaults, let patch = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else { return }
        var stored = defaults.data(forKey: snapshotKey).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        for (key, value) in patch {
            stored[key] = value is NSNull ? nil : value
        }
        guard let merged = try? JSONSerialization.data(withJSONObject: stored),
              let next = try? JSONDecoder().decode(WidgetSnapshot.self, from: merged),
              let data = try? JSONEncoder().encode(next) else { return }
        defaults.set(data, forKey: snapshotKey)
        defaults.set(Date().timeIntervalSince1970, forKey: snapshotAtKey)
        reload()
    }

    /// Keeps the link of a widget button that opened the app (WidgetOpenIntent) for the app to
    /// take, and tells a running app at once.
    /// Whether the large widget shows the profile list in its place (Android's 4x4 does too): opened
    /// by its profile card, closed by its button or a pick. One for every large widget: iOS tells a
    /// widget's intent nothing of which widget it came from.
    public static var picking: Bool { defaults?.bool(forKey: pickingKey) ?? false }

    public static func setPicking(_ open: Bool) {
        defaults?.set(open, forKey: pickingKey)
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

    /// The packet tunnel's status: "started", "stopped", and "connecting" or "disconnecting" from
    /// the widget's own tap until the tunnel answers. The widget follows it while the app does not
    /// run, as when the VPN is turned off in Settings or stops by itself.
    public static func saveServiceStatus(_ status: String) {
        guard let defaults, defaults.string(forKey: serviceKey) != status else { return }
        defaults.set(status, forKey: serviceKey)
        defaults.set(Date().timeIntervalSince1970, forKey: serviceAtKey)
        reload()
    }

    /// The app's snapshot, with the tunnel's status when that changed after it.
    public static func load() -> WidgetSnapshot {
        guard let defaults else { return WidgetSnapshot() }
        var snapshot = loadSnapshot(defaults) ?? WidgetSnapshot()
        if let service = defaults.string(forKey: serviceKey),
           defaults.double(forKey: serviceAtKey) > defaults.double(forKey: snapshotAtKey) {
            let running = ["on", "waiting", "error", "connecting"].contains(snapshot.status ?? "off")
            let shown: String? = switch service {
            case "stopped" where running: "off"
            case "started" where !running: "on"
            case "connecting" where !running: "connecting"
            case "disconnecting" where running: "disconnecting"
            default: nil
            }
            if let shown {
                snapshot.status = shown
                snapshot.statusText = snapshot.l?[shown]
                snapshot.ping = nil
            }
        }
        return snapshot
    }

    private static func loadSnapshot(_ defaults: UserDefaults) -> WidgetSnapshot? {
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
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
