//
//  HiddifyWidget.swift
//  HiddifyWidget
//
//  The home and lock screen widget: connection, ping, profile and proxy. The app and the packet
//  tunnel reload it when what it shows changes (WidgetShared), so it costs nothing while nothing
//  changes; only while it connects or disconnects does its timeline ask for another look.
//

import AppIntents
import NetworkExtension
import SwiftUI
import WidgetKit

struct HiddifyEntry: TimelineEntry {
    let date: Date
    var data: WidgetData
}

struct HiddifyProvider: TimelineProvider {
    func placeholder(in context: Context) -> HiddifyEntry {
        HiddifyEntry(date: Date(), data: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (HiddifyEntry) -> Void) {
        // the widget gallery shows the sample until the app has said something
        let data = WidgetData(snapshot: WidgetShared.load())
        completion(HiddifyEntry(date: Date(), data: context.isPreview && data.snapshot.l == nil ? .sample : data))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HiddifyEntry>) -> Void) {
        Task {
            let data = await WidgetData.current()
            completion(Timeline(entries: HiddifyEntry.timeline(data), policy: data.reloadPolicy))
        }
    }
}

struct HiddifyWidgetView: View {
    let entry: HiddifyEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        face
            .tintedFace()
            .environment(\.layoutDirection, entry.data.rtl ? .rightToLeft : .leftToRight)
            .environment(\.widgetPersian, entry.data.snapshot.fa ?? false)
            .widgetBackground(isAccessory ? nil : Palette.glass(scheme))
    }

    private var isAccessory: Bool {
        if #available(iOS 16.0, *) {
            return family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
        }
        return false
    }

    @ViewBuilder private var face: some View {
        let data = entry.data
        switch family {
        case .systemSmall:
            SmallFace(data: data).widgetURL(data.smallFaceURL)
        case .systemMedium:
            MediumFace(data: data).widgetURL(data.homeURL)
        case .systemLarge, .systemExtraLarge:
            LargeFace(data: data).widgetURL(data.homeURL)
        default:
            accessoryFace(data)
        }
    }

    @ViewBuilder private func accessoryFace(_ data: WidgetData) -> some View {
        if #available(iOS 16.0, *) {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    CircularFace(data: data)
                }
                .widgetURL(data.homeURL)
            case .accessoryRectangular:
                RectangularFace(data: data).widgetURL(data.homeURL)
            default:
                InlineFace(data: data).widgetURL(data.homeURL)
            }
        }
    }
}

extension View {
    /// The widget's background, where iOS 17 wants it (it then adds the margins itself).
    @ViewBuilder func widgetBackground<Background: ShapeStyle>(_ background: Background?) -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) {
                if let background { Rectangle().fill(background) } else { Color.clear }
            }
        } else if let background {
            padding(16).background(background)
        } else {
            self
        }
    }
}

/// The widget before iOS 17, without Edit Widget's buttons: [HiddifyConfigurableWidget] from 17.
/// Its own kind: two widgets of one kind can not both be in the bundle. A widget placed on iOS 15
/// or 16 before 6.2 is of the kind the configurable one now has, and is placed again once.
struct HiddifyWidget: Widget {
    static var families: [WidgetFamily] {
        var families: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        if #available(iOS 16.0, *) {
            families += [.accessoryCircular, .accessoryRectangular, .accessoryInline]
        }
        return families
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetShared.legacyKind, provider: HiddifyProvider()) { entry in
            HiddifyWidgetView(entry: entry)
        }
        .configurationDisplayName("Hiddify")
        .description("Connection, ping, profile and proxy at a glance.")
        .supportedFamilies(Self.legacyFamilies)
    }

    /// No size from iOS 17, where [HiddifyConfigurableWidget] takes its place.
    private static var legacyFamilies: [WidgetFamily] {
        if #available(iOS 17.0, *) { return [] }
        return families
    }
}

@main
struct HiddifyWidgetBundle: WidgetBundle {
    var body: some Widget {
        // From iOS 17 the widget with Edit Widget's buttons, of the kind the widget always had, so
        // one placed before keeps its place; before 17 the one without. The builder takes no else,
        // so the older one is there on 17 too, offering no size.
        if #available(iOS 17.0, *) {
            HiddifyConfigurableWidget()
        }
        HiddifyWidget()
        if #available(iOS 18.0, *) {
            HiddifyControl()
        }
    }
}


// MARK: - Profile list

/// Opens or closes the large widget's profile list ([WidgetShared.picking]), in the widget itself:
/// the app is not needed for it.
@available(iOS 17.0, *)
struct WidgetPickIntent: AppIntent {
    static var title: LocalizedStringResource = "Profile list"
    static var isDiscoverable = false

    @Parameter(title: "Open")
    var open: Bool

    init() {}

    init(open: Bool) {
        self.open = open
    }

    func perform() async throws -> some IntentResult {
        WidgetShared.setPicking(open)
        return .result()
    }
}

// MARK: - Edit Widget

/// What Edit Widget offers: a switch for each button the large widget can show under it (Android
/// widget/WidgetConfig.kt), in the row's order. Its key is the one the snapshot's toggles and the
/// widget's links use; app-based routing is Android's own. Switches, not one list: iOS 26 gives the
/// timeline an empty list of AppEnum values even when Edit Widget shows the ones picked.
@available(iOS 17.0, *)
struct WidgetButtonsIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Buttons"
    static var description = IntentDescription("Shown in a row under the widget")

    @Parameter(title: "Extra security", default: false) var extra: Bool
    @Parameter(title: "Unblocker", default: false) var unblocker: Bool
    @Parameter(title: "IPv6", default: false) var ipv6: Bool
    @Parameter(title: "Connection sharing", default: false) var lan: Bool
    @Parameter(title: "Kill switch", default: false) var killswitch: Bool
    @Parameter(title: "Proxy mode", default: false) var mode: Bool

    init() {}

    /// The keys of the buttons switched on, in the row's order.
    var buttons: [String] {
        [("extra", extra), ("unblocker", unblocker), ("ipv6", ipv6), ("lan", lan), ("killswitch", killswitch), ("mode", mode)]
            .filter(\.1).map(\.0)
    }

    /// The small and medium widgets have no room for buttons, and do not offer them.
    static var parameterSummary: some ParameterSummary {
        When(widgetFamily: .equalTo, .systemLarge) {
            Summary {
                \.$extra
                \.$unblocker
                \.$ipv6
                \.$lan
                \.$killswitch
                \.$mode
            }
        } otherwise: {
            Summary()
        }
    }
}

/// The timeline of a widget with its buttons, else as [HiddifyProvider].
@available(iOS 17.0, *)
struct HiddifyIntentProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> HiddifyEntry {
        HiddifyEntry(date: Date(), data: .sample)
    }

    func snapshot(for configuration: WidgetButtonsIntent, in context: Context) async -> HiddifyEntry {
        let data = WidgetData(snapshot: WidgetShared.load(), buttons: configuration.buttons, picking: WidgetShared.picking)
        return HiddifyEntry(date: Date(), data: context.isPreview && data.snapshot.l == nil ? .sample : data)
    }

    func timeline(for configuration: WidgetButtonsIntent, in context: Context) async -> Timeline<HiddifyEntry> {
        let data = await WidgetData.current(buttons: configuration.buttons, picking: WidgetShared.picking)
        // the lock screen's faces open the app, so only the home screen's say a second tap stops
        let home = ![.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(context.family)
        return Timeline(entries: HiddifyEntry.timeline(data, armedUntil: home ? WidgetShared.stopArmedUntil : nil), policy: data.reloadPolicy)
    }
}

extension WidgetData {
    /// What the widget shows now, its status corrected by the tunnel's own ([WidgetShared.follow]).
    static func current(buttons: [String] = [], picking: Bool = false) async -> WidgetData {
        let managers = try? await NETunnelProviderManager.loadAllFromPreferences()
        switch managers.map({ $0.first?.connection.status ?? .invalid }) {
        case .connected, .reasserting: WidgetShared.follow(up: true)
        case .disconnected, .invalid: WidgetShared.follow(up: false)
        default: break // on its way, or iOS did not say
        }
        var data = WidgetData(snapshot: WidgetShared.load(), buttons: buttons, picking: picking)
        // the app makes the VPN configuration at its first connection
        data.connectsInApp = managers?.isEmpty == true || !WidgetShared.startsActiveProfile
        data.coreUnreachable = data.running && !WidgetShared.coreReachable
        data.updatingSince = WidgetShared.updatingSince
        return data
    }

    /// Looks again when a connect or disconnect should have been answered.
    var reloadPolicy: TimelineReloadPolicy {
        busy ? .after(Date().addingTimeInterval(WidgetShared.answerWindow + 1)) : .never
    }
}

extension HiddifyEntry {
    /// The entries for [data]: one now, and one when each thing that shows for a while alone ends,
    /// also with the app suspended: an update that never ended ([WidgetShared.updateLimit]), its
    /// outcome, an armed stop ([WidgetShared.stopArmedUntil]).
    static func timeline(_ data: WidgetData, armedUntil: Date? = nil) -> [HiddifyEntry] {
        let now = Date()
        let updatingUntil = data.updatingSince?.addingTimeInterval(WidgetShared.updateLimit)
        let resultUntil = data.snapshot.updateResult != nil ? WidgetShared.updateResultUntil : nil
        let armedUntil = data.up && data.snapshot.holdToStop == true ? armedUntil : nil
        func at(_ date: Date) -> HiddifyEntry {
            func before(_ end: Date?) -> Bool { end.map { date < $0 } ?? false }
            var shown = data
            if !before(updatingUntil) { shown.snapshot.updating = nil }
            if !before(resultUntil) { shown.snapshot.updateResult = nil }
            shown.armed = before(armedUntil)
            return HiddifyEntry(date: date, data: shown)
        }
        return ([now] + [updatingUntil, resultUntil, armedUntil].compactMap { $0 }.filter { $0 > now }.sorted()).map(at)
    }
}

/// The home and lock screen widget from iOS 17: as [HiddifyWidget], with Edit Widget's buttons.
/// Same kind, so a widget placed before keeps its place.
@available(iOS 17.0, *)
struct HiddifyConfigurableWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetShared.kind, intent: WidgetButtonsIntent.self, provider: HiddifyIntentProvider()) { entry in
            HiddifyWidgetView(entry: entry)
        }
        .configurationDisplayName("Hiddify")
        .description("Connection, ping, profile and proxy at a glance.")
        .supportedFamilies(HiddifyWidget.families)
    }
}

// MARK: - Control Center

/// The connect toggle in Control Center, the Lock Screen and the Action Button (iOS 18): the Hi
/// button's twin. Its value is the tunnel's real state, read again each time WidgetShared reloads
/// the controls (the packet tunnel's start and stop, the app's snapshot).
@available(iOS 18.0, *)
struct HiddifyControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: WidgetShared.controlKind, provider: HiddifyControlProvider()) { isOn in
            ControlWidgetToggle("Hiddify", isOn: isOn, action: SetVPNIntent()) { on in
                // the app's own words, in its language, once it has sent a snapshot
                let data = WidgetData(snapshot: WidgetShared.load())
                // Control Center draws only symbols: as the system's flashlight, the filled mark, white
                // while off and in the tint while on
                Label(data.label(on ? "on" : "off"), image: "hiddify.mark.fill")
                    .controlWidgetStatus(Self.status(data, on))
            }
            .tint(Palette.brand)
        }
        .displayName("Hiddify")
        .description("Connects or disconnects the Hiddify VPN.")
    }

    /// What Control Center says for a moment as a tap turns the toggle [on] or off: also why the
    /// toggle then goes back ([WidgetVPN.set]).
    private static func status(_ data: WidgetData, _ on: Bool) -> String {
        if on { return data.label(WidgetShared.startsActiveProfile ? "on" : "openApp") }
        return data.label(data.snapshot.holdToStop == true && WidgetShared.stopArmedUntil == nil ? "tapAgain" : "off")
    }
}

@available(iOS 18.0, *)
struct HiddifyControlProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        // a tap's own "connecting" or "disconnecting" reloads the toggle before the tunnel answers:
        // the asked value stays until then
        await WidgetData.current().up
    }
}

/// The Control Center toggle's action: turns the tunnel on or off, as the toggle asks.
@available(iOS 18.0, *)
struct SetVPNIntent: SetValueIntent {
    static var title: LocalizedStringResource = "Turn Hiddify on or off"
    static var description = IntentDescription("Connects or disconnects the Hiddify VPN.")
    static var openAppWhenRun = false
    static var isDiscoverable = false

    @Parameter(title: "Connected")
    var value: Bool

    init() {}

    func perform() async throws -> some IntentResult {
        try await WidgetVPN.set(on: value)
        return .result()
    }
}

// MARK: - Connect and disconnect from the widget

/// The Hi button's tap: starts or stops the packet tunnel from the widget itself, without opening
/// the app. What it does follows the tunnel's real state, not the widget's last picture of it.
@available(iOS 17.0, *)
struct ToggleVPNIntent: AppIntent {
    static var title: LocalizedStringResource = "Connect or disconnect"
    static var description = IntentDescription("Starts or stops the Hiddify VPN.")
    static var openAppWhenRun = false
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        try await WidgetVPN.set(on: nil)
        return .result()
    }
}

/// Starts or stops the packet tunnel from the widget extension (the Hi button, the Control Center
/// toggle). Started this way the tunnel gets no options and starts the core from the app's last
/// request (ExtensionProvider), as when the VPN is turned on in Settings.
enum WidgetVPN {
    static func isRunning(_ manager: NETunnelProviderManager) -> Bool {
        switch manager.connection.status {
        case .connected, .connecting, .reasserting: return true
        default: return false
        }
    }

    /// Turns the tunnel [on] or off; nil turns it the other way from how it is now.
    static func set(on: Bool?) async throws {
        // the app makes the VPN configuration at its first connection; until then only it can
        guard let manager = try await NETunnelProviderManager.loadAllFromPreferences().first else {
            return
        }
        // on its way down: a tap turned it on again
        if manager.connection.status == .disconnecting { return }
        let running = isRunning(manager)
        let start = on ?? !running
        if start == running { return }
        // a second tap on the button while it stopped: iOS runs it once the first is done, and it would
        // turn the VPN on again
        if on == nil, start, WidgetShared.justStopped { return }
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
        } catch {
            WidgetShared.saveServiceStatus("stopped")
            throw error
        }
    }

    /// Waits a moment for the tunnel to go up or down, and says so. iOS draws the widget again for
    /// free only when the tap's intent ends; the tunnel's own reload counts against the widget's daily
    /// budget, and with none left the widget would stay at "Connecting…".
    private static func answer(of connection: NEVPNConnection, start: Bool) async {
        var began = false
        for _ in 0..<40 {
            switch connection.status {
            case .connected:
                if start { return WidgetShared.saveServiceStatus("started") }
            case .disconnected, .invalid:
                // when starting: not under way yet, or it failed
                if !start || began { return WidgetShared.saveServiceStatus("stopped") }
            default: began = true
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }
}
