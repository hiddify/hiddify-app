import 'dart:convert';
import 'dart:io';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/app_based_routing/overview/app_based_routing_notifier.dart';
import 'package:hiddify/features/chain/notifier/chain_hop_filters.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_switch.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/utils.dart';

final _log = appLogger('HomeWidgetActions');

/// A setting a home screen widget button (android widget/WidgetConfig.kt) or a quick settings row
/// turns on or off. The key is the one the widget sends in `hiddify://widget/toggle/<key>/<on|off>` and
/// the one stored in [Preferences.quickSettingsItems].
enum QuickToggle {
  extraSecurity('extra'),
  unblocker('unblocker'),
  ipv6('ipv6'),
  bypassApps('apps'),
  lanSharing('lan'),
  killSwitch('killswitch'),
  mode('mode');

  const QuickToggle(this.key);

  final String key;

  static QuickToggle? fromKey(String key) => values.where((e) => e.key == key).firstOrNull;

  /// App-based routing is Android's own (VpnService allowed and disallowed apps).
  bool get available => this != bypassApps || PlatformUtils.isAndroid;
}

/// Whether [toggle] is on now. Proxy and system proxy count as on for [QuickToggle.mode]: the
/// button says "proxy mode".
bool quickToggleOn(ProviderReader read, QuickToggle toggle) => switch (toggle) {
  QuickToggle.extraSecurity => read(activeChainProvider).status.isExtraSecurity(),
  QuickToggle.unblocker => read(activeChainProvider).status.isUnblocker(),
  QuickToggle.ipv6 => read(ConfigOptions.ipv6Mode) != IPv6Mode.ipv4Only,
  QuickToggle.bypassApps => read(Preferences.perAppProxyEnabled),
  QuickToggle.lanSharing => read(ConfigOptions.allowConnectionFromLan),
  QuickToggle.killSwitch => read(ConfigOptions.killSwitch),
  QuickToggle.mode => !{ServiceMode.tun, ServiceMode.router}.contains(read(ConfigOptions.serviceMode)),
};

/// The widget's buttons that open the app instead of acting without it (home_widget_background):
/// what the app shows the user as it turns on (terms not agreed to yet, the kill switch's warning,
/// how apps are pointed at proxy mode: ConnectionWrapper, and that the kill switch keeps VPN mode).
/// Turning them off needs no app. Nor does App-based routing: its list is made in the background
/// too, and a running core restarts for it. Nor does a mode change while connected: the VPN service
/// moves the connection itself (android BoxService.move).
Set<QuickToggle> widgetTogglesNeedingApp(ProviderReader read) {
  bool termsMissing(ChainMode mode) => switch (Preferences.chainConsent(mode)) {
    final consent? => !read(consent),
    null => false,
  };
  final chain = read(activeChainProvider);
  return {
    if (termsMissing(chain.extraSecurityMode)) QuickToggle.extraSecurity,
    if (termsMissing(chain.unblockerMode)) QuickToggle.unblocker,
    if (!read(ConfigOptions.killSwitch)) QuickToggle.killSwitch,
    if (!quickToggleOn(read, QuickToggle.mode) &&
        (read(ConfigOptions.killSwitch) || !read(ConfigOptions.hideLocalProxyOnPick)))
      QuickToggle.mode,
  };
}

/// The provider (WARP, Psiphon) whose terms [uri], a widget's `toggle/<key>/on` link, still needs
/// agreed to before it turns extra security or the unblocker on; null when it needs none. The
/// widget opens the app for such a tap (widgetTogglesNeedingApp), and the app asks for them first.
ChainMode? chainTermsNeededFor(ProviderReader read, Uri uri) {
  final toggle = QuickToggle.fromKey(uri.pathSegments.elementAtOrNull(1) ?? '');
  final ChainMode mode;
  switch (toggle) {
    case QuickToggle.extraSecurity:
      mode = read(activeChainProvider).extraSecurityMode;
    case QuickToggle.unblocker:
      mode = read(activeChainProvider).unblockerMode;
    default:
      return null;
  }
  if (uri.pathSegments.elementAtOrNull(2) != 'on' || quickToggleOn(read, toggle!)) return null;
  final consent = Preferences.chainConsent(mode);
  return consent != null && !read(consent) ? mode : null;
}

/// Turns [toggle] the other way, through the same steps as its row in the app: the chain has
/// one status, so extra security and the unblocker turn each other off; the kill switch asks its
/// warning first and keeps VPN mode; App-based routing brings back its list. A connected core
/// follows through the settings notifier (hot reload, or a restart for the mode).
Future<void> flipQuickToggle(ProviderReader read, QuickToggle toggle) async {
  final on = quickToggleOn(read, toggle);
  switch (toggle) {
    case QuickToggle.extraSecurity:
      await read(chainSwitchProvider).set(on ? ChainStatus.off : ChainStatus.extraSecurity);
    case QuickToggle.unblocker:
      await read(chainSwitchProvider).set(on ? ChainStatus.off : ChainStatus.unblocker);
    case QuickToggle.ipv6:
      // on is the default preference that still carries IPv6, IPv4 first
      await read(ConfigOptions.ipv6Mode.notifier).update(on ? IPv6Mode.ipv4Only : IPv6Mode.preferIPv4);
    case QuickToggle.bypassApps:
      if (!toggle.available) return;
      await read(appBasedRoutingProvider.notifier).setEnabled(!on);
    case QuickToggle.lanSharing:
      await read(ConfigOptions.allowConnectionFromLan.notifier).update(!on);
    case QuickToggle.killSwitch:
      await setKillSwitchWith(read, !on);
    case QuickToggle.mode:
      // the kill switch keeps VPN mode
      if (!on && read(ConfigOptions.killSwitch)) {
        final t = read(translationsProvider).requireValue;
        read(inAppNotificationControllerProvider).showInfoToast(t.pages.killSwitch.modeLocked);
        return;
      }
      final proxy = ServiceMode.choices.contains(ServiceMode.proxy) ? ServiceMode.proxy : ServiceMode.systemProxy;
      await read(ConfigOptions.serviceMode.notifier).update(on ? ServiceMode.tun : proxy);
  }
}

/// A widget's `toggle/<key>/<on|off>` link: the setting turned to the state the tap asks for. One
/// that is there already is left alone, so a tap the app gets twice does not turn it back, and a
/// link without the state is not followed: it can not be told from one that is out of date.
Future<void> applyToggleLink(ProviderReader read, Uri uri) async {
  final toggle = QuickToggle.fromKey(uri.pathSegments.elementAtOrNull(1) ?? '');
  if (toggle == null) return;
  final asked = switch (uri.pathSegments.elementAtOrNull(2)) {
    'on' => true,
    'off' => false,
    _ => null,
  };
  if (asked == null || asked == quickToggleOn(read, toggle)) return;
  await flipQuickToggle(read, toggle);
}

/// What a widget tap asks for without the app's UI: a setting (`toggle/<key>/<on|off>`, see
/// [applyToggleLink]), the subscription's update (`update`), or the active profile
/// (`profile/<id>`). The app runs it for a tap handed to it (home_widget_sync), and for a tap
/// that opened it (home_widget_links).
Future<void> runWidgetAction(ProviderReader read, Uri uri) async {
  switch (uri.pathSegments.firstOrNull) {
    case 'toggle':
      await applyToggleLink(read, uri);
    case 'update':
      await updateActiveSubscription(read);
    case 'profile':
      final id = uri.pathSegments.elementAtOrNull(1);
      if (id != null && id.isNotEmpty) await selectProfile(read, id);
  }
}

/// Updates the active profile's subscription, as its update button in the app: a success in a
/// toast, a failure in a dialog. A local profile has nothing to download.
Future<void> updateActiveSubscription(ProviderReader read) async {
  final profile = await read(activeProfileProvider.future);
  if (profile is! RemoteProfileEntity) return;
  await read(updateProfileNotifierProvider(profile.id).notifier).updateProfile(profile);
}

/// Makes profile [id] the active one; a running connection follows it (ConnectionNotifier).
Future<void> selectProfile(ProviderReader read, String id) async {
  final repo = await read(profileRepositoryProvider.future);
  final result = await repo.setAsActive(id).run();
  result.match((err) => _log.warning('failed to set [$id] as active profile', err), (_) {});
}

/// The file in the base folder where the app keeps its options as they are now. The service sends
/// them to the core before it starts the active profile without the app (BoxService
/// START_OPTIONS_FILE: the widget's connect): the core otherwise starts with the options it was
/// last sent, from before a setting changed while it was stopped.
/// TODO(core): once the core keeps the app's settings itself, this file goes.
const coreStartOptionsFile = 'core_start_options.json';

/// The options the app connects [profile] with (ConnectionRepository), as the core takes them.
Future<String> coreOptionsJson(ProviderReader read, ProfileEntity profile) async =>
    jsonEncode((await coreOptions(read, profile)).toJson());

/// The options a connection to [profile] runs with.
Future<SingboxConfigOption> coreOptions(ProviderReader read, ProfileEntity profile) => withChainProfileContentFrom(
  read(
    configOptionRepositoryProvider,
  ).fullOptionsOverrided(profile.profileOverride()).getOrElse((l) => throw StateError('options: $l')),
  read(profilePathResolverProvider),
  read(chainHopFiltersProvider).of,
);

/// Keeps [json] as the [coreStartOptionsFile], whole: the service never reads half of it.
Future<void> writeCoreStartOptions(Directory baseDir, String json) async {
  final file = File('${baseDir.path}/$coreStartOptionsFile');
  final next = File('${file.path}.new');
  await next.writeAsString(json, flush: true);
  await next.rename(file.path);
}
