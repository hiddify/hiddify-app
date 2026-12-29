import Cocoa
import FlutterMacOS
import window_manager
import LaunchAtLogin
import Network
import WebKit

class MainFlutterWindow: NSWindow {
  private var vpnController: MacOSVPNController?
  private var globalHotkeys: GlobalHotkeys?
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    vpnController = MacOSVPNController(messenger: flutterViewController.engine.binaryMessenger)
    globalHotkeys = GlobalHotkeys(messenger: flutterViewController.engine.binaryMessenger)


 // Add FlutterMethodChannel platform code
    FlutterMethodChannel(
      name: "launch_at_startup", binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    .setMethodCallHandler { (_ call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "launchAtStartupIsEnabled":
        result(LaunchAtLogin.isEnabled)
      case "launchAtStartupSetEnabled":
        if let arguments = call.arguments as? [String: Any] {
          LaunchAtLogin.isEnabled = arguments["setEnabledValue"] as! Bool
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    FlutterMethodChannel(
      name: "com.hiddify.app/desktop_status",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "setStatus":
        let status = (call.arguments as? [String: Any])?["status"] as? String ?? "none"
        DesktopStatusBadge.setStatus(status)
        result(nil)
      case "setConnected":
        // Older Dart builds; prefer setStatus.
        let connected = (call.arguments as? [String: Any])?["connected"] as? Bool ?? false
        DesktopStatusBadge.setConnected(connected)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // the pages of the web views (a VPN server's sign-in page) go through the HTTP proxy on this port
    // of 127.0.0.1; no port: directly again. False before macOS 14, which cannot.
    FlutterMethodChannel(
      name: "com.hiddify.app/platform",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "sign_in_proxy":
        guard #available(macOS 14.0, *) else { return result(false) }
        var proxies: [ProxyConfiguration] = []
        if let port = (call.arguments as? [String: Any])?["port"] as? Int,
          let port = NWEndpoint.Port(rawValue: UInt16(clamping: port))
        {
          proxies = [ProxyConfiguration(httpCONNECTProxy: .hostPort(host: "127.0.0.1", port: port))]
        }
        WKWebsiteDataStore.default().proxyConfigurations = proxies
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    //
    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  // window manager hidden at launch
  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    hiddenWindowAtLaunch()
  }
}
