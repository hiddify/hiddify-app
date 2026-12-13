//
//  HiddifyWidget.swift
//  HiddifyWidget
//
//  The home and lock screen widget: connection, ping, profile and proxy. Its timeline holds one
//  entry and never asks for another: the app and the packet tunnel reload it when what it shows
//  changes (WidgetShared), so it costs nothing while nothing changes.
//

import AppIntents
import NetworkExtension
import SwiftUI
import WidgetKit

struct HiddifyEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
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
        let entry = HiddifyEntry(date: Date(), data: WidgetData(snapshot: WidgetShared.load()))
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct HiddifyWidgetView: View {
    let entry: HiddifyEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        face
            .environment(\.layoutDirection, entry.data.rtl ? .rightToLeft : .leftToRight)
            .environment(\.widgetPersian, entry.data.snapshot.fa ?? false)
            .widgetBackground(isAccessory ? nil : Palette.surface(scheme))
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
            // the whole 2x2 is one tap before iOS 17; from 17 the Hi button connects by itself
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
    @ViewBuilder func widgetBackground(_ background: Color?) -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) {
                if let background { background } else { Color.clear }
            }
        } else if let background {
            padding(16).background(background)
        } else {
            self
        }
    }
}

struct HiddifyWidget: Widget {
    private var families: [WidgetFamily] {
        var families: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        if #available(iOS 16.0, *) {
            families += [.accessoryCircular, .accessoryRectangular, .accessoryInline]
        }
        return families
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetShared.kind, provider: HiddifyProvider()) { entry in
            HiddifyWidgetView(entry: entry)
        }
        .configurationDisplayName("Hiddify")
        .description("Connection, ping, profile and proxy at a glance.")
        .supportedFamilies(families)
    }
}

@main
struct HiddifyWidgetBundle: WidgetBundle {
    var body: some Widget {
        HiddifyWidget()
        if #available(iOS 18.0, *) {
            HiddifyControl()
        }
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
                Label(data.label(on ? "on" : "off"), systemImage: "network.badge.shield.half.filled")
            }
        }
        .displayName("Hiddify")
        .description("Connects or disconnects the Hiddify VPN.")
    }
}

@available(iOS 18.0, *)
struct HiddifyControlProvider: ControlValueProvider {
    var previewValue: Bool { false }

    func currentValue() async throws -> Bool {
        // a tap's own "connecting" or "disconnecting" reloads the toggle before the tunnel answers:
        // keep the asked value until the tunnel writes its own status
        switch WidgetShared.load().status {
        case "connecting": return true
        case "disconnecting": return false
        default: break
        }
        guard let manager = try await NETunnelProviderManager.loadAllFromPreferences().first else {
            return false
        }
        return WidgetVPN.isRunning(manager)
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
        let running = isRunning(manager)
        let start = on ?? !running
        if start == running { return }
        if !start {
            WidgetShared.saveServiceStatus("disconnecting")
            // on-demand (always on) would start it again at once: the app's disconnect turns it off too
            if manager.isOnDemandEnabled {
                manager.isOnDemandEnabled = false
                manager.onDemandRules = []
                try? await manager.saveToPreferences()
            }
            manager.connection.stopVPNTunnel()
            return
        }
        WidgetShared.saveServiceStatus("connecting")
        do {
            if !manager.isEnabled {
                manager.isEnabled = true
                try await manager.saveToPreferences()
                try await manager.loadFromPreferences()
            }
            try manager.connection.startVPNTunnel()
        } catch {
            WidgetShared.saveServiceStatus("stopped")
            throw error
        }
    }
}
