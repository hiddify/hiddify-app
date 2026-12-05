//
//  HiddifyWidget.swift
//  HiddifyWidget
//
//  The home and lock screen widget: connection, ping, profile and proxy. Its timeline holds one
//  entry and never asks for another: the app and the packet tunnel reload it when what it shows
//  changes (WidgetShared), so it costs nothing while nothing changes.
//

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
        if #available(iOSApplicationExtension 16.0, *) {
            return family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
        }
        return false
    }

    @ViewBuilder private var face: some View {
        let data = entry.data
        switch family {
        case .systemSmall:
            SmallFace(data: data).widgetURL(data.toggleURL)
        case .systemMedium:
            MediumFace(data: data).widgetURL(data.homeURL)
        case .systemLarge, .systemExtraLarge:
            LargeFace(data: data).widgetURL(data.homeURL)
        default:
            accessoryFace(data)
        }
    }

    @ViewBuilder private func accessoryFace(_ data: WidgetData) -> some View {
        if #available(iOSApplicationExtension 16.0, *) {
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
        if #available(iOSApplicationExtension 17.0, *) {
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
        if #available(iOSApplicationExtension 16.0, *) {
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
    }
}
