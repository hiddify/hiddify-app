//
//  PlatformMethodHandler.swift
//  Runner
//
//  Created by Hiddify on 12/27/23.
//

import Flutter
import Combine
import CoreTelephony
import Network
import WebKit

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
        case "sign_in_proxy":
            result(setSignInProxy(port: (call.arguments as? [String: Any])?["port"] as? Int))
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    /// Sends the pages of this app's web views (a VPN server's sign-in page) through the HTTP proxy on
    /// `port` of 127.0.0.1; nil: directly again. False before iOS 17, which cannot.
    public func setSignInProxy(port: Int?) -> Bool {
        guard #available(iOS 17.0, *) else { return false }
        var proxies: [ProxyConfiguration] = []
        if let port, let port = NWEndpoint.Port(rawValue: UInt16(clamping: port)) {
            proxies = [ProxyConfiguration(httpCONNECTProxy: .hostPort(host: "127.0.0.1", port: port))]
        }
        WKWebsiteDataStore.default().proxyConfigurations = proxies
        return true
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
