import UIKit
import Flutter
import AppIntents
import home_widget
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        setupFileManager()
        // before the app's engine, which comes with the scene and marks itself
        WidgetAppEngineMark.set(false)
        if #available(iOS 17.0, *) {
            // the widget's buttons run in an engine of their own (home_widget_background.dart): the
            // plugins, and the handlers it asks for its folders, the core's key and the widget
            HomeWidgetBackgroundWorker.setPluginRegistrantCallback { registry in
                GeneratedPluginRegistrant.register(with: registry)
                AppDelegate.registerWidgetEngineHandlers(registry)
            }
            WidgetActionIntent.run = { link in
                await HomeWidgetBackgroundWorker.run(url: URL(string: link), appGroup: FilePath.groupName)
            }
            // the update, and what follows a connect or disconnect (WidgetVPN.tellApp), go on after
            // the intent returned: iOS is asked for the time before, or it may suspend the app before
            // the work starts. All on the main thread, so the task is ended once.
            WidgetActionIntent.start = { link in
                let updates = link.contains("/widget/update")
                let started = Date()
                var task = UIBackgroundTaskIdentifier.invalid
                func end() {
                    guard task != .invalid else { return }
                    UIApplication.shared.endBackgroundTask(task)
                    task = .invalid
                }
                func fail() {
                    guard updates else { return }
                    WidgetShared.patchSnapshot(#"{"updating":null,"updateResult":"failed"}"#)
                }
                task = UIApplication.shared.beginBackgroundTask(withName: "widget") {
                    // iOS gives no more time: the app is suspended in the middle of it
                    fail()
                    end()
                }
                Task { @MainActor in
                    await HomeWidgetBackgroundWorker.run(url: URL(string: link), appGroup: FilePath.groupName)
                    // Dart waits 25 s for the running app that took the tap over; the app may need longer
                    while updates, task != .invalid, WidgetShared.appUpdates(since: started) {
                        try? await Task.sleep(nanoseconds: 500_000_000)
                    }
                    // Dart ends the update itself: still there, its code did not run, as after an update
                    // of the app that was not opened since
                    if WidgetShared.load().updating == true, !WidgetShared.appUpdates(since: started) { fail() }
                    end()
                }
            }
        }
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    // With UIScene the engine comes up with the scene, after launch: plugins and the app's channels
    // register on it here, not in didFinishLaunching.
    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
        registerHandlers(engineBridge.pluginRegistry)
    }
    
    func setupFileManager() {
        FilePath.prepareWorkingDirectory()
        FileManager.default.changeCurrentDirectoryPath(FilePath.sharedDirectory.path)
    }
    
    /// The handlers the widget's background engine uses: its folders (get_paths), the core's key,
    /// and the widget's own.
    static func registerWidgetEngineHandlers(_ registry: FlutterPluginRegistry) {
        for (name, register) in [
            (MethodHandler.name, MethodHandler.register(with:)),
            (PlatformMethodHandler.name, PlatformMethodHandler.register(with:)),
            (WidgetMethodHandler.name, WidgetMethodHandler.register(with:)),
        ] as [(String, (FlutterPluginRegistrar) -> Void)] {
            if let registrar = registry.registrar(forPlugin: name) { register(registrar) }
        }
    }

    func registerHandlers(_ registry: FlutterPluginRegistry) {
        // The registrar is missing when iOS launches the app without a Flutter engine (a launch in
        // the background, for one): skip the handlers instead of crashing the launch.
        func register(_ name: String, _ register: (FlutterPluginRegistrar) -> Void) {
            guard let registrar = registry.registrar(forPlugin: name) else {
                NSLog("hiddify: no Flutter registrar for \(name), handler not registered")
                return
            }
            register(registrar)
        }
        register(MethodHandler.name) { MethodHandler.register(with: $0) }
        register(PlatformMethodHandler.name) { PlatformMethodHandler.register(with: $0) }
        register(FileMethodHandler.name) { FileMethodHandler.register(with: $0) }
        register(StatusEventHandler.name) { StatusEventHandler.register(with: $0) }
        register(AlertsEventHandler.name) { AlertsEventHandler.register(with: $0) }
        register(WidgetMethodHandler.name) { WidgetMethodHandler.register(with: $0) }
        register(WidgetAppEngineMark.name) { WidgetAppEngineMark.register(with: $0) }
//        LogsEventHandler.register(with: self.registrar(forPlugin: LogsEventHandler.name)!)
//        GroupsEventHandler.register(with: self.registrar(forPlugin: GroupsEventHandler.name)!)
//        ActiveGroupsEventHandler.register(with: self.registrar(forPlugin: ActiveGroupsEventHandler.name)!)
//        StatsEventHandler.register(with: self.registrar(forPlugin: StatsEventHandler.name)!)
    }
}

/// Lets iOS start the app in the background for a widget button when it does not run (home_widget).
@available(iOS 17.0, *)
extension WidgetActionIntent: ForegroundContinuableIntent {}

/// As above, for the Hi button: the app then tells the widget which server the core uses.
@available(iOS 17.0, *)
extension ToggleVPNIntent: ForegroundContinuableIntent {}

/// As above, for the Control Center toggle.
@available(iOS 18.0, *)
extension SetVPNIntent: ForegroundContinuableIntent {}
