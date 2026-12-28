import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:hiddify/core/analytics/analytics_controller.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/db/db_error_prompt.dart';
import 'package:hiddify/core/db/db_recovery.dart';
import 'package:hiddify/core/db/provider/db_providers.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/logger/crash/app_crash_store.dart';
import 'package:hiddify/core/logger/logger.dart';
import 'package:hiddify/core/logger/logger_setup.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_migration.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/system_color_schemes.dart';
import 'package:hiddify/core/web/core_files.dart';
import 'package:hiddify/core/widget/native_splash.dart';
import 'package:hiddify/features/app/widget/app.dart';
import 'package:hiddify/features/auto_start/notifier/auto_start_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/desktop_control/app_control_notifier.dart';
import 'package:hiddify/features/home_widget/home_widget_background.dart';
import 'package:hiddify/features/hotkeys/notifier/global_hotkeys_notifier.dart';
import 'package:hiddify/features/log/data/log_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/system_tray/notifier/system_tray_notifier.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/riverpod_observer.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:home_widget/home_widget.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

Future<void> lazyBootstrap(WidgetsBinding widgetsBinding, Environment env) async {
  NativeSplash.preserve(widgetsBinding);
  // in the browser the app's files are its core's: before anything opens one
  useCoreFiles();
  // phase 1 — console and the in-memory history, before the folders are known
  logStart();
  FlutterError.onError = Logger.logFlutterError;
  WidgetsBinding.instance.platformDispatcher.onError = Logger.logPlatformDispatcherError;

  final stopWatch = Stopwatch()..start();

  final container = ProviderContainer(
    overrides: [environmentProvider.overrideWithValue(env)],
    // every provider change with its value: far too much to log by default
    observers: [if (const bool.fromEnvironment('riverpod_log')) RiverpodObserver()],
    // Riverpod 3 retries failing providers by default; a failure must stay visible, as in Riverpod 2
    retry: (_, _) => null,
  );
  // asked now, so the platform answers while the rest starts and the wait before runApp is rarely felt (#2862)
  container.listen(systemColorSchemesProvider, (_, _) {});

  await _init("directories", () => _awaitListened(container, appDirectoriesProvider.future));
  // phase 2 — the folders exist, so app.log can be opened
  logAddFile(container.read(logPathResolverProvider).appFile().path);
  openAppCrashStore(container.read(appDirectoriesProvider).requireValue.workingDir.path);

  final appInfo = await _init("app info", () => _awaitListened(container, appInfoProvider.future));
  await _safeInit("form factor", PlatformUtils.readFormFactor);
  await _init("preferences", () => _awaitListened(container, sharedPreferencesProvider.future));
  // The ring starts at a safe default and only now learns the size the user
  // picked, since nothing could be read from disk before this point.
  logRing.capacity = container.read(Preferences.logBufferSize);

  final enableAnalytics = await _awaitListened(container, analyticsControllerProvider.future);
  if (enableAnalytics) {
    await _init("analytics", () => container.read(analyticsControllerProvider.notifier).enableAnalytics());
  }

  await _init("preferences migration", () async {
    try {
      await PreferencesMigration(sharedPreferences: container.read(sharedPreferencesProvider).requireValue).migrate();
    } catch (e, stackTrace) {
      Logger.bootstrap.error("preferences migration failed", e, stackTrace);
      if (env == Environment.dev) rethrow;
      Logger.bootstrap.info("clearing preferences");
      await container.read(sharedPreferencesProvider).requireValue.clear();
    }
  });

  // A dev build (a .dev tag or the draft release) is a beta: it joins the beta channel, so that
  // it updates to the next beta rather than waiting for a stable release. A store build has no
  // beta channel: the store delivers its updates (TestFlight is the App Store's beta)
  if (env == Environment.dev && appInfo.release.allowCustomUpdateChecker) {
    final build = "${appInfo.version}+${appInfo.buildNumber}";
    if (container.read(Preferences.betaUpdatesJoinedBy) != build) {
      await container.read(Preferences.betaUpdatesJoinedBy.notifier).update(build);
      await container.read(Preferences.betaUpdates.notifier).update(true);
    }
  }

  if (PlatformUtils.isDesktop) {
    await _init("window controller", () => _awaitListened(container, windowNotifierProvider.future));

    final silentStart = container.read(Preferences.silentStart);
    Logger.bootstrap.debug("silent start [${silentStart ? "Enabled" : "Disabled"}]");
    if (!silentStart) {
      await container.read(windowNotifierProvider.notifier).show(focus: false);
    } else {
      Logger.bootstrap.debug("silent start, the window controller left the window hidden or minimized");
    }
    // the app runs without it: a policy or an antivirus may refuse the registry key it is in
    await _safeInit("auto start service", () => _awaitListened(container, autoStartNotifierProvider.future));
  }
  // phase 3 — the file is kept everywhere: after a crash, it is the only log
  // of the run that crashed, and the report sends it. Only errors reach it,
  // and it is cut back when it grows.
  await _init("logging", () async => logFinish(keepFile: true));

  // marks where this run begins, since the file now spans several
  logMarkRun(appInfo.format());
  Logger.bootstrap.info(appInfo.format());

  await _init("translations", () => _awaitListened(container, translationsProvider.future));

  await _init("database", () => _openDatabase(container));
  // the widget's setting buttons, profile pick and subscription update run without the app
  // (home_widget_background), with this build's env. Android starts them itself (WidgetTapWorker)
  if (PlatformUtils.isAndroid || PlatformUtils.isIOS) {
    await _safeInit("widget background", () async {
      await useHomeWidgetAppGroup();
      await HomeWidget.saveWidgetData<String>(homeWidgetEnvKey, env.name);
      if (PlatformUtils.isIOS) await HomeWidget.registerInteractivityCallback(homeWidgetBackgroundCallback);
    });
  }

  await _init("profile repository", () => _awaitListened(container, profileRepositoryProvider.future));

  await _safeInit("active profile", () => _awaitListened(container, activeProfileProvider.future), timeout: 1000);
  await _init(
    "chain profile extra security",
    () => _awaitListened(container, chainProfileNotifierProvider(ChainType.extraSecurity).future),
  );
  await _init(
    "chain profile unblocker",
    () => _awaitListened(container, chainProfileNotifierProvider(ChainType.unblocker).future),
  );
  // kept listening: a hop whose profile is deleted, or that has none yet, takes the active one as soon as that
  // changes. With no listener they are paused, and it was so only after the next start (#3085)
  for (final type in ChainType.values) {
    container.listen(
      chainProfileNotifierProvider(type),
      (_, _) {},
      onError: (error, stackTrace) => Logger.bootstrap.warning("[chain profile] error", error, stackTrace),
    );
  }
  await _safeInit("hiddify-core", () => container.read(hiddifyCoreServiceProvider).init());

  // Eagerly listen to activeProxyNotifierProvider to force synchronous evaluation in microtasks,
  // avoiding lazy build-phase flushes and sibling dependency collisions on the Home page.
  container.listen(activeProxyNotifierProvider, (previous, next) {});

  if (!kIsWeb) {
    if (PlatformUtils.isDesktop) {
      await _safeInit(
        "restore previous connection",
        () => container.read(connectionNotifierProvider.notifier).restoreConnectionOnStartup(),
        timeout: 5000,
      );
      // nothing at start waits for the tray: it updates on every connection change, and a
      // connection restored just above keeps it updating for a while (it used to time out here).
      // Only its first update reaches this listener; later failures are logged by the notifier.
      container.listen(systemTrayNotifierProvider, (_, next) {
        if (next case AsyncError(:final error, :final stackTrace)) {
          Logger.bootstrap.error("[system tray] error", error, stackTrace);
        }
      }, fireImmediately: true);
      // control from the command line (HiddifyCli app ...): listens on the core, waits for nothing
      container.listen(appControlNotifierProvider, (_, next) {
        if (next case AsyncError(:final error, :final stackTrace)) {
          Logger.bootstrap.warning("[app control] error", error, stackTrace);
        }
      });
      // the global hotkeys the user set (Settings > General): waits for nothing, failures are logged
      container.listen(
        globalHotkeysNotifierProvider,
        (_, _) {},
        onError: (error, stackTrace) => Logger.bootstrap.warning("[hotkeys] error", error, stackTrace),
      );
    }

    if (PlatformUtils.isAndroid) {
      await _safeInit("android display mode", () async {
        await FlutterDisplayMode.setHighRefreshRate();
      });
    }
  }

  // the first frame is drawn in the system's colors (Material You), not in the default blue that changed a
  // moment later (#2862); a late answer only brings back that change, so it holds the app for a second at most
  await _safeInit("system colors", () => _awaitListened(container, systemColorSchemesProvider.future), timeout: 1000);

  // the home title draws the logo in the app's first frame, so it must be decoded by then (#2800); if this
  // fails or is slow (on the web the asset is a network request) the logo only appears a moment later, as
  // before, so it never stops the app and holds it for a second at most
  await _safeInit("logo", NativeSplash.precacheLogo, timeout: 1000);

  Logger.bootstrap.info("bootstrap took [${stopWatch.elapsedMilliseconds}ms]");
  stopWatch.stop();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: NativeSplash.cover(const App()),
    ),
  );

  // the router removes the splash after the first frame of its real routes; this only lets the frames through
  // if that screen never comes
  unawaited(Future<void>.delayed(const Duration(seconds: 5), NativeSplash.remove));
  // SentryFlutter.s(DateTime.now().toUtc());
}

/// Opens the database now, so a database the app cannot read is caught here and
/// not by the first screen that lists profiles. One written by a newer version
/// (after a downgrade) or broken (a failed migration, a damaged file) is left
/// alone unless the user wipes it; the profiles that can still be read are then
/// added back to the fresh database.
Future<void> _openDatabase(ProviderContainer container) async {
  Future<void> open() => container.read(dbProvider).customSelect('SELECT 1').get();
  try {
    await open();
    return;
  } on DbNewerThanAppException catch (e) {
    Logger.bootstrap.warning("database is newer than this app: $e");
    await _askWipeDb(container, e);
  } catch (e, stackTrace) {
    if (kIsWeb) rethrow;
    Logger.bootstrap.error("database can not be opened", e, stackTrace);
    await _askWipeDb(container, e);
  }

  Logger.bootstrap.info("wiping the database, as the user chose");
  try {
    await container.read(dbProvider).close().timeout(const Duration(seconds: 3));
  } catch (e, stackTrace) {
    Logger.bootstrap.warning("closing the database failed", e, stackTrace);
  }
  container.invalidate(dbProvider);
  var salvage = DbSalvage.empty;
  try {
    salvage = await salvageDb(await Db.file(), configsDir: container.read(profilePathResolverProvider).directory);
    Logger.bootstrap.info(
      "salvaged ${salvage.profiles.length} profiles and ${salvage.appProxies.length} app proxy entries",
    );
  } catch (e, stackTrace) {
    Logger.bootstrap.warning("salvaging the database failed", e, stackTrace);
  }
  await Db.deleteFiles();
  await open();
  try {
    await restoreSalvage(container.read(dbProvider), salvage);
  } catch (e, stackTrace) {
    Logger.bootstrap.error("adding back the salvaged profiles failed", e, stackTrace);
  }
}

Future<void> _askWipeDb(ProviderContainer container, Object error) async {
  NativeSplash.remove();
  if (PlatformUtils.isDesktop) await container.read(windowNotifierProvider.notifier).show();
  await askWipeDb(container.read(localePreferencesProvider), container.read(translationsProvider).requireValue, error);
}

Future<T> _init<T>(String name, Future<T> Function() initializer, {int? timeout}) async {
  final stopWatch = Stopwatch()..start();
  Logger.bootstrap.info("initializing [$name]");
  Future<T> func() => timeout != null ? initializer().timeout(Duration(milliseconds: timeout)) : initializer();
  try {
    final result = await func();
    Logger.bootstrap.debug("[$name] initialized in ${stopWatch.elapsedMilliseconds}ms");
    return result;
  } catch (e, stackTrace) {
    Logger.bootstrap.error("[$name] error initializing", e, stackTrace);
    rethrow;
  } finally {
    stopWatch.stop();
  }
}

Future<T?> _safeInit<T>(String name, Future<T> Function() initializer, {int? timeout}) async {
  try {
    return await _init(name, initializer, timeout: timeout);
  } catch (e) {
    return null;
  }
}

/// Waits for [future] while listening to it. Riverpod 3 pauses a provider nobody listens to, and a
/// paused StreamProvider never completes its future, so a plain `container.read(p.future)` can hang.
Future<T> _awaitListened<T>(ProviderContainer container, ProviderListenable<Future<T>> future) async {
  final subscription = container.listen(future, (_, _) {});
  try {
    return await subscription.read();
  } finally {
    subscription.close();
  }
}
