import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/widget/adaptive_menu.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_switch.dart';
import 'package:hiddify/features/chain/overview/chain_mode_icon.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The chain a profile runs with, in its settings: off, extra security, the unblocker, or what it
/// gets while the user chose nothing. [onChanged] gets the profile's override with the choice; the
/// page saves it.
class ProfileChainSection extends ConsumerWidget {
  const ProfileChainSection({super.key, required this.profile, required this.onChanged});

  final ProfileEntity profile;
  final ValueChanged<UserOverride> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final override = profile.userOverride ?? const UserOverride();
    final chosen = override.chain;
    final asked = profile.chain?.asked;
    final chain = ActiveChain.of(ref.watch, profile.chain);

    String name(ChainStatus status) => switch (status) {
      ChainStatus.off => t.pages.settings.chain.quick.off,
      ChainStatus.extraSecurity => t.pages.settings.chain.quick.extraSecurity.title,
      ChainStatus.unblocker => t.pages.settings.chain.quick.unblocker.title,
    };
    // what runs without a choice: the profile's own request, else the app's chain
    final unset = asked != null
        ? t.pages.profileDetails.form.chainProfileDefault(value: name(ChainStatus.extraSecurity))
        : t.pages.profileDetails.form.chainAppSetting(
            value: name(ActiveChain.of(ref.watch, null).status),
          );

    Future<void> choose(ChainStatus? status) async {
      if (status == chosen) return;
      final next = override.copyWith(chain: status);
      // the terms of the hop's provider are asked for as it is chosen, not later at connect
      if (status != null && !status.isOff()) {
        final mode = ActiveChain.of(ref.read, profile.copyWith(userOverride: next).chain).hopMode;
        if (!await askChainTerms(ref, mode)) return;
      }
      if (context.mounted) onChanged(next);
    }

    const check = Icon(Icons.check_rounded, size: 16);
    return AdaptiveMenu(
      items: [
        AdaptiveMenuItem(title: unset, trailingIcon: chosen == null ? check : null, onTap: () => choose(null)),
        for (final status in ChainStatus.values)
          AdaptiveMenuItem(
            title: name(status),
            trailingIcon: chosen == status ? check : null,
            onTap: () => choose(status),
          ),
      ],
      builder: (context, toggleVisibility, _) => ListTile(
        leading: chain.status.isOff()
            ? const Icon(Icons.shield_outlined)
            : ChainTypeIcon(
                type: chain.status.isUnblocker() ? ChainType.unblocker : ChainType.extraSecurity,
                mode: chain.hopMode,
              ),
        title: Text(
          t.pages.settings.chain.subtitle,
          style: theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurface),
        ),
        subtitle: Text(chosen == null ? unset : name(chosen), maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.arrow_drop_down_rounded),
        onTap: toggleVisibility,
      ),
      child: null,
    );
  }
}
