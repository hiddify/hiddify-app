import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/home_widget/home_widget_links.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/widget/insecure_proxy.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderListenable;
import 'package:intl/intl.dart' show Bidi;

/// What the home screen widgets show, as the JSON the native side stores (Android
/// HomeWidgetStore, iOS WidgetShared). It carries its own texts in the app's language, so the
/// widgets speak the language picked in the app, not the system's. It holds no time: the native
/// side stamps it when it arrives, so the same state is the same string and is never sent twice.
final homeWidgetSnapshotProvider = Provider<String?>((ref) {
  final t = ref.watch(translationsProvider).value;
  if (t == null) return null;
  final status = ref.watch(connectionNotifierProvider).value ?? const ConnectionStatus.disconnected();
  final running = status.isRunning;

  // Each watch picks only what the widgets show: the core sends its proxy list many times a
  // minute, and the snapshot is built again only when one of these values changes.
  final profile = ref.watch(
    activeProfileProvider.select((p) {
      final profile = p.value;
      return profile == null
          ? null
          : (
              id: profile.id,
              name: profile.name,
              remote: profile is RemoteProfileEntity,
              sub: profile is RemoteProfileEntity ? profile.subInfo : null,
            );
    }),
  );
  // the update button beside the profile turns while the subscription updates, then shows how it
  // went for as long as the app's profile tile does (UpdateProfileNotifier keeps the outcome)
  final update = profile != null && profile.remote
      ? ref.watch(
          updateProfileNotifierProvider(
            profile.id,
          ).select((u) => u.isLoading ? 'updating' : (u.hasError ? 'failed' : (u.value != null ? 'ok' : null))),
        )
      : null;
  final proxy = running
      ? ref.watch(
          activeProxyCardProvider.select((card) {
            if (card == null) return null;
            final server = card.server;
            return (
              name: server.tagDisplay,
              type: _typeOf(server.typeWithoutStatus),
              group: card.group,
              country: server.ipinfo.countryCode,
              insecure: server.isNotSecure,
            );
          }),
        )
      : null;
  // The core's balance group runs every auto select goal but fastest (hiddify-core auto_mode.go);
  // the widget and the notification name it by that goal: Gaming, Streaming, Most stable, ...
  final balanceName = ref.watch(ConfigOptions.defaultProxy).balanceGroupMode.present(t);
  String groupName(String group) => group == balanceGroupTag ? balanceName : groupDisplayName(group, t);
  // the chain hop, as the badge on the app's button: its kind and mode from the settings, its state
  // from the core while it runs
  final chain = ref.watch(ConfigOptions.chainStatus);
  final hopMode = chain.isOff()
      ? null
      : ref.watch(chain.isUnblocker() ? ConfigOptions.unblockerMode : ConfigOptions.extraSecurityMode);
  final hopStatus = running && !chain.isOff()
      ? ref.watch(activeProxyCardProvider.select((card) => card?.hopStatus))
      : null;
  final delay = running ? ref.watch(activeProxyNotifierProvider.select((p) => p.value?.urlTestDelay ?? 0)) : 0;
  // the settings the widget's buttons turn on or off, lit while on
  final toggles = widgetToggleKeys(ref.watch);
  // the widget's profile picker: the list as the app sorts it
  final profiles = widgetProfileList(t, ref.watch(profilesNotifierProvider).value ?? const []);

  final code = switch (status) {
    Disconnected() => 'off',
    Connecting() || HotReloading() => 'connecting',
    Disconnecting() => 'disconnecting',
    Waiting() => 'waiting',
    NoAvailableProxies() => 'error',
    Connected() => 'on',
  };
  final languageCode = t.$meta.locale.flutterLocale.languageCode;

  return jsonEncode(
    <String, Object?>{
      'status': code,
      'statusText': status.present(t),
      if (running) 'ping': delay,
      ...widgetProfileKeys(t, profile),
      if (update == 'updating') 'updating': true,
      if (update == 'ok' || update == 'failed') 'updateResult': update,
      'profiles': profiles,
      ...toggles,
      if (proxy != null) ...{
        'proxy': proxy.name,
        if (proxy.group != null) 'group': groupName(proxy.group!),
        if (proxy.type.isNotEmpty) 'type': proxy.type,
        if (_flagOf(proxy.country, proxy.name) case final flag?) 'flag': flag,
        if (proxy.insecure) 'insecure': true,
      },
      ...widgetChainKeys(t, chain, hopMode, hopStatus: hopStatus, running: running),
      if (Bidi.isRtlLanguage(languageCode)) 'rtl': true,
      // the app's Persian font (Shabnam), as AppLocaleX.preferredFontFamily
      if (languageCode == 'fa') 'fa': true,
      'l': {
        'profile': t.common.profile,
        'close': t.common.close,
        'proxy': t.pages.proxies.activeProxy,
        'connect': t.connection.connect,
        'disconnect': t.connection.disconnect,
        'off': t.connection.tapToConnect,
        'connecting': t.connection.connecting,
        'disconnecting': t.connection.disconnecting,
        'on': t.connection.connected,
        // iOS: the tunnel tells these while the app is suspended (WidgetConnection)
        'waiting': t.connection.waiting,
        'error': t.connection.noAvailableProxies,
        'timeout': t.common.timeout,
        'insecure': t.pages.proxies.insecure.badge,
        'addProfile': t.pages.profiles.add,
        'ping': t.dialogs.proxyInfo.ping,
        // the core's own groups, by the names the widget gives them (android ServiceNotification)
        'g_$lowestGroupTag': groupName(lowestGroupTag),
        'g_$balanceGroupTag': groupName(balanceGroupTag),
        'openApp': t.pages.homeWidget.openApp,
        'tapAgain': t.pages.homeWidget.tapAgainToStop,
        // the widget's buttons and its settings screen (android WidgetConfigActivity)
        'a_update': t.pages.homeWidget.actions.update,
        'a_profile': t.pages.homeWidget.actions.profile,
        'a_extra': t.pages.homeWidget.actions.extra,
        'a_unblocker': t.pages.homeWidget.actions.unblocker,
        'a_ipv6': t.pages.homeWidget.actions.ipv6,
        'a_apps': t.pages.homeWidget.actions.apps,
        'a_lan': t.pages.homeWidget.actions.lan,
        'a_killswitch': t.pages.homeWidget.actions.killswitch,
        'a_mode': t.pages.homeWidget.actions.mode,
        'c_title': t.pages.homeWidget.config.title,
        'c_buttons': t.pages.homeWidget.config.buttons,
        'c_buttonsHint': t.pages.homeWidget.config.buttonsHint,
        'c_save': t.pages.homeWidget.config.save,
        'c_noProfiles': t.pages.homeWidget.config.noProfiles,
      },
    }..removeWhere((_, v) => v == null),
  );
});

/// The most profiles the widget's picker lists.
const _maxProfiles = 30;

/// The proxy's type as the proxies page shows it, without the endpoint the WARP scanner chose.
String _typeOf(String type) => splitScannerEndpoint(type)?.before ?? type;

/// The settings the widget's buttons turn on or off, lit while on, and the buttons that open the
/// app instead ([widgetTogglesNeedingApp]).
Map<String, Object?> widgetToggleKeys(T Function<T>(ProviderListenable<T>) read) => {
  'toggles': {
    for (final toggle in QuickToggle.values)
      if (toggle.available) toggle.key: quickToggleOn(read, toggle),
  },
  'needsApp': [for (final toggle in widgetTogglesNeedingApp(read)) toggle.key],
  // the iOS widget's Hi button stops only at a second tap then (ToggleVPNIntent); Android's reads
  // the setting itself (KillSwitch.holdToStop)
  'holdToStop': read(ConfigOptions.killSwitchHoldToStop),
};

/// The active [profile]'s keys, null where it has none: the widget's snapshot leaves those out, and
/// the background tap's patch (home_widget_background) removes them.
Map<String, Object?> widgetProfileKeys(
  TranslationsEn t,
  ({String id, String name, bool remote, SubscriptionInfo? sub})? profile,
) {
  final sub = profile?.sub;
  return {
    'profile': profile?.name,
    'profileId': profile?.id,
    'remote': profile?.remote == true ? true : null,
    'usage': sub != null && !sub.total.isInfinitSize() && sub.total > 0
        ? double.parse(sub.ratio.toStringAsFixed(3))
        : null,
    'usageText': sub == null ? null : (sub.total.isInfinitSize() ? '∞' : sub.consumption.sizeOf(sub.total)),
    'remainText': sub == null ? null : _remainingText(sub, t),
    'subWarn': sub != null && (sub.isExpired || sub.ratio >= 1) ? true : null,
  };
}

/// The widget's profile list (its picker, and the list in its tallest form), as the app sorts it:
/// each profile as the app's profile card shows it, its name and its subscription's use.
List<Map<String, Object?>> widgetProfileList(TranslationsEn t, List<ProfileEntity> profiles) => [
  for (final p in profiles.take(_maxProfiles))
    {
      'id': p.id,
      'name': p.name,
      for (final MapEntry(:key, :value) in widgetProfileKeys(t, (
        id: p.id,
        name: p.name,
        remote: p is RemoteProfileEntity,
        sub: p is RemoteProfileEntity ? p.subInfo : null,
      )).entries)
        if (value != null && !const {'profile', 'profileId'}.contains(key)) key: value,
    },
];

/// The chain hop's keys, as the badge on the app's button: its kind and [hopMode] from the settings,
/// its state from the core's [hopStatus] while it runs; all null while the chain is off.
Map<String, Object?> widgetChainKeys(
  TranslationsEn t,
  ChainStatus chain,
  ChainMode? hopMode, {
  StepStatus? hopStatus,
  required bool running,
}) {
  final on = hopMode != null;
  final type = chain.isUnblocker() ? ChainType.unblocker : ChainType.extraSecurity;
  return {
    'chain': on ? (chain.isUnblocker() ? 'unblocker' : 'extra') : null,
    'chainName': on ? type.present(t) : null,
    'chainText': on ? '${type.present(t)} · ${hopMode.present(t)}' : null,
    'chainState': on
        ? switch (hopStatus) {
            StepStatus.connected => 'on',
            StepStatus.failed => 'failed',
            StepStatus.connecting || StepStatus.slow => 'connecting',
            StepStatus.waiting || null => running ? 'waiting' : 'off',
          }
        : null,
  };
}

/// The flag of [countryCode], unless [name] starts with a flag already.
String? _flagOf(String countryCode, String name) {
  if (countryCode.length != 2) return null;
  final first = name.runes.firstOrNull;
  if (first != null && first >= 0x1F1E6 && first <= 0x1F1FF) return null;
  final upper = countryCode.toUpperCase();
  final a = upper.codeUnitAt(0);
  final b = upper.codeUnitAt(1);
  if (a < 0x41 || a > 0x5A || b < 0x41 || b > 0x5A) return null;
  return String.fromCharCodes([0x1F1E6 + a - 0x41, 0x1F1E6 + b - 0x41]);
}

String _remainingText(SubscriptionInfo sub, TranslationsEn t) {
  final s = t.components.subscriptionInfo;
  if (sub.isExpired) return s.expired;
  if (sub.ratio >= 1) return s.noTraffic;
  if (sub.remaining.inDays > 365) return s.remainingUnlimited;
  return s.remainingDuration(days: sub.remaining.inDays);
}

/// The name the app's isolate takes in [IsolateNameServer] while it runs, for the widget's taps.
const homeWidgetAppPortName = 'hiddify.widget.app';

/// home_widget's preference that is true while the app's Flutter engine is attached (android
/// HomeWidgetHandler, ios WidgetAppEngineMark): a name in [IsolateNameServer] outlives an engine that
/// went with its activity or scene, so the widget's background tap asks this before it hands a tap
/// to the app.
const homeWidgetAppEngineKey = 'appEngineRunning';

/// iOS: the widget's Hi button or the Control Center toggle turned the VPN on or off (ios
/// WidgetVPN.tellApp). The app has nothing to do but follow it: it stays awake until it knows the
/// server and its ping, which its snapshot then brings to the widget, and closes its own core.
const homeWidgetSwitched = 'switched';

/// Whether a widget's tap waits before it does anything. An app that iOS just started for the tap
/// first hears whether it is connected: a change made before that is not followed by the connection.
/// Nor is one made while it connects, so iOS waits for that too: it redraws the widget only when the
/// tap ends. Android redraws it as soon as the setting changes: there the wait would show nothing for
/// seconds, as if the button were stuck, so the change is made at once, as in the app.
@visibleForTesting
bool widgetTapWaits(ConnectionStatus? status, {required bool iOS}) => status == null || (iOS && status is Connecting);

final _log = appLogger('HomeWidgetSync');

/// Hands each new [homeWidgetSnapshotProvider] to the home screen widgets. The first change
/// after a quiet moment goes at once, so a connect shows on the widget without delay; changes
/// that follow within [_gap] are folded into one, and a snapshot equal to the last one sent is
/// never sent. Android and iOS only.
final homeWidgetSyncProvider = Provider<void>((ref) {
  if (!PlatformUtils.isAndroid && !PlatformUtils.isIOS) return;
  const channel = MethodChannel('com.hiddify.app/widget');
  const gap = Duration(milliseconds: 700);
  String? sent;
  String? pending;
  Timer? timer;
  var lastSentAt = DateTime.fromMillisecondsSinceEpoch(0);

  void flush() {
    timer?.cancel();
    timer = null;
    final next = pending;
    if (next == null || next == sent) return;
    sent = next;
    lastSentAt = DateTime.now();
    channel.invokeMethod<void>('update', next).catchError((Object e) {
      // a failed write is tried again with the next change
      sent = null;
    });
  }

  ref.listen<String?>(homeWidgetSnapshotProvider, (_, next) {
    if (next == null) return;
    pending = next;
    if (timer != null) return;
    final wait = gap - DateTime.now().difference(lastSentAt);
    if (wait <= Duration.zero) {
      flush();
    } else {
      timer = Timer(wait, flush);
    }
  }, fireImmediately: true);

  // whether the app is on the screen. iOS also starts it in the background, for a widget's tap, and
  // calls it inactive there: only resumed tells the two apart
  var shown = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  ConnectionStatus? status() => ref.read(connectionNotifierProvider).value;

  // whether the connection is on its way, or up with its server not told yet
  bool settling() => switch (status()) {
    Connecting() || HotReloading() || Waiting() || Disconnecting() => true,
    Connected() => ref.read(activeProxyCardProvider) == null,
    _ => false,
  };

  // at most 5 s: the widget shows nothing new until the tap ends
  Future<void> whileIt(bool Function() goesOn, {int seconds = 5}) async {
    for (var i = 0; i < seconds * 10 && goesOn(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  // does what a widget's tap asks, and ends once the connection has followed it
  Future<void> tapped(Uri tap) async {
    await whileIt(() => widgetTapWaits(status(), iOS: PlatformUtils.isIOS));
    try {
      await runWidgetAction(ref.read, tap);
    } catch (e) {
      _log.warning('widget tap', e);
    }
    // the settings' providers follow on the next frames
    await Future<void>.delayed(const Duration(milliseconds: 300));
    flush();
    // and the connection after them. Then how it went: iOS suspends the app when the tap ends, so
    // the widget would stay at "connecting" until the app is opened
    await ref.read(connectionNotifierProvider.notifier).followed();
    await whileIt(settling);
    // this tap has ended for the widget: it shows each snapshot sent until the app sleeps
    if (tap.pathSegments.firstOrNull == homeWidgetSwitched) {
      await whileIt(
        () => status()?.isRunning == true && (ref.read(activeProxyNotifierProvider).value?.urlTestDelay ?? 0) <= 0,
        seconds: 10,
      );
    }
    flush();
  }

  // while the app runs, a widget button that runs without it (home_widget_background) hands its
  // tap here, so the app's own settings, screen and connection follow it. The tap brings a
  // port to answer on once it is done and the widget has the new state: the system keeps the app
  // awake for the tap until then
  {
    final taps = ReceivePort();
    var running = 0;
    IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    IsolateNameServer.registerPortWithName(taps.sendPort, homeWidgetAppPortName);
    taps.listen((message) async {
      if (message case [final String link, final SendPort done]) {
        running++;
        try {
          await tapped(Uri.parse(link));
        } catch (e) {
          _log.warning('widget tap', e);
        } finally {
          running--;
        }
        try {
          // in the background the app's own core is closed (App.onPause), and what the tap needed
          // set it up again. Left open, iOS takes its port away with the app suspended, and the app
          // then can not reach it until it is started anew. The last tap closes it: another may
          // still use it
          if (!shown && running == 0) await ref.read(hiddifyCoreServiceProvider).closeFront();
        } finally {
          done.send(null);
        }
      }
    });
    ref.onDispose(() {
      IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
      taps.close();
    });
  }

  // the widget's connect starts the core without the app: the service sends it these first. One
  // write at a time, so an older one never lands last
  if (PlatformUtils.isAndroid) {
    var writing = Future<void>.value();
    void keepStartOptions() {
      writing = writing
          .then((_) async {
            final profile = await ref.read(activeProfileProvider.future);
            if (profile == null) return;
            final dirs = await ref.read(appDirectoriesProvider.future);
            await writeCoreStartOptions(dirs.baseDir, await coreOptionsJson(ref.read, profile));
          })
          .catchError((Object e) => _log.warning('widget start options', e));
    }

    ref.listen(ConfigOptions.singboxConfigOptions, (_, _) => keepStartOptions(), fireImmediately: true);
    ref.listen(activeProfileProvider, (_, _) => keepStartOptions());
  }

  // iOS: a widget button that opened the app left its link for it (WidgetOpenIntent)
  Future<void> takeOpenLink() async {
    if (!PlatformUtils.isIOS) return;
    try {
      final link = await channel.invokeMethod<String>('takeOpenLink');
      if (link == null) return;
      // on a cold start the real routes come after a blank loading page, and replace it with any
      // dialog the link opens: wait for them
      for (var frame = 0; frame < 600 && identical(GoRouterNotifer.rConfig.value, loadingConfig); frame++) {
        await WidgetsBinding.instance.endOfFrame;
      }
      await WidgetsBinding.instance.endOfFrame;
      await runOpenedWidgetLink(ref, Uri.parse(link));
    } catch (e) {
      _log.warning('widget open link', e);
    }
  }

  if (PlatformUtils.isIOS) {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'openLink') await takeOpenLink();
    });
    ref.onDispose(() => channel.setMethodCallHandler(null));
    unawaited(takeOpenLink());
  }

  // what is waiting goes out before the app is hidden, where iOS suspends it
  final lifecycle = AppLifecycleListener(
    onHide: () {
      shown = false;
      flush();
    },
    onResume: () {
      shown = true;
      unawaited(takeOpenLink());
    },
  );
  ref.onDispose(() {
    timer?.cancel();
    lifecycle.dispose();
  });
});
