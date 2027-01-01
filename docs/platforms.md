# Platforms

The Dart code is the same everywhere; what differs is where the core that holds the connection
runs, how it is started, and who reports its status. Each platform has its own `CoreInterface` in
`lib/hiddifycore/core_interface/` ([core-link.md](core-link.md)) and its own native code.

| Platform | Front core (parse, settings) | Connection |
|---|---|---|
| Android | in the app process, port 17078 (`MethodHandler.kt` `setup`) | `BoxService` in `VPNService` or `ProxyService`, same process, port 17079 |
| iOS | in the app, port 17078 | the `HiddifyPacketTunnel` Network Extension, port 17079 |
| macOS | a helper process (`Hiddify Core.app`) or the dylib, port 17080 | a system extension (Developer ID), an app extension (App Store) or a root tunnel service (unsigned builds) |
| Windows, Linux | the FFI library in the app, port 17078 | proxy modes: an engine process on 17079; VPN: the privileged `HiddifyAdminBG` service on 18020; AppImage VPN: a root service on 18021 |

These are the usual ports; one another program holds is replaced by a free one ([core-link.md](core-link.md)).

The native code calls the core through bindings that hiddify-core generates with sing-ffi from its
`platform/ffi` package:

| Platform | Library | `make` target | API |
|---|---|---|---|
| Android | `android/app/libs/hiddify-core.aar` | `android-libs` | Kotlin package `com.hiddify.core`: top-level functions (`setup`, `start`, `close`, …), data classes, `PlatformInterface` |
| iOS | Swift package `ios/Frameworks/HiddifyCore` | `ios-libs` | module `HiddifyCore`: the same functions, value structs and protocols |
| macOS tunnel | Swift package `macos/Frameworks/HiddifyTunnelCore` | `macos-libs` | module `HiddifyCore`: `tunnelStart`, `tunnelStop`, `tunnelPause`, `tunnelWake`, `PlatformInterface` |

The Xcode projects link the packages as local Swift packages. Call the functions as
`HiddifyCore.close(…)`, `HiddifyCore.pause()`: unqualified, Swift picks Darwin's `close` and `pause`.
A change to the core's platform API needs the app's native code changed with it, since
`CORE_URL` takes the core of the draft or the pinned release.

Android's `preBuild` runs `checkHiddifyCore` (`android/app/build.gradle`). It stops the build when
`android/app/libs` holds a gomobile core (`com.hiddify.core.libbox`, cores before 6.1.2) or no
sing-ffi core, and says to run `make android-libs`. A release build also needs Gradle to run on
JDK 21 or newer, because the lint of AGP 9.3 calls Java 21 APIs. The app still compiles for Java 17.

`make build-android-libs` builds the AAR from the submodule with sing-ffi, which finds the NDK
only through `ANDROID_NDK_HOME`, `ANDROID_HOME` or `ANDROID_SDK_ROOT`. When none is set, the
Makefile passes the SDK that Flutter wrote in `android/local.properties` (`sdk.dir`).

## Android

- Native code: `android/app/src/main/kotlin/com/hiddify/hiddify/`.
- Channels: `com.hiddify.app/method` (`setup`, `start`, `stop`, `restart`,
  `get_grpc_server_public_key`), the event channels `com.hiddify.app/service.status` and
  `service.alerts`, and `com.hiddify.app/platform` (installed apps, battery optimization, TV, …).
- Installed apps: what runs by itself (App-based routing, at launch and at every return to the app)
  asks for package names only (`installedPackageNames`). An app's label or icon is read from its
  package, and Android keeps every package opened for that mapped for a while: about 190 MB on an
  emulator with only the system's apps. Only a page that shows the names uses `InstalledApps`.
- Start: the method handler stores the paths, `MainActivity` asks for the VPN (and notification)
  permission, the foreground service starts, `BoxService` sets up the background core, and Dart
  then sends `Start` over gRPC.
- Memory: Android ends the largest apps first when the device runs short, and the battery exemption does
  not prevent it. "Memory limit" (General) is on by default: the core's budget is an eighth of the RAM,
  between 256 and 640 MB (`utils/DeviceMemory.kt`), and the Go runtime is held to three quarters of it.
  While the app's resident memory is above the budget, the core logs it once a minute (`memory_log.go`).
- The Quick Settings tile (`bg/TileService.kt`), shortcuts and always-on start the core natively with
  the last start request; Dart is not involved.
- `ShortcutActivity` is exported: launchers, Tasker and the like start it to connect, disconnect or toggle,
  and Android does not say which app did. "Control from other apps" (`external_control`, on by default,
  General) off makes it only open the app. The kill switch's hold-to-stop refuses a stop either way.
- The service is sticky while it runs, also after a start that waits for a stop to end
  (`bg/StartCommand.kt`): when Android ends the process (low
  memory, a TV's memory cleaner), it starts the service again with no intent, and `BoxService`
  starts the core with the last start request, as for always-on. Android TV has no always-on
  setting, so this is what brings its VPN back. A restart after the user stopped (the
  `started_by_user` preference is false) runs nothing. Neither does a restart after the process
  crashed (Android 11+: the last exit reason is `REASON_CRASH_NATIVE` or `REASON_CRASH`,
  `AppCrashRecorder.lastExitReason`, `StartCommand.isRestartAfterCrash`): the same start would
  crash again in the background, over and over. The VPN stays stopped (with the kill switch on, the
  block comes back) and the crash is offered when the app opens. Below Android 11 there is no exit
  reason, so a restart always starts the core.
- A stop keeps the service in the foreground until the core is closed: the notification says
  "Disconnecting…" (`ServiceNotification.stopping`) and goes last, with the service. Out of the foreground
  but not stopped yet, the process counts as a background service, and MIUI's memory cleaner ended it in
  the middle of the stop (#3160). A stop by the user is also written to the disk first of all
  (`Settings.startedByUser`): the restart above, and the one after a reboot (`bg/BootReceiver.kt`), go by it.
- The status goes from `BoxService` through AIDL (`IServiceCallback`) to `MainActivity` and the event
  channels. Alerts cross AIDL as enum ordinals: never reorder `constant/Alert.kt`.
- Per-app proxy: `VPNService` reads the `per_app_proxy_*` preferences itself.
- The widget never calls `VpnService.prepare` while it is drawn: that call ends another app's running VPN
  (`VpnPermission.given` asks AppOps instead).
- While only the kill switch's block is left, the notification's Stop ends it, also with hold-to-stop.
- The kill switch is the app's own blocking TUN (`bg/KillSwitch.kt`), not the system's. A block
  put up after the core went down is kept in the native-only `kill_switch_blocked` preference: when
  Android ends the process and restarts the service, `BoxService.restoreBlock` puts it up again
  (`StartCommand.restoresBlock`), instead of stopping as a restart after the user's stop does.
- The app draws with OpenGL, not Vulkan: `EnableImpeller` is `false` in `AndroidManifest.xml`, which
  makes Flutter draw with Skia. With Vulkan, Flutter can free a picture after the engine's graphics
  device is gone when the window closes, and the GPU driver aborts the process, which here still
  carries the VPN (#2812, Mali and Adreno). Remove it with the first stable Flutter that has
  flutter/flutter#196902 (3.50.3 does not). `ImpellerBackend=opengles` is no substitute: the engine
  reads it in debug and profile builds only.
- Android has no `reset`, `set_kill_switch`, `set_always_on` or `setup_vpn`; those are iOS methods.
- While `network-bonding` is on, `bg/CombinedNetworks.kt` requests mobile data, Wi-Fi and Ethernet for as long
  as the service runs (Android turns mobile data off on Wi-Fi otherwise), and has the core read the
  networks again when one comes, goes or changes (`DefaultNetworkListener.refresh`).
- The home screen widget (`widget/HomeWidget.kt`) comes in four sizes, one provider each (`WidgetSize`:
  the 4x1 bar, 2x2, 4x2 and 4x4), and each resizes to the others. It draws one of their layouts in several
  forms (`HomeWidget.Fit`): the bar narrow or wide (the ping at its end), with or without the subscription's
  use, with or without the row of buttons picked on its settings screen (`WidgetConfigActivity`), and the
  short 4x4 with a smaller Hi button. `HomeWidget.room` sums the dp each form needs from its layout's parts,
  and the largest form that fits is shown, so the row and then the use give way before anything is cut. The
  ping counts in every state, so the form does not change when the widget connects. From Android 12 the
  launcher picks the form by size and the 4x4 shows its own profile list; before, `HomeWidget.pick` picks it
  from the size the launcher reports. Change `room` with the layouts (`res/layout/widget_*.xml`; their `_fa`
  copies come from `tool/gen_widget_fa_layouts.py`).
- Texts Android shows without the app (the app icon's menu, the launcher's widget list, the notification, the
  widget before the app ran) are in `res/values/strings.xml` and follow the phone's language, not the app's.
  `values-fa`, `values-ru` and `values-zh-rCN` translate them, all of them (`android_strings_test.dart`); other
  languages show English. A text the app has too is the same in `assets/translations`: change both.
- The widget shows the app's snapshot (`lib/features/home_widget/home_widget_sync.dart`), with the service's
  status when that is newer. A stop takes the connection's keys (server, ping) out of the snapshot, and a
  change made without the app leaves its time as it was, or an old status would win. Its Hi button starts and stops the service without the app. Before the core
  starts, `BoxService` sends it the options the app wrote last (`core_start_options.json`), so a connection
  from the widget has the current settings. The service starts only what the core last ran: after a profile
  was picked while disconnected, the Hi button opens the app to connect, since the core's start without the
  app takes only a path and would keep it without the profile's name and the memory limit setting.
- The other buttons, a profile picked in the widget and the subscription's update run without the app
  (`home_widget_background.dart`, in an engine of the widget's own, `WidgetTapWorker`; while the app runs, the app does
  them: the tap goes to its isolate's port, `homeWidgetAppPortName`, whenever native
  `HomeWidgetHandler` says the app's engine is attached, `appEngineRunning`, however busy that isolate
  is; a name left by an engine Android destroyed is dropped then). The work lasts until the
  app is done: Android cuts an app in the background off the network after 5 s. The background engine
  lives on with the process, for the next tap. An update the app itself ran ends with its UI, and
  `HomeWidget.onAppGone` takes its ring off. The taps read the preferences again, change the setting and, while connected, send the new options to
  the core and reload it as the app does (`hotReloadCore`; a restart is waited for on the core's
  status, `restartAndConfirm`, since its answer is not the outcome). A tap opens the app instead when the app must
  ask or warn first (`widgetTogglesNeedingApp`, or the VPN permission), or when the engine cannot reach the
  running core (`HomeWidget.coreReachable`: `BoxService` left no `server.pem`). Extra security or the
  unblocker turned on before its provider's terms (WARP, Psiphon) were agreed to opens the app on their
  dialog (`chainTermsNeededFor`); an agree turns it on, a decline leaves it off. Switching between VPN and
  proxy only while connected moves the connection to the other service: the app reconnects while its UI
  runs, `BoxService.move` does it otherwise. The subscription's update sets up the
  app's own core for the download and closes it after; while connected, it goes through the connection.
- Store listing for IzzyOnDroid (the F-Droid-compatible repository that ships the signed APK of the
  GitHub release): `fastlane/metadata/android/<locale>/` (`title.txt`, `short_description.txt` of at
  most 80 characters, `full_description.txt`, `images/`, and `changelogs/<versionCode>.txt`, where
  the versionCode is the `+N` of `pubspec.yaml`'s version). Every ABI APK has the same versionCode.
- The self-hosted F-Droid repo (`.github/workflows/fdroid-repo.yml`, on `gh-pages`) is built from the
  APKs of a release by `build.yml`'s `fdroid` job, for prod version tags only, or by hand
  (`workflow_dispatch`). Not on `release: published`: releases made with GITHUB_TOKEN start no workflow.
  Without the `FDROID_KEYSTORE_B64` secret it only warns.

## iOS

- `ios/Runner/` (app, `Handlers/`, `VPN/VPNManager.swift`), `ios/HiddifyPacketTunnel/` (the
  extension), `ios/Shared/`, `ios/HiddifyWidget/`. Channel names come from `SERVICE_IDENTIFIER` in
  `ios/Base.xcconfig`.
- `ScreenStateObserver` runs its display-on callback under the observer lock and does nothing after
  `stop()`.
- The extension starts its own core from the last request when iOS starts it (On-Demand, Settings, the
  widget); otherwise it waits for the app's `Start`. `TunnelStart` tells them apart by the port option only
  the app passes: iOS passes options of its own in an On-Demand start (`is-on-demand`).
- `WidgetVPN` (`ios/Shared/WidgetIntents.swift`) starts and stops the saved VPN profile without the app's
  screen: for the home screen widget's Hi button (`ToggleVPNIntent`, iOS 17) and the Control Center toggle
  `HiddifyControl` (`SetVPNIntent`, iOS 18). iOS runs both intents in the app's process, in the background
  (`ForegroundContinuableIntent`). After each the app stays awake for a moment (`WidgetVPN.tellApp`,
  `homeWidgetSwitched`): it sends the widget the server the core uses, and closes its own core, which would
  be dead once iOS suspended the app. A tap waits up to 20 s for the tunnel (`WidgetVPN.answerLimit`): iOS
  redraws the widget for free only when the tap ends, and may put a later redraw off by a quarter of an
  hour. Until then the Hi button shows what the tap asked for ("Connecting…", "Disconnecting…", "Tap again
  to stop"): it is a `Toggle`, whose two states iOS draws ahead (`WidgetToggle`, `WidgetSnapshot.tap`). A
  second tap can not cancel the first: iOS runs it after, and one on the Hi button within a second of the
  first one's end does nothing (`WidgetVPN.switchedAt`), or it would undo it. Both start the
  profile the core was last started with (`WidgetShared.startedProfile`). When the active one is another,
  or the app has not made the VPN profile yet, the Hi button opens the app to connect and the toggle stays
  off: before iOS 26 a control's intent opens the app always or never. A start turns On-Demand on again when Always-on is
  set (`WidgetShared.alwaysOn`). `WidgetShared.reload` refreshes the widget and the toggle whenever the
  app or the tunnel writes its status. CI checks that both
  intents are in the extension's App Intents metadata (`verify_ios_widget_intents.py`). The toggle's
  icon is the filled Hiddify mark, white when off and in the brand's blue when on, as the system's flashlight: a
  custom SF Symbol in the widget's `Assets.xcassets` (`hiddify.mark.fill`)
  (Control Center draws only symbols: an image asset shows as a dashed question mark, and a drawn
  view such as `HiddifyLogo` not at all). A symbol needs its three weights (Ultralight, Regular, Black):
  with a single one Control Center shows an empty circle.
- The home screen widget comes in three sizes drawn as Android's (`HiddifyWidgetViews.swift`: `SmallFace`,
  `MediumFace`, the large face; `ProfileCard`, `ProxyCard`, `Palette`). The app writes what it shows into
  the App Group (`WidgetShared`, key `widget.snapshot`, from `home_widget_sync.dart`). A tap that needs no
  screen runs the app's Dart code in the background (`WidgetActionIntent`, `HomeWidgetBackgroundWorker`):
  settings, a profile picked in the widget's list, the subscription update. The list comes in pages, as a
  widget shows no dialog and does not scroll: `WidgetPickIntent` opens it, turns its pages and closes it.
  The 2x2, too small for it, opens the app's. While the app runs they are handed to it as on Android (`appEngineRunning`, kept by
  `WidgetAppEngineMark`; cleared at each launch, as a killed app leaves it behind), and the intent waits
  until the app is done, since iOS suspends it right after.
  The update runs on after the intent returns, since iOS redraws a widget only then, so the widget
  turns its arrows meanwhile: one timeline entry a second, each a turn further, as a widget runs no animation
  of its own (only in a widget that shows the update button). They end as failed when iOS gives the app no more time or the Dart code did
  not run (`AppDelegate`), and after `WidgetShared.updateLimit` when the app's process ended with it; a tap on
  it does nothing. A tap that must ask first opens the app (`WidgetOpenIntent`), which takes the
  link from the App Group (`takeOpenLink`, `runOpenedWidgetLink`): the profile picker (over the home page),
  the kill switch, proxy mode, a chain whose terms are not agreed to. The buttons under the 4x4 are chosen
  in the widget's settings (`WidgetButtonsIntent`). The empty room opens the app through `OpenArea`: iOS gives a tap
  beside a widget's buttons to the nearest one, not to `widgetURL`. With hold-to-stop, a first tap that would stop
  only asks for a second within 5 s (`WidgetVPN.tapped`, `WidgetShared.armStop`): the Hi button's while connected or
  connecting, and the Control Center toggle's, which stays on.
- The faces fit the height iOS gives them (`FittedHiButton`, `LargeFace`): an iPhone SE's and an iPad mini's are
  lower. The gallery, Edit Widget and two VoiceOver texts come from `ios/HiddifyWidget/Localizable.xcstrings`, as iOS
  asks for them without the app; each string's comment is its key in `assets/translations`: change both.
- The extension hears the running connection from its core (`ConnectionListener`, hiddify-core
  `v2/hcore/connection_info.go`): the state, the ping, the server and the chain hop, each time one changes, also
  with the app suspended or closed. It keeps them in the App Group (`WidgetShared.saveConnection`). A new state or
  server reloads the widget; a new ping alone waits for the widget's next look, every 15 minutes while connected
  (`reloadPolicy`), as iOS allows a widget a few dozen reloads a day and may put any of them off. A tap that
  connects waits up to 8 s for the first ping (`WidgetVPN.settled`), within the 20 s, so its free redraw shows it.
- `WidgetShared.load` alone decides the status shown: the app's snapshot, or the tunnel's status when that is
  newer and says something else, without the old connection's proxy and ping; while connected, the connection the
  tunnel told, when it is newer or the app had no ping yet (`WidgetSnapshot.follow`). A patch from a widget button
  keeps the snapshot's time. Each time the widget is drawn, `WidgetShared.follow` corrects the status by the
  tunnel's real one, since nothing writes "stopped" when iOS ends the extension; "connecting" and
  "disconnecting" get 30 s first.
- The extension leaves the core's certificate in `grpc/server.pem`, for a widget button that runs without the
  app's own core. While connected without it, the widget's buttons open the app (`WidgetShared.coreReachable`).
- Known limits: a connect from the widget while the app is closed starts the tunnel with the settings the
  app last saved. A new ping can show up to a quarter of an hour late, later when iOS puts the look off. The
  4x2 leaves an active chain to the badge on the Hi button.
- `VPNManager` owns the VPN profile: the kill switch is `includeAllNetworks`, always-on is On-Demand.
- The user's stop always turns On-Demand off. The app's own stop (`byUser: false`: a clean-up, or the one before each
  connect) turns it off for a live tunnel, which iOS would start again at once, and leaves it on when the tunnel is
  already down. iOS can then bring the tunnel up, with the last profile, just before a connect: `VPNManager.connect`
  turns On-Demand off and ends that tunnel before it starts its own, and turns On-Demand on again only after that
  start, or iOS could start the tunnel first once more.
- `VPNManager` throws what goes wrong, and `MethodHandler` answers the app with its code: `VPN_PERMISSION` (the user, or a
  restriction, did not let the app add its VPN profile), `SETUP_CONNECTION` or `RESET`. `CoreInterfaceMobile` shows
  it as the reason that the core stopped. "Reset VPN profile" waits until iOS removed the profile, so a connect
  after it makes a new one and iOS asks for permission again.
  A connect that has no profile asks once: `setup`, which runs before each connect, keeps why it failed in `setupError`,
  and `connect` throws that instead of asking again.
- iOS keeps APNs out of an `includeAllNetworks` tunnel (`excludeAPNs`, on by default, iOS 16.4+). "Push
  notifications through the VPN" (`kill-switch-apple-push`, off by default; on the kill switch page and in the
  routing options, where turning it on turns the kill switch on too) turns that off, and
  `ConfigOptionRepository.withKillSwitch` puts two proxy rules for `push.apple.com` and port
  5223 on Apple's push ranges ahead of the routing list. It does nothing with the kill switch off, and the
  VPN profile change takes effect on the next connect.
- The extension has a tight memory limit. The app closes its front core when it goes to the
  background (`closeFront`) and sets it up again on return; do not open extra channels to the
  extension.

### Betas and TestFlight

TestFlight reviews the first build of a version in full, which takes long; a later build of the same
version may skip that. So the betas of a version carry its number from the start:

- The tags `v6.3.0.b1`, `v6.3.0.b2`, … and then `v6.3.0` (`make release` asks for the version) all
  build the version 6.3.0. Only the build number rises, by itself (`next-build-number`).
- The app shows `6.3.0.b1`: the Makefile takes `b1` from the tag (`APP_BETA`) and passes it as the
  `beta` define (`Environment.beta`, `AppInfoEntity.fullVersion`). TestFlight and the system's
  settings show 6.3.0 and the build number.
- A beta is a dev build: Google Play's open testing, no F-Droid, the core of the draft release.
  hiddify-core's CI makes that draft only by hand: run it there before tagging a beta.
- On Windows a beta has an MSIX too, with a version of its own ([microsoft-store.md](microsoft-store.md)).
- Outside a store, `releaseOrder` tells the updater that 6.3.0.b1 < 6.3.0.b2 < 6.3.0.
  `AppUpdateNotifier.autoCheck` looks for a new release after the start and while the app runs:
  once a day, every 6 hours with beta updates on (a beta build turns them on). TestFlight updates
  its own builds.
- `AppUpdater` downloads the update and opens its installer. Android asks for the permission to install
  apps first, and Android 11 ends the app when the user gives it: the verified file is noted in the
  preference `pending_update_install`, and `AppUpdater.resumeInstall` opens the installer at the next start,
  once. The share button of `NewVersionDialog` gives the direct link of the file for this device
  (`AppUpdater.downloadLink`), or the release page where the app can not update itself.
- The release's list, which has the SHA-256 the update is checked with, and the update itself do not come through a
  GitHub proxy (`github-proxy`) with an http address: anyone on the way could change both. Other downloads do.
- On Linux the Debian package is installed by the app: `DebInstaller` runs `apt-get install` as root through
  `pkexec`, on a copy of the package whose SHA-256 root checks again. Ubuntu's App Center refuses a package
  opened from a file; `xdg-open` is used only where pkexec can not ask or apt-get is missing. The updated app
  (this one or the AppImage) starts after the running one has ended (`restartIntoProvider`), since the app
  has one instance.
- Once the App Store approves 6.3.0 it takes no more builds: the next beta needs a new version, `v6.3.1.b1`.

### iOS Simulator

The simulator runs no Network Extension, so there the app runs the connection as a proxy, with no
tunnel: `VPNManager` (its `targetEnvironment(simulator)` parts) sets the connection's core up in the
app's own process, on the same port, with the same statuses as the extension, so everything above it
works as on a device. The app offers only proxy mode there (`ServiceMode.choices`,
`PlatformUtils.hasVpn`), and the kill switch changes nothing. The proxy listens on the Mac's
loopback (mixed port, 12334 by default), so `curl -x http://127.0.0.1:12334 …` on the Mac goes
through it.

The core is held to the extension's 50 MB there too, with its memory limit and OOM killer, so a
profile that is too big for a device shows it ("memory threshold reached ... resetting network" in
the core log). They count only what the Go runtime holds, as the process's footprint is the whole
app's: a little more lenient than a device, and nothing ends the process at 50 MB as iOS does.

Not there: the tunnel and what needs it (the kill switch, On-Demand, per-route behaviour), and the
widget's own VPN buttons (`WidgetVPN`).

Run it: `make ios-prepare`, start a simulator, then `flutter run -d <simulator id>`. The
simulator needs a core that measures its memory this way (`extensionLimits` in `v2/hcore/oom.go`):
an older downloaded core counts the whole app and would keep resetting the network, so build it from
the submodule with `make build-ios-libs`.

## macOS

- `macos/Runner/SystemExtensionController.swift`, `AdminBgServiceController.swift`,
  `macos/HiddifyPacketTunnel/`, `macos/scripts/`, and the xcconfig files in `macos/Runner/Configs/`
  that choose the VPN engine.
- Channel `com.hiddify.app/macos-vpn` and the event channel `macos-vpn-status`; Dart attaches
  `bgClient` to the port and secret that event gives once connected.
- A system extension activates only from `/Applications`. `make macos-run-dev` installs a dev build
  there. Debug builds use the tunnel service.
- A Network Extension VPN survives the app's exit (`persistsAfterAppExit`).
- The extension starts from the VPN profile saved in macOS, so it works with the app closed. macOS
  refuses to save a profile's configuration over 512 KB. The config and its local files are therefore
  compressed (`MacOSVPNController.storeProfile`) and unpacked in `SingBox.Configuration`, which still
  reads the plain text an older app saved. `save` keeps the format the profile has: after an app update,
  the installed system extension stays the old one until the next connect.
- Builds without a Developer ID run the VPN in the root tunnel service, which also holds the kill
  switch's pf rule. `CoreInterfaceMacOS` knows such a build from its bundle
  (`Contents/Resources/TunnelService/install-tunnel-service.sh`, `bundlesTunnelService`), before
  setup: an app whose own core fails to start must still remove the rule when the kill switch is
  turned off.

## Windows and Linux

- The UI needs no elevation. VPN mode goes through the privileged service: the app asks the core
  `NeedAdminBgService`, then streams `EnsureAdminBgService`, which installs or starts it with one
  admin prompt (`_prepareAdminBgService`, `CoreInterfaceDesktopTun._ensureAdminBgAndAttach`). An app the
  user runs elevated has its VPN in its own engine, except with the kill switch's firewall on, which
  only the service keeps: then it uses the service, without a prompt.
- On Windows the service runs from the app's folder only when a user cannot change that: Program Files
  and the Store's `WindowsApps`. Elsewhere (the portable app, or Setup on another drive) it runs from a copy in
  `Program Files\Hiddify VPN Service`. Setup puts the copy there, so that `HiddifyAdmin.exe` does not copy itself, which
  behaviour blockers take for a trojan; only the portable app's still does. Signing is no way around it, as Windows starts a service without
  a look at its signature. `app.path` in the service's data folder names the app it belongs to: with
  that program gone for a minute and no VPN running, the service removes the firewall rule and itself
  (hiddify-core `adminbgservice/app_removed.go`). The Store app has no copy to do that from: only a
  service that still runs after the removal can.
- The root service cannot set the user's system proxy; the app's own core does it
  (`_applyServiceSystemProxy`) and must restore it on stop, service loss and engine crash.
- The kill switch is a firewall rule held by the service (macOS too, in builds with the tunnel
  service). It stays through a crash and a start that failed: a stop the app makes by itself says so
  (`AdminBgStopRequest.keep_kill_switch`, from the `byUser` that every `CoreInterface.stop` is given), as the
  service takes any other for the user's and removes the rule. Turning the kill switch off and stopping the
  service itself remove it too. `killSwitchFirewallReconcilerProvider` releases a leftover one, and when the release
  fails `_releaseFirewall` offers to try again with the administrator prompt.
- Windows: `windows/runner/` (single instance, the `desktop_status`, `session` and `hotkeys` channels),
  `windows/launcher/` (the portable launcher), `windows/packaging/` (Inno, MSIX); see also
  [windows-code-signing.md](windows-code-signing.md) and [microsoft-store.md](microsoft-store.md).
  The Visual C++ runtime (`msvcp140.dll`, `vcruntime140*.dll`) ships next to `Hiddify.exe`, copied
  by `include(InstallRequiredSystemLibraries)` in `windows/CMakeLists.txt` from the compiler that
  built the app. Never bundle a fixed copy (a plugin such as `vclibs`): code built with MSVC 14.40 or
  later crashes on its first `std::mutex` lock with an older `msvcp140.dll`, which Windows loads from
  the app's folder before the system's.
  The portable launcher has none of these DLLs beside it, so it is built with the static runtime (`/MT`) and needs
  only DLLs of Windows itself; `make windows-zip-release` refuses one that does not.
- Linux: `linux/main.cc` ends the process with `_exit` once `g_application_run` returns, so no library
  destructor runs while Flutter's and the Go core's threads still use the library (a segfault in NVIDIA's
  EGL on quit). An `atexit` handler or a static destructor never runs: clean up before the window closes.
- Linux: `linux/` (GTK runner, the `hotkeys` channel on X11, packaging). An AppImage cannot install a service, so
  `AppImageService` runs a root `core-service` with pkexec while the app runs. pkexec, sudo and the password dialogs
  are taken from the system's folders (`systemProgram`), never from PATH, which may start with a folder of the user.
  `linux/packaging/appimage/repackage.sh` writes the `X-AppImage-*` keys into the image's
  `hiddify.desktop` and the update information
  `gh-releases-zsync|hiddify|hiddify-app|latest|Hiddify-Linux-<x64|arm64>.AppImage.zsync`;
  `build-linux.yml` makes that `.zsync` after renaming the image, and the release attaches it.
  `latest` is the newest full (not pre-) release, so AppImageUpdate offers stable versions only.
- Linux needs a running `xdg-desktop-portal` with a FileChooser backend (`-gtk`, `-gnome`, `-kde`…) for
  the file picker (Add profile > File opens nothing without one) and a Screenshot backend for the
  screen QR. fastforge's .deb and .rpm configs have no Recommends, so the packages do not pull it in;
  without a Screenshot backend the screen QR reads the whole X11 screen itself (`LinuxScreenCapture`);
  on Wayland it needs the portal.
- Linux: `use_software_renderer_without_opengl` (`linux/my_application.cc`) tries GTK's OpenGL before
  Flutter starts and picks the software renderer when there is none. GTK leaves desktop OpenGL bound to the
  thread (`eglBindAPI`), while Flutter makes its contexts there expecting EGL's default, OpenGL ES, so the
  check binds OpenGL ES again. Any GTK OpenGL call added before `fl_view_new` must do the same: without it
  the app can abort on Wayland at its first frame (`No provider of eglWaitSyncKHR found`, #3170).
  `FLUTTER_LINUX_RENDERER=opengl` or `software` skips the check.

## Desktop window: tray, Dock and taskbar

- Hiding the window (close to tray, silent start) goes through `WindowNotifier.hide`, and every way
  back through `WindowNotifier.show`. On macOS `hide` normally removes the Dock icon
  (`setSkipTaskbar(true)`), so the app lives in the menu bar.
- The setting "Keep in the Dock / taskbar" (`Preferences.keepInDock`, key `keep_in_dock`, off by
  default) keeps the icon: macOS only orders the window out and keeps the Dock icon, and a click on
  it reopens the window (`AppDelegate.applicationShouldHandleReopen`). Windows and Linux minimize
  instead of hiding, since a hidden window has no taskbar button; `show` restores a minimized
  window and `showOrHide` treats a minimized window as hidden.
- `DesktopStatusBadge` tells the connection's status by the color of the Dock icon or taskbar button,
  the same as the tray icon's (`DesktopBadgeStatus`, see [desktop-control.md](desktop-control.md)).
  macOS recolors the app icon's own pixels (`macos/Runner/DesktopStatusBadge.swift`). Windows
  (`FlutterWindow::SetTaskbarStatus`) sets the window's icon to `app_icon_window.ico` or
  `app_icon_<connected|pending|failed>.ico`, made by `tool/icons/main.go`. The taskbar shows the window's
  icon only while the app has a taskbar identity that no shortcut has (`SetTaskbarIdentity` in
  `windows/runner/main.cpp`, #3204): do not give this id to a shortcut. A button pinned to the taskbar and
  the MSIX keep their own icon. Linux has no way to.
- When the user pins the running app's button, Windows makes a shortcut with the app's identity, and the
  button then shows that shortcut's icon. A shortcut without it, as one pinned from the Start menu or by an
  older version, stays a button of its own beside the running app's, which keeps the window's icon.
- No API recolors the icon of a pinned button or of the MSIX, only a small picture on its corner is possible
  (`ITaskbarList3::SetOverlayIcon`). There, and only there, the head of the logo's "i" gets the status color
  instead (`FlutterWindow::ApplyTaskbarDot`, `status_head_<connected|pending|failed>.ico`): Windows 11 draws
  the corner picture right over it (`TaskbarCornerIsOnLogoHead`; `head` in `tool/icons/main.go` has the
  place). Where it would miss the head, on Windows 10, a right to left Windows and in the MSIX version, it is
  a round dot (`status_dot_*.ico`). None when disconnected. A new app icon needs a new head.
  `windows/runner/taskbar_pin.cpp` looks for a shortcut with the app's identity in the folder where Windows
  keeps the pinned ones and watches it, so pinning or unpinning takes effect at once. The picture is set
  again on `TaskbarButtonCreated`, as Windows forgets it with the button. Windows shows none on small taskbar
  buttons.
- Quitting (`WindowNotifier.exit`) disconnects and stops the core, which takes seconds when the VPN service
  is slow. On Windows the window is hidden first. Not on Linux: Flutter aborts now and then when a window
  is destroyed just after it was hidden. The hidden window gets another title (`exitingTitle`), so that a
  copy started meanwhile does not bring it back: it waits for the old one to end and starts then (`windows/runner/main.cpp`, by the mutex `HiddifyMutex`).
- The app does not pin itself. Windows forbids it, and macOS and most Linux desktops have no
  supported way; the user pins with the system's own menu.

## Rules

- A behaviour that differs by platform goes in that platform's `CoreInterface` or native code, not
  in `if (Platform.isX)` branches spread through features. `lib/utils/platform_utils.dart` has the
  checks for the rest.
- Channel names, status strings, `CoreAlert` names, preference keys read natively and ports must
  match between Dart, Kotlin, Swift and Go.
- A platform change is verified on that platform, and on Android plus one desktop platform when it
  touches shared code.
