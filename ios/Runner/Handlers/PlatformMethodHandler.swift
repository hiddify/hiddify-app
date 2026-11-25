//
//  PlatformMethodHandler.swift
//  Runner
//
//  Created by Hiddify on 12/27/23.
//

import Flutter
import Combine
import HiddifyCore
import CoreTelephony

public class PlatformMethodHandler: NSObject, FlutterPlugin {
        
    public static let name = "\(Bundle.main.serviceIdentifier)/platform"
    
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: Self.name, binaryMessenger: registrar.messenger())
        let instance = PlatformMethodHandler()
        registrar.addMethodCallDelegate(instance, channel: channel)
        instance.channel = channel
    }
    
    private var channel: FlutterMethodChannel?
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "get_paths":
            result(getPaths(args: call.arguments) as NSDictionary)
        case "region_hints":
            result(regionHints() as NSDictionary)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    /// Hints at the user's country for the leak test, which never leave the device: the time zone's
    /// IANA name, which Dart does not give, and the SIM's country, which iOS 16 and later no longer
    /// tell ("--").
    public func regionHints() -> [String: String] {
        let carriers = CTTelephonyNetworkInfo().serviceSubscriberCellularProviders?.values
        let sim = carriers?.compactMap { $0.isoCountryCode }.first { $0 != "--" } ?? ""
        return ["time_zone": TimeZone.current.identifier, "sim_country": sim]
    }

    public func getPaths(args: Any?) -> [String:String] {
        return [
            "base": FilePath.sharedDirectory.path,
            "working": FilePath.workingDirectory.path,
            "temp": FilePath.cacheDirectory.path
        ]
    }
}
