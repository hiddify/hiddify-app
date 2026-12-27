//
//  HiddifyWidget.swift
//  HiddifyWidget
//
//  The home and lock screen widget: connection, ping, profile and proxy. The app and the packet
//  tunnel reload it when what it shows changes (WidgetShared); its timeline asks for another look only
//  while it connects or disconnects, and now and then while connected, for a new ping.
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

/// Opens the profile list in the widgets of one size ([WidgetShared.picking]), turns its page, or
/// closes it, in the widget itself: the app is not needed for it.
@available(iOS 17.0, *)
struct WidgetPickIntent: AppIntent {
    static var title: LocalizedStringResource = "Profile list"
    static var isDiscoverable = false

    /// The size whose widgets show the list; none closes it.
    @Parameter(title: "Size")
    var size: String?
    /// The page turned to; none opens the list at the active profile's.
    @Parameter(title: "Page")
    var page: Int?

    init() {}

    init(size: String?, page: Int? = nil) {
        self.size = size
        self.page = page
    }

    func perform() async throws -> some IntentResult {
        WidgetShared.setPicking(size, page: page)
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
        let data = WidgetData(snapshot: WidgetShared.load(), buttons: configuration.buttons, picking: context.family.picking)
        return HiddifyEntry(date: Date(), data: context.isPreview && data.snapshot.l == nil ? .sample : data)
    }

    func timeline(for configuration: WidgetButtonsIntent, in context: Context) async -> Timeline<HiddifyEntry> {
        let data = await WidgetData.current(buttons: configuration.buttons, picking: context.family.picking)
        // the lock screen's faces open the app, so only the home screen's say a second tap stops
        let home = ![.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(context.family)
        let entries = HiddifyEntry.timeline(data, armedUntil: home ? WidgetShared.stopArmedUntil : nil, turns: home && data.showsUpdate)
        return Timeline(entries: entries, policy: data.reloadPolicy)
    }
}

private extension WidgetFamily {
    /// Whether the widgets of this size show the profile list ([WidgetPick] names the size so).
    var picking: Bool { WidgetShared.picking == "\(self)" }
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
        data.pickingPage = WidgetShared.pickingPage
        // the app makes the VPN configuration at its first connection
        data.connectsInApp = managers?.isEmpty == true || !WidgetShared.startsActiveProfile
        data.coreUnreachable = data.running && !WidgetShared.coreReachable
        data.updatingSince = WidgetShared.updatingSince
        return data
    }

    /// Looks again when a connect or disconnect should have been answered. While connected it does so
    /// for a new ping, for which the tunnel asks no reload (WidgetConnection.tellsMore), and in case iOS
    /// put the reload for the first ping off. Not more often: iOS allows a few dozen looks a day.
    var reloadPolicy: TimelineReloadPolicy {
        if busy { return .after(Date().addingTimeInterval(WidgetShared.answerWindow + 1)) }
        guard running else { return .never }
        return .after(Date().addingTimeInterval(status == "waiting" ? 5 * 60 : 15 * 60))
    }
}

extension HiddifyEntry {
    /// The entries for [data]: one now, and one when each thing that shows for a while alone ends,
    /// also with the app suspended: an update that never ended ([WidgetShared.updateLimit]), its
    /// outcome, an armed stop ([WidgetShared.stopArmedUntil]). While an update runs also one each
    /// second, where its arrows show ([turns]): from each to the next they turn once ([UpdateDisc]).
    static func timeline(_ data: WidgetData, armedUntil: Date? = nil, turns: Bool = false) -> [HiddifyEntry] {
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
            if shown.snapshot.updating == true, let since = data.updatingSince {
                shown.updateTurns = Int(date.timeIntervalSince(since)) + 1
            }
            return HiddifyEntry(date: date, data: shown)
        }
        let left = turns ? updatingUntil.map { max(0, Int($0.timeIntervalSince(now))) } ?? 0 : 0
        let turning = (0..<left).map { now.addingTimeInterval(TimeInterval($0 + 1)) }
        return ([now] + (turning + [updatingUntil, resultUntil, armedUntil].compactMap { $0 }).filter { $0 > now }.sorted()).map(at)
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
    /// toggle then goes back ([WidgetVPN.tapped]).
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
