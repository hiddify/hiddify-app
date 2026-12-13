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

/// The widget's store in the app group. The app writes its snapshot, the packet tunnel its own
/// status; each write reloads the widget's timeline and the Control Center toggle, and nothing else
/// ever does.
public enum WidgetShared {
    public static let kind = "HiddifyWidget"
    /// The connect toggle in Control Center (iOS 18).
    public static let controlKind = "HiddifyControl"

    private static let snapshotKey = "widget.snapshot"
    private static let snapshotAtKey = "widget.snapshotAt"
    private static let serviceKey = "widget.service"
    private static let serviceAtKey = "widget.serviceAt"

    private static var defaults: UserDefaults? { UserDefaults(suiteName: FilePath.groupName) }

    /// Stores the app's snapshot. While the core does not run the app sends no proxy; the last one
    /// is kept, marked, so the widget still says which proxy connects next, while the profile is
    /// the same.
    public static func saveSnapshot(_ json: String) {
        guard let defaults, let data = json.data(using: .utf8),
              var next = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else { return }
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
        }
        #if os(iOS)
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadControls(ofKind: controlKind)
        }
        #endif
        #endif
    }
}
