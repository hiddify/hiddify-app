import 'package:flutter/widgets.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Whether [uri] is a tap on a home screen widget: `hiddify://widget/<action>`.
bool isHomeWidgetLink(Uri uri) => uri.scheme == 'hiddify' && uri.host == 'widget';

/// The page a widget tap opens, and what it asks for once that page shows:
/// - `profiles`: the profile list, to pick another profile
/// - `add`: the add profile sheet, when there is no profile yet
/// - `proxies`: the proxies page, to pick another proxy
/// - `connect` / `disconnect`: the connection, as the widget showed it; a tap on a widget that
///   was out of date does not turn it the other way
/// - `killswitch`: a stop from the quick settings tile, the notification or the widget while the
///   kill switch is on (android bg/KillSwitch.kt): says how to stop
/// - anything else: home
String homeWidgetLinkLocation(Ref ref, Uri uri) {
  final action = uri.pathSegments.firstOrNull ?? '';
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    switch (action) {
      case 'profiles':
        await ref.read(bottomSheetsNotifierProvider.notifier).showProfilesOverview();
      case 'add':
        await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
      case 'killswitch':
        await _killSwitchHint(ref);
      case 'connect' || 'disconnect':
        final status = await ref.read(connectionNotifierProvider.future);
        final wanted = action == 'connect' ? status is Disconnected : status.isRunning || status is Connecting;
        if (!wanted) return;
        // the kill switch stops only by holding the button
        if (action == 'disconnect' && ref.read(ConfigOptions.killSwitch)) return _killSwitchHint(ref);
        await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  });
  return action == 'proxies' ? '/home/proxies' : '/home';
}

Future<void> _killSwitchHint(Ref ref) async {
  final t = await ref.read(translationsProvider.future);
  ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.settings.inbound.killSwitch.stopHint);
}
