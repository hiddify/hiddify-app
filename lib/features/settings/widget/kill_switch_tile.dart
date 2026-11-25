import 'package:flutter/material.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The kill switch: VPN mode with strict routes and no region bypass, stopped only by holding the
/// home button ([ConfigOptions.killSwitch]).
class KillSwitchTile extends ConsumerWidget {
  const KillSwitchTile({super.key, this.showLeading = true});

  /// Hidden in the quick settings, as the other rows there.
  final bool showLeading;

  /// Turns it on or off. On, a proxy mode becomes VPN mode, so every page shows the mode the core
  /// runs in.
  static Future<void> set(WidgetRef ref, bool on) async {
    if (on && !{ServiceMode.tun, ServiceMode.router}.contains(ref.read(ConfigOptions.serviceMode))) {
      await ref.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.tun);
    }
    await ref.read(ConfigOptions.killSwitch.notifier).update(on);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.settings.inbound.killSwitch;
    final on = ref.watch(ConfigOptions.killSwitch);
    return SwitchListTile.adaptive(
      secondary: showLeading ? const Icon(Icons.shield_rounded) : null,
      title: Text(k.title),
      subtitle: Text(k.subtitle),
      value: on,
      onChanged: (value) => set(ref, value),
    );
  }
}
