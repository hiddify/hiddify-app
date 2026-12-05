//
//  WidgetMethodHandler.swift
//  Runner
//
//  Takes the app's snapshots for the home screen widget (lib/features/home_widget/home_widget_sync.dart).
//

import Flutter

public class WidgetMethodHandler: NSObject, FlutterPlugin {

    public static let name = "\(Bundle.main.serviceIdentifier)/widget"

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: Self.name, binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(WidgetMethodHandler(), channel: channel)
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
        default:
            result(FlutterMethodNotImplemented)
        }
    }
}
