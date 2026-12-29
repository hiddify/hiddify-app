import 'package:flutter/services.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/widget/ambient_motion.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

part 'window_notifier.g.dart';

const minimumWindowSize = Size(368, 568);
const defaultWindowSize = Size(868, 668);

/// The title of the window of an app that is quitting: any but the one windows/runner looks for.
const exitingTitle = 'Hiddify (closing)';

@Riverpod(keepAlive: true)
class WindowNotifier extends _$WindowNotifier with AppLogger {
  /// A silent start leaves the window hidden, so the saved maximized state waits for [show].
  bool _maximizeOnShow = false;

  /// Windows and Linux: [hide] minimized the window to keep its taskbar button, and [show] has
  /// not brought it back yet.
  bool _keptInTaskbar = false;

  @override
  Future<void> build() async {
    if (!PlatformUtils.isDesktop) return;

    // if (PlatformUtils.isWindows) {
    //   loggy.debug("ensuring single instance");
    //   await WindowsSingleInstance.ensureSingleInstance([], "Hiddify");
    // }

    await windowManager.ensureInitialized();
    if (PlatformUtils.isWindows) {
      // Windows ends the session, or a setup closes the app to update it (hiddify-app#2573): the
      // window is often hidden in the tray, and the setup waits for the app to exit.
      const MethodChannel('com.hiddify.app/session').setMethodCallHandler((call) async {
        if (call.method != 'endSession') return;
        loggy.info("windows ends the session, exiting");
        await exit();
      });
    }
    await initWindowState();
  }

  Future<void> saveWindowState() async {
    if (await windowManager.isMaximized()) {
      await ref.read(Preferences.windowMaximized.notifier).update(true);
    } else {
      final size = await windowManager.getSize();
      final position = await windowManager.getPosition();

      await ref.read(Preferences.windowMaximized.notifier).update(false);
      await ref.read(Preferences.windowSize.notifier).update(size);
      await ref.read(Preferences.windowPosition.notifier).update(position);
    }
  }

  Future<void> initWindowState() async {
    final isMaximized = ref.read(Preferences.windowMaximized);
    loggy.debug("window state. maximized: $isMaximized");
    final size = ref.read(Preferences.windowSize);
    loggy.debug("window state. size: $size");
    final position = ref.read(Preferences.windowPosition);
    final isWindowVisible = position != null && await checkWindowVisivility(position, size);
    loggy.debug("window state. position: ${isWindowVisible ? position : "centered"}");
    final silentStart = ref.read(Preferences.silentStart);
    loggy.debug("window state. silent start: ${silentStart ? "Enabled" : "Disabled"}");

    await windowManager.waitUntilReadyToShow(
      WindowOptions(size: size, center: !isWindowVisible, minimumSize: minimumWindowSize),
    );
    if (isWindowVisible) {
      await windowManager.setPosition(position);
      loggy.debug("restoring window to position: $position");
    } else {
      loggy.debug("no previous position found, centering window");
    }
    if (isMaximized) {
      if (silentStart) {
        // Maximizing shows a hidden window on Windows, which would undo the silent start.
        _maximizeOnShow = true;
        loggy.debug("window maximized once it is shown");
      } else {
        await windowManager.maximize();
        loggy.debug("restoring window to maximized state");
      }
    }
    if (!silentStart) {
      // this notifier itself: Riverpod 3 does not let a provider read its own provider
      await show(focus: false);
      loggy.debug("showing app window on start");
    } else if (ref.read(Preferences.keepInDock)) {
      await hide();
      loggy.debug("silent start, kept in the dock or taskbar");
    } else {
      seeWindow(hidden: true);
      loggy.debug("silent start, remain hidden accessible via tray");
    }
  }

  Future<bool> checkWindowVisivility(Offset windowPos, Size windowSize, {double tolerance = 10.0}) async {
    final Rect windowRect = windowPos & windowSize;

    final displays = await screenRetriever.getAllDisplays();

    for (final display in displays) {
      if (display.visiblePosition == null || display.visibleSize == null) {
        continue;
      }
      final Rect monitorRect = display.visiblePosition! & display.visibleSize!;
      if (windowRect.left >= (monitorRect.left - tolerance) &&
          windowRect.top >= (monitorRect.top - tolerance) &&
          windowRect.right <= (monitorRect.right + tolerance) &&
          windowRect.bottom <= (monitorRect.bottom + tolerance)) {
        return true;
      }
    }
    return false;
  }

  /// The window came back some other way than [show] (a click on the Dock icon or the taskbar
  /// button): it is no longer kept in the taskbar, and gets the maximized state a silent start
  /// deferred.
  Future<void> cameBack() async {
    if (await windowManager.isMinimized()) return;
    _keptInTaskbar = false;
    if (!_maximizeOnShow) return;
    _maximizeOnShow = false;
    await windowManager.maximize();
  }

  Future<void> show({bool focus = true}) async {
    seeWindow(hidden: false);
    final keptInTaskbar = _keptInTaskbar;
    _keptInTaskbar = false;
    await windowManager.show();
    // a window kept in the taskbar is minimized, and showing it alone leaves it minimized. GTK on
    // Wayland never reports a window minimized, so Linux restores whenever it was kept there.
    // Restore before maximizing: Windows posts both, and a restore after the maximize undoes it.
    if (!PlatformUtils.isMacOS && ((PlatformUtils.isLinux && keptInTaskbar) || await windowManager.isMinimized())) {
      await windowManager.restore();
    }
    if (_maximizeOnShow) {
      _maximizeOnShow = false;
      await windowManager.maximize();
    }
    if (focus) await windowManager.focus();
    if (PlatformUtils.isMacOS) {
      await windowManager.setSkipTaskbar(false);
    }
  }

  Future<void> hide() async {
    // nothing moves from now on, without waiting for the engine to report the window hidden
    seeWindow(hidden: true);
    final keepInDock = ref.read(Preferences.keepInDock);
    if (keepInDock && !PlatformUtils.isMacOS) {
      // A hidden window has no taskbar button on Windows and Linux; a minimized one keeps it.
      // A window never shown yet (silent start) is minimized first, so it appears minimized.
      final visible = await windowManager.isVisible();
      _keptInTaskbar = true;
      await windowManager.minimize();
      if (!visible) await windowManager.show();
      return;
    }
    await windowManager.hide();
    // macOS: skipping the taskbar removes the Dock icon; the app stays in the menu bar
    if (PlatformUtils.isMacOS && !keepInDock) {
      await windowManager.setSkipTaskbar(true);
    }
  }

  Future<void> showOrHide() async {
    // a window kept in the taskbar is visible but minimized: a tray click brings it back. The flag
    // covers GTK on Wayland, which never reports a window minimized.
    if (await windowManager.isVisible() && !_keptInTaskbar && !await windowManager.isMinimized()) {
      await hide();
    } else {
      await show();
    }
  }

  bool _exiting = false;

  /// Whether the window goes before what [exit] waits for: the VPN service or the core, seconds when one is slow.
  /// It stood there meanwhile, and Windows showed the app as frozen (#3145). Not on Linux: Flutter ended the process
  /// with an abort in one of three quits when the window was destroyed just after it was hidden.
  @visibleForTesting
  static bool hidesOnExit = PlatformUtils.isWindows;

  /// Quits the app.
  Future<void> exit() async {
    if (_exiting) return;
    _exiting = true;
    if (hidesOnExit) {
      seeWindow(hidden: true);
      try {
        // a copy started meanwhile looks for the window by its title. It must not bring this one back, but
        // wait for this copy to end (windows/runner/main.cpp)
        await windowManager.setTitle(exitingTitle);
        await windowManager.hide();
      } catch (e) {
        loggy.warning("error hiding the window on quit", e);
      }
    }
    // A system VPN belongs to macOS and remains connected after the UI quits.
    // The Disconnect action still explicitly stops it and disables on demand.
    if (!ref.read(hiddifyCoreServiceProvider).core.persistsAfterAppExit) {
      await ref
          .read(connectionNotifierProvider.notifier)
          .abortConnection()
          .timeout(const Duration(seconds: 2))
          .catchError((e) {
            loggy.warning("error aborting connection on quit", e);
          });
    }
    // The core runs in a process of its own: it stops now, restoring the system proxy, instead of
    // when it notices the app is gone (an AppImage's files vanish as soon as the app exits).
    await ref.read(hiddifyCoreServiceProvider).core.shutdown().catchError((Object e) {
      loggy.warning("error stopping the core on quit", e);
    });
    // the app quits once: nothing before the last step may keep it from that
    await trayManager.destroy().catchError((Object e) {
      loggy.warning("error removing the tray icon on quit", e);
    });
    await windowManager.destroy();
  }
}
