import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/utils/ip_utils.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/widget/insecure_proxy.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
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
  // the update button beside the profile turns while the subscription updates, as in the app
  final updating = profile != null && profile.remote
      ? ref.watch(updateProfileNotifierProvider(profile.id).select((u) => u.isLoading))
      : false;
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
  final hop = running && !chain.isOff()
      ? ref.watch(
          activeProxyCardProvider.select(
            (card) => (
              status: card?.hopStatus,
              ip: card?.hop?.ipinfo.ip ?? '',
              country: card?.hop?.ipinfo.countryCode ?? '',
            ),
          ),
        )
      : null;
  final hopStatus = hop?.status;
  final delay = running ? ref.watch(activeProxyNotifierProvider.select((p) => p.value?.urlTestDelay ?? 0)) : 0;
  // the settings the widget's buttons turn on or off, lit while on
  final toggles = {
    for (final toggle in QuickToggle.values)
      if (toggle.available) toggle.key: quickToggleOn(ref.watch, toggle),
  };
  // the widget turns extra security on without the app only once its mode's terms are agreed to;
  // before, its button opens the app, which asks for them
  final extraNeedsApp = switch (ref.watch(ConfigOptions.extraSecurityMode)) {
    ChainMode.warp => !ref.watch(Preferences.warpConsentGiven),
    ChainMode.psiphon => !ref.watch(Preferences.psiphonConsentGiven),
    ChainMode.profile => false,
  };
  // the widget's profile picker: the list as the app sorts it
  final profiles = ref.watch(
    profilesNotifierProvider.select(
      (p) => [for (final e in (p.value ?? const <ProfileEntity>[]).take(_maxProfiles)) (id: e.id, name: e.name)],
    ),
  );

  final code = switch (status) {
    Disconnected() => 'off',
    Connecting() || HotReloading() => 'connecting',
    Disconnecting() => 'disconnecting',
    Waiting() => 'waiting',
    NoAvailableProxies() => 'error',
    Connected() => 'on',
  };
  final sub = profile?.sub;
  final languageCode = t.$meta.locale.flutterLocale.languageCode;

  return jsonEncode({
    'status': code,
    'statusText': status.present(t),
    if (running) 'ping': delay,
    if (profile != null) 'profile': profile.name,
    if (profile != null) 'profileId': profile.id,
    if (profile != null && profile.remote) 'remote': true,
    if (updating) 'updating': true,
    'profiles': [
      for (final p in profiles) {'id': p.id, 'name': p.name},
    ],
    'toggles': toggles,
    'extraNeedsApp': extraNeedsApp,
    if (proxy != null) ...{
      'proxy': proxy.name,
      if (proxy.group != null) 'group': groupName(proxy.group!),
      if (proxy.type.isNotEmpty) 'type': proxy.type,
      if (_flagOf(proxy.country, proxy.name) case final flag?) 'flag': flag,
      if (proxy.insecure) 'insecure': true,
    },
    if (sub != null) ...{
      if (!sub.total.isInfinitSize() && sub.total > 0) 'usage': double.parse(sub.ratio.toStringAsFixed(3)),
      'usageText': sub.total.isInfinitSize() ? '∞' : sub.consumption.sizeOf(sub.total),
      'remainText': _remainingText(sub, t),
      if (sub.isExpired || sub.ratio >= 1) 'subWarn': true,
    },
    if (hopMode != null) ...{
      'chain': chain.isUnblocker() ? 'unblocker' : 'extra',
      // as the hop's row on the app's proxy card: its flag, its IP half hidden, and its name
      'chainName': (chain.isUnblocker() ? ChainType.unblocker : ChainType.extraSecurity).present(t),
      'chainText': '${(chain.isUnblocker() ? ChainType.unblocker : ChainType.extraSecurity).present(t)} · ${hopMode.present(t)}',
      if (hop != null && hop.ip.isNotEmpty) 'chainIp': obscureIp(hop.ip),
      if (_flagOf(hop?.country ?? '', '') case final flag?) 'chainFlag': flag,
      'chainState': switch (hopStatus) {
        StepStatus.connected => 'on',
        StepStatus.failed => 'failed',
        StepStatus.connecting || StepStatus.slow => 'connecting',
        StepStatus.waiting || null => running ? 'waiting' : 'off',
      },
    },
    if (Bidi.isRtlLanguage(languageCode)) 'rtl': true,
    // the app's Persian font (Shabnam), as AppLocaleX.preferredFontFamily
    if (languageCode == 'fa') 'fa': true,
    'l': {
      'profile': t.common.profile,
      'proxy': t.pages.proxies.activeProxy,
      'connect': t.connection.connect,
      'disconnect': t.connection.disconnect,
      'off': t.connection.tapToConnect,
      'connecting': t.connection.connecting,
      'disconnecting': t.connection.disconnecting,
      'on': t.connection.connected,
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
      'a_connect': t.pages.homeWidget.actions.connect,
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
      'c_size': t.pages.homeWidget.config.size,
      'c_sizeHint': t.pages.homeWidget.config.sizeHint,
      'c_auto': t.pages.homeWidget.config.auto,
      'c_tiny': t.pages.homeWidget.config.tiny,
      'c_small': t.pages.homeWidget.config.small,
      'c_medium': t.pages.homeWidget.config.medium,
      'c_large': t.pages.homeWidget.config.large,
      'c_largeTall': t.pages.homeWidget.config.largeTall,
      'c_buttons': t.pages.homeWidget.config.buttons,
      'c_buttonsHint': t.pages.homeWidget.config.buttonsHint,
      'c_save': t.pages.homeWidget.config.save,
      'c_noProfiles': t.pages.homeWidget.config.noProfiles,
    },
  });
});

/// The most profiles the widget's picker lists.
const _maxProfiles = 30;

/// The proxy's type as the proxies page shows it, without the endpoint the WARP scanner chose.
String _typeOf(String type) => splitScannerEndpoint(type)?.before ?? type;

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

  // while the app runs, a widget button that runs without it (home_widget_background) hands its
  // tap here, so the app's own settings, screen and connection follow it
  if (PlatformUtils.isAndroid) {
    final taps = ReceivePort();
    IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    IsolateNameServer.registerPortWithName(taps.sendPort, homeWidgetAppPortName);
    taps.listen((message) {
      if (message case [final String link, final SendPort reply]) {
        reply.send(true);
        unawaited(applyToggleLink(ref.read, Uri.parse(link)).catchError((Object e) => debugPrint('widget tap: $e')));
      }
    });
    ref.onDispose(() {
      IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
      taps.close();
    });
  }

  // what is waiting goes out before the app is hidden, where iOS suspends it
  final lifecycle = AppLifecycleListener(onHide: flush);
  ref.onDispose(() {
    timer?.cancel();
    lifecycle.dispose();
  });
});
