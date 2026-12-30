import 'dart:async';

import 'package:accessibility_tools/accessibility_tools.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/core/localization/locale_extensions.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/auto_time.dart';
import 'package:hiddify/core/theme/glass.dart';
import 'package:hiddify/core/theme/system_color_schemes.dart';
import 'package:hiddify/core/theme/theme_preferences.dart';
import 'package:hiddify/core/utils/low_battery.dart';
import 'package:hiddify/core/widget/ambient_motion.dart';
import 'package:hiddify/features/app_based_routing/overview/app_based_routing_notifier.dart';
import 'package:hiddify/features/app_update/notifier/app_update_notifier.dart';
import 'package:hiddify/features/app_update/notifier/app_updater.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connection/widget/connection_wrapper.dart';
import 'package:hiddify/features/crash_report/notifier/crash_report_notifier.dart';
import 'package:hiddify/features/crash_report/notifier/trace_session_notifier.dart';
import 'package:hiddify/features/home_widget/home_widget_sync.dart';
import 'package:hiddify/features/kill_switch/data/kill_switch_firewall.dart';
import 'package:hiddify/features/profile/add/opened_files.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_update_dialog.dart';
import 'package:hiddify/features/shortcut/shortcut_wrapper.dart';
import 'package:hiddify/features/system_tray/notifier/system_tray_notifier.dart';
import 'package:hiddify/features/window/widget/window_wrapper.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:upgrader/upgrader.dart';

bool _debugAccessibility = false;
bool isOnPauseCalled = false;

const _telegramOfferDelay = Duration(minutes: 2);
const _telegramFirstOfferAfter = Duration(days: 3);
const _telegramOfferEvery = Duration(days: 30);

class App extends HookConsumerWidget with WidgetsBindingObserver, PresLogger {
  const App({super.key});

  void onPause(WidgetRef ref) {
    if (PlatformUtils.isDesktop) return;
    isOnPauseCalled = true;
    ref.read(hiddifyCoreServiceProvider).closeFront();
  }

  void onResume(WidgetRef ref) {
    // if (PlatformUtils.isDesktop) return;
    ref.read(hiddifyCoreServiceProvider).init();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isOnPauseCalled && PlatformUtils.isAndroid) ref.invalidate(appBasedRoutingProvider);
      isOnPauseCalled = false;
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    setupStateListener(ref);
    final router = ref.watch(goRouterNotiferProvider);
    final locale = ref.watch(localePreferencesProvider);
    final themeMode = ref.watch(themePreferencesProvider);
    final palette = ref.watch(palettePreferencesProvider);
    final glass = ref.watch(glassPreferencesProvider);
    final autoHours = ref.watch(autoTimePreferencesProvider);
    // auto-by-time: resolve against the local clock, wake at the next
    // boundary, and re-check whenever the app comes back to the foreground
    final clockTick = useState(0);
    useEffect(() {
      if (themeMode != AppThemeMode.autoTime) return null;
      Timer? timer;
      void arm() {
        final now = DateTime.now();
        timer = Timer(
          nextTimeBoundary(
            now,
            lightFromHour: autoHours.lightFromHour,
            darkFromHour: autoHours.darkFromHour,
          ).difference(now) + const Duration(seconds: 1),
          () {
            clockTick.value++;
            arm();
          },
        );
      }

      arm();
      final listener = AppLifecycleListener(onResume: () => clockTick.value++);
      return () {
        timer?.cancel();
        listener.dispose();
      };
    }, [themeMode, autoHours]);
    final effectiveThemeMode = themeMode == AppThemeMode.autoTime
        ? (isDarkByTime(DateTime.now(), lightFromHour: autoHours.lightFromHour, darkFromHour: autoHours.darkFromHour)
              ? ThemeMode.dark
              : ThemeMode.light)
        : themeMode.flutterThemeMode;
    final theme = AppTheme(themeMode, locale.preferredFontFamily, palette: palette, glass: glass);
    // read by bootstrap before the first frame, so the app does not start in the default blue (#2862)
    final systemColors = ref.watch(systemColorSchemesProvider).value;
    final upgrader = ref.watch(upgraderProvider);
    // A window moved to a display of its own (DeX, an external monitor) or back changes what
    // the device is without a restart, so the form factor read at startup goes stale: ask again
    // whenever the window changes. A changed answer rebuilds this widget and, through
    // [FormFactorScope], every page that lays out by [Breakpoint].
    final windowSize = MediaQuery.sizeOf(context);
    useValueListenable(PlatformUtils.foldable);
    useEffect(() {
      PlatformUtils.readFormFactor();
      return null;
    }, [windowSize]);
    final activeBreakpoint = Breakpoint(context).activeBreakpoint;

    ref.listen(foregroundProfilesUpdateNotifierProvider, (_, _) {});
    // a .ovpn or .conf file opened with the app from a file manager, a chat or Explorer
    if (PlatformUtils.isAndroid || PlatformUtils.isWindows) ref.listen(openedProfileFilesProvider, (_, _) {});
    // detailed logging from Report a problem ends on time, also when the app was closed meanwhile
    ref.listen(traceSessionProvider, (_, _) {});
    if (PlatformUtils.isAndroid) ref.listen(appBasedRoutingProvider, (_, _) {});
    if (PlatformUtils.isDesktop) ref.listen(systemTrayNotifierProvider, (_, _) {});
    // a kill switch firewall rule left after a crash goes once the user has turned it off
    if (PlatformUtils.isDesktop) ref.listen(killSwitchFirewallReconcilerProvider, (_, _) {});
    if (PlatformUtils.isAndroid || PlatformUtils.isIOS) ref.listen(homeWidgetSyncProvider, (_, _) {});

    // a crash in the previous run is offered for sending once the first frame is up
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(crashReportNotifierProvider.notifier).checkOnStart();
        // an update whose installer waited for the permission when the system ended the app
        if (PlatformUtils.isAndroid) unawaited(ref.read(appUpdaterProvider.notifier).resumeInstall());
      });
      // outside a store, a new release is looked for a while after the start and then while the app
      // runs (a desktop app can stay in the tray for weeks); each is offered once per run
      String? offeredRelease;
      Future<void> offerUpdate() async {
        final release = await ref.read(appUpdateNotifierProvider.notifier).autoCheck();
        if (release == null || release.fullVersion == offeredRelease) return;
        offeredRelease = release.fullVersion;
        await ref
            .read(dialogNotifierProvider.notifier)
            .showNewVersion(
              currentVersion: ref.read(appInfoProvider).requireValue.presentVersion,
              newVersion: release,
              canIgnore: true,
            );
      }

      final updateCheck = Timer(const Duration(seconds: 20), offerUpdate);
      final updateChecks = Timer.periodic(const Duration(hours: 1), (_) => offerUpdate());
      // the Telegram channel is offered a few days after the first use, then once a month,
      // some minutes into a run so it does not meet the update or crash report dialogs
      final telegramOffer = Timer(_telegramOfferDelay, () async {
        if (!ref.read(Preferences.introCompleted)) return;
        final now = DateTime.now();
        final firstUsed = ref.read(Preferences.firstUsedAt);
        if (firstUsed == null) {
          await ref.read(Preferences.firstUsedAt.notifier).update(now);
          return;
        }
        if (now.difference(firstUsed) < _telegramFirstOfferAfter) return;
        final offered = ref.read(Preferences.telegramChannelOfferedAt);
        if (offered != null && now.difference(offered) < _telegramOfferEvery) return;
        await ref.read(Preferences.telegramChannelOfferedAt.notifier).update(now);
        await ref.read(dialogNotifierProvider.notifier).showTelegramChannel();
      });
      return () {
        updateChecks.cancel();
        updateCheck.cancel();
        telegramOffer.cancel();
      };
    }, const []);

    // updating ActiveBreakpointNotifier value
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(activeBreakpointNotifierProvider.notifier).update(activeBreakpoint);
      });
      return null;
    }, [activeBreakpoint]);
    // Animations stop while the app cannot be seen: they kept a CPU core busy
    // and drained laptop batteries with the window in the background. Hidden
    // and paused already stop the frames. A window without focus, or a minimized
    // one on Wayland (GTK is not told it was minimized, so it is only inactive),
    // keeps updating as usual: connection state, proxies and logs still change.
    // Only the endless decoration (the light around the connect button, the
    // chain icons) stops there, through [ambientMotion]. Reduce animations
    // does not stop it: it only stills the connect button's flowing light
    // (see ConnectionButton). On a phone inactive is a moment under the
    // notification shade or a system dialog, still on screen. Where it may run,
    // it runs for a while after it starts and after each change of the
    // connection, then stands still (see [allowAmbientMotion]); the connect
    // button's light keeps moving.
    final lifecycle = useAppLifecycleState();
    // as soon as it changes: a hidden app draws no frame, so a build would come only once it is back
    useEffect(() {
      seeLifecycle(WidgetsBinding.instance.lifecycleState);
      final listener = AppLifecycleListener(onStateChange: seeLifecycle);
      return listener.dispose;
    }, const []);
    final animate = useValueListenable(appSeen);
    final focused = useValueListenable(windowFocused);
    // a battery under 5% stops it too
    final lowBattery = useLowBattery();
    final decorate =
        animate && !lowBattery && !(PlatformUtils.isDesktop && (lifecycle == AppLifecycleState.inactive || !focused));
    useEffect(() {
      allowAmbientMotion(decorate);
      return null;
    }, [decorate]);
    ref.listen(connectionNotifierProvider, (previous, next) {
      if (previous?.value != next.value) wakeAmbientMotion();
    });
    return FormFactorScope(
      child: TickerMode(
        enabled: animate,
        child: WindowWrapper(
          ShortcutWrapper(
            ConnectionWrapper(
              MaterialApp.router(
                routerConfig: router,
                scaffoldMessengerKey: appScaffoldMessengerKey,
                locale: locale.flutterLocale,
                supportedLocales: AppLocaleUtils.supportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                debugShowCheckedModeBanner: false,
                themeMode: effectiveThemeMode,
                theme: theme.lightTheme(systemColors?.light),
                darkTheme: theme.darkTheme(systemColors?.dark),
                title: Constants.appName,
                builder: (context, child) {
                  final theme = Theme.of(context);
                  // flutter_markdown_plus and window_manager still read the theme of
                  // package:flutter/material.dart, which this app no longer provides: without the
                  // bridge, markdown in the dark theme is drawn with the light theme's colors. No
                  // legacy widget left reads MaterialLocalizations, so no delegates: the legacy ones
                  // would warn for the languages Flutter lacks, such as Turkmen. Remove the bridge
                  // once those packages move to material_ui.
                  // ignore: deprecated_member_use
                  final page = MaterialUiCompatibilityBridge(delegates: const [], child: child ?? const SizedBox());
                  final content = SnackBarHost(
                    child: AppBackground(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (upgrader == null)
                            page
                          else
                            UpgradeAlert(
                              upgrader: upgrader,
                              navigatorKey: router.routerDelegate.navigatorKey,
                              child: page,
                            ),
                          // a manual "update all" sent to the background, above every page and
                          // under the SnackBars, which show where it sits
                          const ProfilesUpdatePill(),
                        ],
                      ),
                    ),
                  );
                  if (kDebugMode && _debugAccessibility) {
                    return AccessibilityTools(checkFontOverflows: true, child: content);
                  }
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    // The page draws behind the bars, but with 3-button navigation, and with
                    // gestures on One UI, Android paints a navigation bar background over the
                    // page's bottom in this color. Without it that strip is dark or black
                    // (#2532).
                    value: SystemUiOverlayStyle(
                      systemNavigationBarColor: theme.scaffoldBackgroundColor,
                      statusBarIconBrightness: theme.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
                      systemNavigationBarIconBrightness: theme.brightness == Brightness.dark
                          ? Brightness.light
                          : Brightness.dark,
                    ),
                    child: content,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // @override
  // Widget build1(BuildContext context, WidgetRef ref) {
  //   setupStateListener(ref);
  //   // setupQuickSettings(ref);
  //   final router = ref.watch(routerProvider);
  //   final locale = ref.watch(localePreferencesProvider);
  //   final themeMode = ref.watch(themePreferencesProvider);
  //   final theme = AppTheme(themeMode, locale.preferredFontFamily);
  //   final upgrader = ref.watch(upgraderProvider);

  //   ref.listen(foregroundProfilesUpdateNotifierProvider, (_, __) {});

  //   return WindowWrapper(
  //     TrayWrapper(
  //       ShortcutWrapper(
  //         ConnectionWrapper(
  //           PlatformProvider(
  //               settings: PlatformSettingsData(
  //                 iosUsesMaterialWidgets: true,
  //               ),
  //               builder: (context) => DynamicColorBuilder(
  //                     builder: (ColorScheme? lightColorScheme, ColorScheme? darkColorScheme) {
  //                       return PlatformApp.router(
  //                         routerConfig: router,
  //                         locale: locale.flutterLocale,
  //                         supportedLocales: AppLocaleUtils.supportedLocales,
  //                         localizationsDelegates: appLocalizationsDelegates,
  //                         debugShowCheckedModeBanner: false,
  //                         material: (context, platform) => MaterialAppRouterData(
  //                           theme: theme.lightTheme(lightColorScheme),
  //                           darkTheme: theme.darkTheme(darkColorScheme),
  //                           themeMode: effectiveThemeMode,
  //                         ),
  //                         cupertino: (context, platform) {
  //                           final sysDark = MediaQuery.of(context).platformBrightness == Brightness.dark;

  //                           return CupertinoAppRouterData(theme: theme.cupertinoThemeData(sysDark, lightColorScheme, darkColorScheme));
  //                         },
  //                         title: Constants.appName,
  //                         builder: (context, child) {
  //                           child = UpgradeAlert(
  //                             upgrader: upgrader,
  //                             navigatorKey: router.routerDelegate.navigatorKey,
  //                             child: child ?? const SizedBox(),
  //                           );
  //                           if (kDebugMode && _debugAccessibility) {
  //                             return AccessibilityTools(
  //                               checkFontOverflows: true,
  //                               child: child,
  //                             );
  //                           }
  //                           return child;
  //                         },
  //                       );
  //                     },
  //                   )),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  void setupStateListener(WidgetRef ref) {
    useEffect(() {
      // The engine calls the listener directly, so a pause is seen even when no frame is drawn in the
      // background. Inactive (a dialog, the notification shade) is not a pause and closes nothing.
      // On desktop a window losing focus is inactive too, so coming back from inactive alone sets
      // nothing up again: doing it on every focus change reconnected to the core, reloaded what
      // watches it, and made the home page blink.
      var away = true;
      void handle(AppLifecycleState state) {
        loggy.info("app state: $state");
        if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) away = true;
        if (state == AppLifecycleState.paused) onPause(ref);
        if (state == AppLifecycleState.resumed && away) {
          away = false;
          onResume(ref);
        }
      }

      final initial = WidgetsBinding.instance.lifecycleState;
      if (initial != null) handle(initial);
      final listener = AppLifecycleListener(onStateChange: handle);
      return listener.dispose;
    }, const []);
  }
}
