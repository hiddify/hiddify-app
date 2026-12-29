import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/widget/adaptive_menu.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_switch.dart';
import 'package:hiddify/features/chain/overview/chain_mode_icon.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The chain a profile runs with, in its settings: off, extra security, the unblocker, or what it
/// gets while the user chose nothing. While one is on, also the profile its hop goes through.
/// [onChanged] gets the profile's override with the choice; the page saves it.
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
      // the profile picked for the hop goes with the user's own chain
      final next = override.copyWith(chain: status, chainProfileId: status == null ? null : override.chainProfileId);
      // the terms of the hop's provider are asked for as it is chosen, not later at connect
      if (status != null && !status.isOff()) {
        final mode = ActiveChain.of(ref.read, profile.copyWith(userOverride: next).chain).hopMode;
        if (!await askChainTerms(ref, mode)) return;
      }
      if (context.mounted) onChanged(next);
    }

    const check = Icon(Icons.check_rounded, size: 16);
    final menu = AdaptiveMenu(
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
    if (chosen == null || chosen.isOff()) return menu;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        menu,
        OwnHopProfileTile(
          profile: profile,
          onChanged: (id) => onChanged(override.copyWith(chainProfileId: id)),
        ),
      ],
    );
  }
}

/// The profile the hop of [profile]'s own chain takes its proxies from: any other profile, or what the
/// settings say. [onChanged] gets the id of the picked one, null for the settings' hop.
class OwnHopProfileTile extends ConsumerWidget {
  const OwnHopProfileTile({super.key, required this.profile, required this.onChanged});

  final ProfileEntity profile;
  final ValueChanged<String?> onChanged;

  /// The settings' hop among the picker's choices, which are ids: null is a closed picker.
  static const _settings = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final profiles = ref.watch(profilesNotifierProvider).value ?? const <ProfileEntity>[];
    final names = {for (final profile in profiles) profile.id: profile.name};

    // the hop without a pick: the settings' mode, or the profile it takes
    final own = profile.chain;
    final unset = ActiveChain.of(ref.watch, (chosen: own?.chosen, asked: own?.asked, profileId: null));
    final unsetId = ref.watch(
      unset.status.isUnblocker() ? ConfigOptions.unblockerProfileId : ConfigOptions.extraSecurityProfileId,
    );
    final unsetName = (unset.hopMode.isProfile() ? names[unsetId] : null) ?? unset.hopMode.present(t);

    String name(String id) =>
        id == _settings ? t.pages.profileDetails.form.chainAppSetting(value: unsetName) : names[id] ?? t.common.notSet;
    final selected = own?.profileId ?? _settings;

    Future<void> pick() async {
      final picked = await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingPicker<String>(
            title: t.pages.settings.chain.profile.selectProfile,
            selected: selected,
            options: [
              _settings,
              for (final other in profiles)
                if (other.id != profile.id) other.id,
            ],
            getTitle: name,
          );
      if (picked == null || picked == selected || !context.mounted) return;
      // the terms of the settings' hop are asked for as it is chosen, not later at connect
      if (picked == _settings && !await askChainTerms(ref, unset.hopMode)) return;
      if (context.mounted) onChanged(picked == _settings ? null : picked);
    }

    return ListTile(
      leading: const Icon(Icons.view_list_rounded),
      title: Text(
        t.pages.settings.chain.profile.selectProfile,
        style: theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurface),
      ),
      subtitle: Text(name(selected), maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.arrow_drop_down_rounded),
      onTap: pick,
    );
  }
}
