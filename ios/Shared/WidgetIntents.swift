//
//  WidgetIntents.swift
//  Shared by the app and the home screen widget: the widget's buttons and Control Center's toggle, which run in the app.
//
//  Both targets build this file, so the widget can name the intents and iOS runs them in the app's
//  process, where the app's Dart code is (home_widget's way). The widget's own build never performs
//  them: its copy of perform does nothing, as nothing sets [WidgetActionIntent.run] there.
//

import AppIntents
import Foundation
import NetworkExtension

/// A widget button that acts without opening the app: a setting turned on or off, the
/// subscription's update, a profile picked (`hiddify://widget/toggle/<key>/<on|off>`, `update`,
/// `profile/<id>`). iOS starts the app in the background for it, if it does not run, and the app
/// runs it as its own button does (lib/features/home_widget/home_widget_background.dart).
@available(iOS 17.0, *)
public struct WidgetActionIntent: AppIntent {
    public static var title: LocalizedStringResource = "Widget button"
    public static var isDiscoverable = false
    public static var openAppWhenRun = false

    @Parameter(title: "Link")
    public var link: String

    public init() {}

    public init(link: String) {
        self.link = link
    }

    /// Runs [link] in the app's Dart code: set by the app at launch (AppDelegate), nil in the widget.
    @MainActor public static var run: ((String) async -> Void)?
    /// Starts [link] in the app and returns at once, the app kept awake until it is done: set by the
    /// app at launch (AppDelegate), nil in the widget.
    @MainActor public static var start: ((String) -> Void)?

    /// On the main thread, as the app's own writes to the snapshot: two at once lost one.
    @MainActor public func perform() async throws -> some IntentResult {
        // a profile picked in the widget's list closes it at once; the app redraws the rest
        if link.contains("/widget/profile/") { WidgetShared.setPicking(nil) }
        // iOS redraws the widget only once this returns: the update, which takes a while, runs on
        // after it, so the widget shows it under way (the app keeps itself alive for it, AppDelegate)
        if link.contains("/widget/update"), let start = Self.start {
            // a second tap: the update runs already
            if WidgetShared.updatingSince != nil { return .result() }
            WidgetShared.patchSnapshot(#"{"updating":true,"updateResult":null}"#)
            start(link)
            return .result()
        }
        await Self.run?(link)
        return .result()
    }
}

/// A widget button that opens the app, which then does what the button asks where it must ask or
/// warn first (widgetTogglesNeedingApp): turning the kill switch on, a chain whose terms are not
/// agreed to yet, proxy mode. The link waits in the app group until the app takes it
/// (WidgetShared.takeOpenLink): a `hiddify://` link would do, but any page or app can send one,
/// and only the widget and the app write the group.
@available(iOS 17.0, *)
public struct WidgetOpenIntent: AppIntent {
    public static var title: LocalizedStringResource = "Open Hiddify for a widget button"
    public static var isDiscoverable = false
    public static var openAppWhenRun = true

    @Parameter(title: "Link")
    public var link: String

    public init() {}

    public init(link: String) {
        self.link = link
    }

    public func perform() async throws -> some IntentResult {
        // a profile picked in the widget's list closes it, as in WidgetActionIntent
        if link.contains("/widget/profile/") { WidgetShared.setPicking(nil) }
        WidgetShared.saveOpenLink(link)
        return .result()
    }
}

/// The Control Center toggle's action: turns the tunnel on or off, as the toggle asks.
@available(iOS 18.0, *)
public struct SetVPNIntent: SetValueIntent {
    public static var title: LocalizedStringResource = "Turn Hiddify on or off"
    public static var description = IntentDescription("Connects or disconnects the Hiddify VPN.")
    public static var openAppWhenRun = false
    public static var isDiscoverable = false

    @Parameter(title: "Connected")
    public var value: Bool

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await WidgetVPN.tapped(on: value)
        return .result()
    }
}

// MARK: - Connect and disconnect from the widget

/// The Hi button's tap: starts or stops the packet tunnel from the widget itself, without opening
/// the app. What it does follows the tunnel's real state, not the widget's last picture of it.
@available(iOS 17.0, *)
public struct ToggleVPNIntent: AppIntent {
    public static var title: LocalizedStringResource = "Connect or disconnect"
    public static var description = IntentDescription("Starts or stops the Hiddify VPN.")
    public static var openAppWhenRun = false
    public static var isDiscoverable = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await WidgetVPN.tapped(on: nil)
        return .result()
    }
}

/// Starts or stops the packet tunnel for the Hi button and the Control Center toggle. Their intents
/// run in the app's process, in the background: only the app's code can read from the core which
/// server it uses ([tellApp]). Started this way the tunnel gets no options and starts the core from
/// the app's last request (ExtensionProvider), as when the VPN is turned on in Settings.
enum WidgetVPN {
    static func isRunning(_ manager: NETunnelProviderManager) -> Bool {
        switch manager.connection.status {
        case .connected, .connecting, .reasserting: return true
        default: return false
        }
    }

    /// A tap that turns the tunnel [on] or off, nil for the other way from how it is now: then, also
    /// when that failed, the app follows it.
    @available(iOS 17.0, *)
    static func tapped(on: Bool?) async throws {
        // before anything that waits: the app may be busy starting its Dart code for the last tap
        let now = Date()
        // a second tap on the button while the first still waited for the tunnel ([answer]): iOS runs
        // it once the first is done, and it would undo what that did, turning the VPN off just as it
        // came up, or on again. The toggle says the state it asks for, so it needs no such guard
        if on == nil, let last = await switchedAt, now.timeIntervalSince(last) < 1 { return }
        do {
            try await set(on: on)
        } catch {
            await tellApp()
            throw error
        }
        await tellApp()
    }

    /// When a tap last ended that turned the tunnel on or off, answered or not. In memory: iOS runs the
    /// taps that waited in the same process, and only a tap sets it, not a tunnel that stopped by itself.
    @MainActor private static var switchedAt: Date?

    /// The app follows each tap (home_widget_sync), and the intent does not wait for it. Connected, it
    /// reads the server and its ping from the core and sends them to the widget: the tunnel itself
    /// only says that it is up. Always it closes its own core, which it set up as iOS started it for
    /// the tap: left open, the core is dead once iOS suspended the app, and the app can not connect.
    @available(iOS 17.0, *)
    @MainActor private static func tellApp() {
        WidgetActionIntent.start?("hiddify://widget/switched")
    }

    private static func set(on: Bool?) async throws {
        // the app makes the VPN configuration at its first connection; until then only it can
        guard let manager = try await NETunnelProviderManager.loadAllFromPreferences().first else {
            return
        }
        // on its way down: a tap turned it on again
        if manager.connection.status == .disconnecting { return }
        let running = isRunning(manager)
        let start = on ?? !running
        if start == running { return }
        // the kill switch's hold-to-stop: a widget has no long press, so a first tap on a running
        // widget arms the stop and a second one in its window stops, as on Android
        let armed = WidgetShared.stopArmedUntil != nil
        if !start, !armed, WidgetShared.load().holdToStop == true {
            WidgetShared.armStop(true)
            return
        }
        if armed { WidgetShared.armStop(false) }
        if !start {
            WidgetShared.saveServiceStatus("disconnecting")
            // on-demand (always on) would start it again at once: the app's disconnect turns it off too
            if manager.isOnDemandEnabled {
                manager.setOnDemand(false)
                try? await manager.saveToPreferences()
            }
            manager.connection.stopVPNTunnel()
            await answer(of: manager.connection, start: false)
            await MainActor.run { switchedAt = Date() }
            return
        }
        // it would connect the profile of the last start, not the one the widget shows: the Hi button
        // opens the app then; a control can not before iOS 26, and stays off
        guard WidgetShared.startsActiveProfile else { return }
        WidgetShared.saveServiceStatus("connecting")
        do {
            let alwaysOn = WidgetShared.alwaysOn && !manager.isOnDemandEnabled
            if !manager.isEnabled || alwaysOn {
                manager.isEnabled = true
                if alwaysOn { manager.setOnDemand(true) }
                try await manager.saveToPreferences()
                try await manager.loadFromPreferences()
            }
            try manager.connection.startVPNTunnel()
            await answer(of: manager.connection, start: true)
            await MainActor.run { switchedAt = Date() }
        } catch {
            WidgetShared.saveServiceStatus("stopped")
            throw error
        }
    }

    /// How long a tap waits for the tunnel to go up or down. A slow server or an old iPhone needs more
    /// than a few seconds, and iOS ends an app's work in the background after about 30.
    static let answerLimit: TimeInterval = 20

    /// Waits for the tunnel to go up or down, and says so; once up, after a moment for the first ping
    /// ([settled]). iOS draws the widget again for free only as the tap's intent ends. Any later reload,
    /// the tunnel's own too, counts against the widget's daily budget, and iOS may put it off by a
    /// quarter of an hour: the widget stayed at "Connecting…" with the VPN on (#3042).
    private static func answer(of connection: NEVPNConnection, start: Bool) async {
        let end = Date().addingTimeInterval(answerLimit)
        guard let status = await answer(start: start, status: { connection.status }) else { return }
        if status == "started" {
            await settled(within: min(settleLimit, end.timeIntervalSinceNow)) { WidgetShared.connection?.status }
        }
        WidgetShared.saveServiceStatus(status)
    }

    /// How long a tap that connected waits for the first ping, within [answerLimit].
    static let settleLimit: TimeInterval = 8

    /// Waits until the tunnel's core knows whether a proxy answers, so the redraw at the tap's end shows
    /// that and not "Searching for freedom…", which stayed until iOS allowed another one (#3110).
    static func settled(within limit: TimeInterval, status: () -> String?) async {
        let end = Date().addingTimeInterval(limit)
        while Date() < end, status() ?? "waiting" == "waiting" {
            do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
        }
    }

    /// What the tunnel's [status] came to, nil when it did not within [limit] or iOS cancelled the tap.
    static func answer(start: Bool, within limit: TimeInterval = answerLimit, status: () -> NEVPNStatus) async -> String? {
        var began = false
        let end = Date().addingTimeInterval(limit)
        while Date() < end {
            switch status() {
            case .connected:
                if start { return "started" }
            case .disconnected, .invalid:
                // when starting: not under way yet, or it failed
                if !start || began { return "stopped" }
            default: began = true
            }
            // a cancelled task no longer sleeps: the loop would spin until [limit]
            do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return nil }
        }
        return nil
    }
}
