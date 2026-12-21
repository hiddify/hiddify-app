//
//  WidgetMethodHandler.swift
//  Runner
//
//  Takes the app's snapshots for the home screen widget (lib/features/home_widget/home_widget_sync.dart),
//  and hands the app the link of a widget button that opened it (WidgetOpenIntent).
//

import Flutter

public class WidgetMethodHandler: NSObject, FlutterPlugin {

    public static let name = "\(Bundle.main.serviceIdentifier)/widget"

    private var channel: FlutterMethodChannel?
    private var observer: NSObjectProtocol?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: Self.name, binaryMessenger: registrar.messenger())
        let handler = WidgetMethodHandler()
        handler.channel = channel
        registrar.addMethodCallDelegate(handler, channel: channel)
        // a button that opened the running app: Dart takes the link at once
        handler.observer = NotificationCenter.default.addObserver(
            forName: WidgetShared.openLinkNotification, object: nil, queue: .main
        ) { [weak handler] _ in
            handler?.channel?.invokeMethod("openLink", arguments: nil)
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "update":
            guard let snapshot = call.arguments as? String else {
                result(FlutterError(code: "bad_args", message: "a snapshot string is required", details: nil))
                return
            }
            WidgetShared.saveSnapshot(snapshot)
            result(nil)
        case "takeOpenLink":
            result(WidgetShared.takeOpenLink())
        case "appGroup":
            result(FilePath.groupName)
        case "patch":
            // a widget button that ran without the app's UI (home_widget_background.dart _redraw)
            guard let keys = call.arguments as? String else {
                result(FlutterError(code: "bad_args", message: "a JSON object is required", details: nil))
                return
            }
            WidgetShared.patchSnapshot(keys)
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
}
