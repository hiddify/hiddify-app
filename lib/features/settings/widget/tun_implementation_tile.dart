import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The TUN's TCP/IP stack (ConfigOptions.tunImplementation). Under Apple's kill switch it offers only
/// the ones that work with it and says why. A stored choice that does not is kept for when the kill
/// switch is off; until then the row shows Sing 15, which the core runs in its place.
class TunImplementationTile extends ConsumerWidget {
  const TunImplementationTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.inbound;
    final stored = ref.watch(ConfigOptions.tunImplementation);
    final limited =
        ref.watch(ConfigOptions.killSwitch) && ref.watch(hiddifyCoreServiceProvider).core.killSwitchBySystem;
    return ChoicePreferenceWidget(
      selected: limited && !stored.worksWithAppleKillSwitch ? TunImplementation.sing15 : stored,
      preferences: ref.watch(ConfigOptions.tunImplementation.notifier),
      choices: [
        for (final choice in TunImplementation.values)
          if (!limited || choice.worksWithAppleKillSwitch) choice,
      ],
      title: text.tunImplementation,
      icon: Icons.trip_origin_rounded,
      presentChoice: (value) => value.present(t),
      note: limited ? text.tunNotWithKillSwitch : null,
    );
  }
}
