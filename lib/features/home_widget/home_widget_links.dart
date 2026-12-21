import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Whether [uri] is a tap on a home screen widget: `hiddify://widget/<action>`.
bool isHomeWidgetLink(Uri uri) => uri.scheme == 'hiddify' && uri.host == 'widget';

/// The page a widget tap opens, and what it asks for once that page shows:
/// - `profiles`: the profile list, to pick another profile
/// - `add`: the add profile sheet, when there is no profile yet
/// - `proxies`: the proxies page, to pick another proxy
/// - `connect` / `disconnect`: the connection, as the widget showed it; a tap on a widget that
///   was out of date does not turn it the other way; checked as [connectionLinkCheck] says
/// - `killswitch`: a stop from the quick settings tile, the notification or the widget while the
///   kill switch is on (android bg/KillSwitch.kt): says how to stop
/// - `toggle/<key>/<on|off>`: a setting the widget's button turns on or off ([QuickToggle]), with
///   the state the tap asks for; one that is there already is left alone
/// - `update`: the active profile's subscription is updated
/// - `profile/<id>`: that profile becomes the active one (the widget's profile picker)
/// - anything else: home
String homeWidgetLinkLocation(Ref ref, Uri uri) {
  final action = uri.pathSegments.firstOrNull ?? '';
  final connection = _connectionLinks.contains(action)
      ? connectionLinkCheck(android: PlatformUtils.isAndroid, ios: PlatformUtils.isIOS)
      : null;
  // no widget sends it here: a page or another app could drop the VPN with it
  if (connection == ConnectionLinkCheck.ignore) return '/home';
  // a link that acts without asking comes only from the Android widget, which vouches for its taps
  final acting = _actingLinks.contains(action) || connection == ConnectionLinkCheck.widgetToken;
  if (acting && !PlatformUtils.isAndroid) return '/home';
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    // any app, or a web page, can send a `hiddify://` link, also one inside another's `url`
    if (acting && !await _sentByWidget(uri)) return;
    await _act(ref, uri, connection);
  });
  return action == 'proxies' ? '/home/proxies' : '/home';
}

/// A button of the iOS widget that opened the app for [uri] (WidgetOpenIntent): the app asks or
/// warns first, then does it, as for an Android widget's link. Only the widget and the app write
/// the app group the link came through, so it needs no check, and nothing is confirmed twice.
Future<void> runOpenedWidgetLink(Ref ref, Uri uri) async {
  if (!isHomeWidgetLink(uri)) return;
  final action = uri.pathSegments.firstOrNull ?? '';
  await _act(ref, uri, _connectionLinks.contains(action) ? ConnectionLinkCheck.widgetToken : null);
}

Future<void> _act(Ref ref, Uri uri, ConnectionLinkCheck? connection) async {
  final action = uri.pathSegments.firstOrNull ?? '';
  switch (action) {
    case 'profiles':
      // the picker belongs to the home page: it opens there, whatever page the app was on
      ref.read(goRouterNotiferProvider).go('/home');
      await ref.read(bottomSheetsNotifierProvider.notifier).showProfilesOverview();
    case 'add':
      await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
    case 'killswitch':
      await _killSwitchHint(ref);
    case 'toggle' || 'update':
      // a chain turned on before its provider's terms were agreed to: their dialog first, and
      // the chain stays as it was on a decline
      final terms = chainTermsNeededFor(ref.read, uri);
      if (terms != null && !await ref.read(dialogNotifierProvider.notifier).askChainConsent(terms)) return;
      await runWidgetAction(ref.read, uri);
    case 'profile':
      final id = uri.pathSegments.elementAtOrNull(1);
      if (id == null || id.isEmpty) return;
      await runWidgetAction(ref.read, uri);
      // the pick needs no screen: the app goes back behind the home screen
      if (PlatformUtils.isAndroid) await _toBack();
    case 'connect' || 'disconnect':
      final status = await ref.read(connectionNotifierProvider.future);
      final wanted = action == 'connect' ? status is Disconnected : status.isRunning || status is Connecting;
      if (!wanted) return;
      // the kill switch stops only by holding the button
      if (action == 'disconnect' && ref.read(ConfigOptions.killSwitchHoldToStop)) return _killSwitchHint(ref);
      if (connection == ConnectionLinkCheck.askUser && !await _confirmConnectionLink(ref, action)) return;
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
  }
}

/// The widget links that act without asking: a setting, the subscription update, the profile.
const _actingLinks = {'toggle', 'update', 'profile'};

/// The links that connect or disconnect: see [connectionLinkCheck].
const _connectionLinks = {'connect', 'disconnect'};

/// How a `connect` or `disconnect` link is let through. Any web page or app can send a
/// `hiddify://` link, and one that turns the VPN off unasked lets the traffic out.
enum ConnectionLinkCheck {
  /// Android: the widget's taps carry its secret (android HomeWidget.guardLink); others do nothing.
  widgetToken,

  /// iOS: the widget before iOS 17 sends these links, and nothing tells its tap from another
  /// app's link (from 17 it toggles through ToggleVPNIntent, without a link). The user confirms.
  askUser,

  /// Desktop: no widget sends them, so a link only opens the app.
  ignore,
}

@visibleForTesting
ConnectionLinkCheck connectionLinkCheck({required bool android, required bool ios}) {
  if (android) return ConnectionLinkCheck.widgetToken;
  if (ios) return ConnectionLinkCheck.askUser;
  return ConnectionLinkCheck.ignore;
}

Future<bool> _confirmConnectionLink(Ref ref, String action) async {
  final t = await ref.read(translationsProvider.future);
  final connect = action == 'connect';
  return ref
      .read(dialogNotifierProvider.notifier)
      .showConfirmation(
        title: connect ? t.connection.connect : t.connection.disconnect,
        message: connect ? t.connection.linkConnectAsk : t.connection.linkDisconnectAsk,
        positiveBtnTxt: connect ? t.connection.connect : t.connection.disconnect,
      );
}

/// Whether the Android widget itself sent the acting link [uri]. Its native side keeps each tap
/// that carried the widget's secret (android HomeWidget.guardLink) and answers once for it, so a
/// link another app wrote, one Android and Dart read differently, or one the router sees twice
/// does nothing.
Future<bool> _sentByWidget(Uri uri) async {
  try {
    const channel = MethodChannel('com.hiddify.app/widget');
    return await channel.invokeMethod<bool>('takeLink', uri.pathSegments.join('/')) ?? false;
  } on Exception {
    return false;
  }
}

Future<void> _killSwitchHint(Ref ref) async {
  final t = await ref.read(translationsProvider.future);
  ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.killSwitch.stopHint);
}

/// Sends the app back behind the screen the widget tap came from (android HomeWidgetHandler).
Future<void> _toBack() async {
  try {
    await const MethodChannel('com.hiddify.app/widget').invokeMethod<void>('toBack');
  } catch (_) {}
}
