import Cocoa
import FlutterMacOS
import UserNotifications

@main
class AppDelegate: FlutterAppDelegate {
  // Launchd and the install script must never open the Flutter UI. Intercept every CLI form the
  // root service uses and run parseCli from the bundled hiddify-core instead:
  //   Hiddify --tunnel … | Hiddify tunnel … | Hiddify admin_bgservice …
  // and the command line control of the running app: Hiddify app …
  static func main() {
    #if !HIDDIFY_APP_STORE
    // the App Store build has no root service to run for
    let arguments = CommandLine.arguments
    if arguments.count >= 2 {
      switch arguments[1] {
      case "--tunnel", "tunnel":
        exit(runCoreCommand(["tunnel"] + Array(arguments.dropFirst(2))))
      case "admin_bgservice":
        exit(runCoreCommand(["admin_bgservice"] + Array(arguments.dropFirst(2))))
      case "app":
        // control of the running app from a terminal: Hiddify.app/Contents/MacOS/Hiddify app status
        exit(runCoreCommand(["app"] + Array(arguments.dropFirst(2))))
      default:
        break
      }
    }
    #endif
    exit(NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv))
  }

  private static func runCoreCommand(_ command: [String]) -> Int32 {
    guard let path = Bundle.main.privateFrameworksURL?.appendingPathComponent("hiddify-core.dylib").path,
          let library = dlopen(path, RTLD_NOW),
          let symbol = dlsym(library, "parseCli") else {
      fputs("hiddify-core is missing from the app bundle\n", stderr)
      return 1
    }
    typealias ParseCli = @convention(c) (Int32, UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> UnsafeMutablePointer<CChar>?
    let parseCli = unsafeBitCast(symbol, to: ParseCli.self)
    var argv = ([CommandLine.arguments[0]] + command).map { strdup($0) } + [nil]
    let error = argv.withUnsafeMutableBufferPointer { parseCli(Int32(command.count + 1), $0.baseAddress!) }
    argv.forEach { free($0) }
    guard let error = error else { return 0 }
    defer { free(error) }
    let message = String(cString: error)
    guard message.isEmpty else {
      fputs(message + "\n", stderr)
      return 1
    }
    return 0
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    // https://github.com/leanflutter/window_manager/issues/214
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
  override func applicationDidFinishLaunching(_ aNotification: Notification) {
    super.applicationDidFinishLaunching(aNotification)
    // Request notification authorization
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge]) { _, error in
      if let error = error {
        print("Error requesting notification authorization: \(error)")
      }
    }
  }
  // A click on the Dock icon brings a hidden window back: the icon stays while the window is
  // hidden with "Keep in the Dock", or after a silent start.
  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    if !flag, let window = mainFlutterWindow {
      window.makeKeyAndOrderFront(self)
      NSApp.activate(ignoringOtherApps: true)
    }
    return true
  }
}
