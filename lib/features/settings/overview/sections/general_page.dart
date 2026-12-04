import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/auto_start/notifier/auto_start_notifier.dart';
import 'package:hiddify/features/common/general_pref_tiles.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_mobile.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:humanizer/humanizer.dart';
import 'package:material_ui/material_ui.dart';

class GeneralPage extends HookConsumerWidget {
  const GeneralPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    return Scaffold(
      appBar: AppBar(title: Text(t.pages.settings.general.title)),
      body: ListView(
        children: [
          const LocalePrefTile(),
          const ThemeModePrefTile(),
          const EnableAnalyticsPrefTile(),
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.general.reduceAnimations),
            subtitle: Text(t.pages.settings.general.reduceAnimationsMsg),
            secondary: const Icon(Icons.animation_rounded),
            value: ref.watch(Preferences.reduceAnimations),
            onChanged: ref.read(Preferences.reduceAnimations.notifier).update,
          ),
          SwitchListTile.adaptive(
            title: Text(t.pages.settings.general.autoIpCheck),
            value: ref.watch(Preferences.autoCheckIp),
            secondary: const Icon(Icons.flag_rounded),
            onChanged: ref.read(Preferences.autoCheckIp.notifier).update,
          ),
          if (PlatformUtils.isAndroid) ...[
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.dynamicNotification),
              secondary: const Icon(Icons.speed_rounded),
              value: ref.watch(Preferences.dynamicNotification),
              onChanged: ref.read(Preferences.dynamicNotification.notifier).update,
            ),
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.hapticFeedback),
              secondary: const Icon(Icons.vibration_rounded),
              value: ref.watch(hapticServiceProvider),
              onChanged: ref.read(hapticServiceProvider.notifier).updatePreference,
            ),
          ],
          if (PlatformUtils.isIOS)
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.alwaysOnVpn),
              secondary: const Icon(Icons.vpn_lock_rounded),
              value: ref.watch(Preferences.alwaysOnVpn),
              onChanged: (value) async {
                await ref.read(Preferences.alwaysOnVpn.notifier).update(value);
                await CoreInterfaceMobile.methodChannel.invokeMethod("set_always_on", value);
              },
            ),
          if (PlatformUtils.isDesktop) ...[
            const ClosingPrefTile(),
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.autoStart),
              secondary: const Icon(Icons.auto_mode_rounded),
              value: ref.watch(autoStartNotifierProvider).asData!.value,
              onChanged: (value) async => value
                  ? await ref.read(autoStartNotifierProvider.notifier).enable()
                  : await ref.read(autoStartNotifierProvider.notifier).disable(),
            ),
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.silentStart),
              secondary: const Icon(Icons.visibility_off_rounded),
              value: ref.watch(Preferences.silentStart),
              onChanged: ref.read(Preferences.silentStart.notifier).update,
            ),
          ],
          if (PlatformUtils.isAndroid) const BatteryOptimizationWidget(),
          // iOS ends a VPN that outgrows its memory budget: the limit is always on there
          if (!PlatformUtils.isIOS)
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.memoryLimit),
              subtitle: Text(t.pages.settings.general.memoryLimitMsg),
              secondary: const Icon(Icons.memory_rounded),
              value: !ref.watch(Preferences.disableMemoryLimit),
              onChanged: (value) async => await ref.read(Preferences.disableMemoryLimit.notifier).update(!value),
            ),
          // Debug mode and log level moved to the Logs page. Both decide how
          // much is recorded, which is only meaningful next to the logs
          // themselves — and next to the filters that decide what is shown.
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.connectionTestUrl),
            preferences: ref.watch(ConfigOptions.connectionTestUrl.notifier),
            title: t.pages.settings.general.connectionTestUrl,
            icon: Icons.link_rounded,
          ),
          ListTile(
            title: Text(t.pages.settings.general.urlTestInterval),
            subtitle: Text(ref.watch(ConfigOptions.urlTestInterval).toApproximateTime(isRelativeToNow: false)),
            leading: const Icon(Icons.timer_rounded),
            onTap: () async => await ref
                .read(dialogNotifierProvider.notifier)
                .showSettingSlider(
                  title: t.pages.settings.general.urlTestInterval,
                  initialValue: ref.watch(ConfigOptions.urlTestInterval).inMinutes.coerceIn(0, 60).toDouble(),
                  onReset: ref.read(ConfigOptions.urlTestInterval.notifier).reset,
                  min: 1,
                  max: 60,
                  divisions: 60,
                  labelGen: (value) => Duration(minutes: value.toInt()).toApproximateTime(isRelativeToNow: false),
                )
                .then((value) async {
                  if (value == null) return;
                  await ref.read(ConfigOptions.urlTestInterval.notifier).update(Duration(minutes: value.toInt()));
                }),
          ),
          // how a speed test of the proxy list runs: download or upload, how much, how many proxies
          ListTile(
            title: Text(t.pages.settings.general.speedTest),
            subtitle: Text(
              [
                switch (ref.watch(ConfigOptions.speedTestDirection)) {
                  SpeedTestDirection.download => t.pages.proxies.speedTest.download,
                  SpeedTestDirection.upload => t.pages.proxies.speedTest.upload,
                  SpeedTestDirection.both => t.pages.proxies.speedTest.both,
                },
                t.pages.settings.general.megabytes(n: ref.watch(ConfigOptions.uploadTestSize)),
                if (ref.watch(ConfigOptions.uploadTestLimit) case final limit when limit > 0)
                  t.pages.proxies.speedTest.fastest(n: limit)
                else
                  t.pages.proxies.speedTest.all,
              ].join(' · '),
            ),
            leading: const Icon(Icons.speed_rounded),
            onTap: () => ref.read(dialogNotifierProvider.notifier).showSpeedTest(start: false),
          ),
          ValuePreferenceWidget(
            value: ref.watch(ConfigOptions.clashApiPort),
            preferences: ref.watch(ConfigOptions.clashApiPort.notifier),
            title: t.pages.settings.general.clashApiPort,
            icon: Icons.api_rounded,
            validateInput: isPort,
            digitsOnly: true,
            inputToValue: int.tryParse,
          ),
          if (Platform.isMacOS || Platform.isIOS || Platform.isWindows)
            SwitchListTile.adaptive(
              title: Text(t.pages.settings.general.useSystemTlsEngine),
              subtitle: Text(t.pages.settings.general.useSystemTlsEngineMsg),
              secondary: const Icon(Icons.verified_user_rounded),
              value: ref.watch(ConfigOptions.useSystemTlsEngine),
              onChanged: ref.read(ConfigOptions.useSystemTlsEngine.notifier).update,
            ),
          ChoicePreferenceWidget(
            selected: ref.watch(ConfigOptions.certificateStore),
            preferences: ref.watch(ConfigOptions.certificateStore.notifier),
            choices: CertificateStore.values,
            title: t.pages.settings.general.certificateStore.title,
            icon: Icons.policy_rounded,
            presentChoice: (value) => value.present(t),
          ),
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
          ),
        ],
      ),
    );
  }
}
