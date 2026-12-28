import 'package:flutter/services.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/profile/protection/config_public_key_tile.dart';
import 'package:hiddify/features/profile/protection/device_key_tile.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the app tells a provider, and what a provider needs from it: the user agent and device id
/// of subscription requests, this device's own key, and the public key configs are encrypted for.
class SubscriptionPage extends ConsumerWidget {
  const SubscriptionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return Scaffold(
      appBar: AppBar(title: Text(t.pages.settings.subscription.title)),
      body: ListView(
        children: [
          // what subscription requests tell the provider: the user agent a panel picks the format
          // by, and the device id a panel limits the devices of a subscription by
          ValuePreferenceWidget(
            value: ref.watch(SubscriptionPreferences.userAgent),
            preferences: ref.watch(SubscriptionPreferences.userAgent.notifier),
            title: t.pages.settings.general.subscriptionUserAgent,
            icon: Icons.badge_rounded,
            presentValue: (value) => value.trim().isNotEmpty
                ? value
                : t.pages.settings.general.subscriptionUserAgentDefault(
                    userAgent: ref.watch(appInfoProvider).requireValue.userAgent,
                  ),
            validateInput: isValidUserAgent,
          ),
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.general.sendHwid),
            subtitle: Text(t.pages.settings.general.sendHwidMsg),
            secondary: const Icon(Icons.devices_rounded),
            value: ref.watch(SubscriptionPreferences.sendHwid),
            onChanged: ref.read(SubscriptionPreferences.sendHwid.notifier).update,
          ),
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.general.uniqueHwid),
            subtitle: Text(t.pages.settings.general.uniqueHwidMsg),
            secondary: const Icon(Icons.shield_rounded),
            value: ref.watch(SubscriptionPreferences.uniqueHwid),
            onChanged: ref.watch(SubscriptionPreferences.sendHwid)
                ? ref.read(SubscriptionPreferences.uniqueHwid.notifier).update
                : null,
          ),
          ValuePreferenceWidget(
            value: ref.watch(SubscriptionPreferences.hwid),
            preferences: ref.watch(SubscriptionPreferences.hwid.notifier),
            enabled: ref.watch(SubscriptionPreferences.sendHwid),
            title: t.pages.settings.general.hwid,
            icon: Icons.fingerprint_rounded,
            presentValue: (value) => ref.watch(SubscriptionPreferences.uniqueHwid)
                ? '$value\n${t.pages.settings.general.hwidMsg}'
                : '$value\n${t.pages.settings.general.hwidAsIsMsg}',
            validateInput: (value) => isValidHwid(value.trim()),
            inputToValue: (input) => input.trim(),
            // whoever shares a config locked to this device needs the id: copying it works
            // whether or not subscription requests send it
            trailing: IconButton(
              icon: const Icon(Icons.copy_rounded, size: 18),
              tooltip: t.pages.profiles.share.copy,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: ref.read(SubscriptionPreferences.hwid)));
                ref.read(inAppNotificationControllerProvider).showSuccessToast(t.dialogs.qrCode.copied);
              },
            ),
          ),
          const DeviceKeyTile(),
          const ConfigPublicKeyTile(),
        ],
      ),
    );
  }
}
