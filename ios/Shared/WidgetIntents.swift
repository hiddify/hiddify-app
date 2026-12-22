//
//  WidgetIntents.swift
//  Shared by the app and the home screen widget: the widget's buttons that run the app's own code.
//
//  Both targets build this file, so the widget can name the intents and iOS runs them in the app's
//  process, where the app's Dart code is (home_widget's way). The widget's own build never performs
//  them: its copy of perform does nothing, as nothing sets [WidgetActionIntent.run] there.
//

import AppIntents
import Foundation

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
        // a profile picked in the large widget's list closes it at once; the app redraws the rest
        if link.contains("/widget/profile/") { WidgetShared.setPicking(false) }
        // iOS redraws the widget only once this returns: the update, which takes a while, runs on
        // after it, so the widget shows it under way (the app keeps itself alive for it, AppDelegate)
        if link.contains("/widget/update"), let start = Self.start {
            // a second tap on the ring: the update runs already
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
        // a profile picked in the large widget's list closes it, as in WidgetActionIntent
        if link.contains("/widget/profile/") { WidgetShared.setPicking(false) }
        WidgetShared.saveOpenLink(link)
        return .result()
    }
}
