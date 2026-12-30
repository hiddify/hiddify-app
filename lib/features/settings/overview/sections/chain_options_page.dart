import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/chain/notifier/chain_switch.dart';
import 'package:hiddify/features/chain/overview/chain_timeline.dart';
import 'package:hiddify/features/profile/details/profile_chain_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/hop_filter_tile.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/features/settings/widget/psiphon_keep_server_tile.dart';
import 'package:hiddify/features/settings/widget/warp_hop_options.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChainOptionsPage extends HookConsumerWidget {
  const ChainOptionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final profiles = ref.watch(profilesNotifierProvider).value ?? [];
    final chain = ref.watch(activeChainProvider);
    final psiphonHop = !chain.status.isOff() && chain.hopMode == ChainMode.psiphon;
    final active = ref.watch(activeProfileProvider).value;
    // a hop picked for the active profile alone is changed there, not in the settings of the others
    final ownHop = active?.chain?.profileId == null
        ? null
        : OwnHopProfileTile(profile: active!, onChanged: ref.read(chainSwitchProvider).setOwnHopProfile);
    return Scaffold(
      appBar: AppBar(title: Text(t.pages.settings.chain.title)),
      body: ListView(
        children: [
          const ChainTimeline(level: ChainTimelineLevel.app),
          ChainTimeline(
            level: ChainTimelineLevel.extraSecurity,
            childeren: chain.status.isExtraSecurity()
                ? switch (chain.extraSecurityMode) {
                    ChainMode.psiphon => [
                      ChoicePreferenceWidget(
                        selected: ref.watch(ConfigOptions.extraSecurityPsiphonRegion),
                        preferences: ref.watch(ConfigOptions.extraSecurityPsiphonRegion.notifier),
                        choices: PsiphonRegion.values,
                        title: t.pages.settings.chain.psiphon.selectServerRegion,
                        showFlag: true,
                        icon: Icons.place_rounded,
                        presentChoice: (value) => value.present(t),
                        onChanged: (val) async {
                          await ref.read(ConfigOptions.extraSecurityPsiphonRegion.notifier).update(val);
                        },
                      ),
                      ChoicePreferenceWidget(
                        selected: ref.watch(ConfigOptions.extraSecurityPsiphonProtocolMode),
                        preferences: ref.watch(ConfigOptions.extraSecurityPsiphonProtocolMode.notifier),
                        choices: PsiphonProtocolMode.behindDetour,
                        title: t.pages.settings.chain.psiphon.protocolMode,
                        icon: Icons.alt_route_rounded,
                        presentChoice: (value) => value.present(t),
                      ),
                      ValuePreferenceWidget(
                        value: ref.watch(ConfigOptions.extraSecurityPsiphonOslRootUrl),
                        preferences: ref.watch(ConfigOptions.extraSecurityPsiphonOslRootUrl.notifier),
                        title: t.pages.settings.chain.psiphon.oslRootUrl,
                        icon: Icons.dns_rounded,
                        presentValue: (value) => value.isEmpty ? t.common.auto : value,
                      ),
                      const PsiphonKeepServerTile(),
                    ],
                    ChainMode.warp => [WarpHopOptions(ConfigOptions.extraSecurityWarp)],
                    ChainMode.profile when ownHop != null => [ownHop, const HopFilterTile(ChainType.extraSecurity)],
                    ChainMode.profile => [
                      ChoicePreferenceWidget(
                        selected: ref.watch(chainProfileNotifierProvider(ChainType.extraSecurity)).value,
                        preferences: ref.watch(ConfigOptions.extraSecurityProfileId.notifier),
                        choices: profiles,
                        title: t.pages.settings.chain.profile.selectProfile,
                        icon: Icons.view_list_rounded,
                        presentChoice: (value) => (value as ProfileEntity?)?.name ?? '',
                        autoUpdate: false,
                        onChanged: (val) async {
                          if (val is ProfileEntity) {
                            await ref.read(ConfigOptions.extraSecurityProfileId.notifier).update(val.id);
                          }
                        },
                      ),
                      const HopFilterTile(ChainType.extraSecurity),
                    ],
                  }
                : [],
          ),
          ChainTimeline(
            level: ChainTimelineLevel.mainProfile,
            childeren: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                child: Text(
                  ref.watch(activeProfileProvider).value?.name ?? t.common.notSet,
                  style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // the switches of this page then change the profile, not the settings of the others
              if (ref.watch(activeProfileProvider).value?.chain != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 16, bottom: 10),
                  child: Text(
                    t.pages.settings.chain.levels.mainProfile.ownChain,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                  ),
                ),
              // for a Psiphon of the profile: shown here while no chain hop is Psiphon, which
              // shows it in its own options
              if (!psiphonHop) const PsiphonKeepServerTile(),
            ],
          ),
          ChainTimeline(
            level: ChainTimelineLevel.unblocker,
            childeren: chain.status.isUnblocker()
                ? switch (chain.unblockerMode) {
                    ChainMode.psiphon => [
                      ChoicePreferenceWidget(
                        selected: ref.watch(ConfigOptions.unblockerPsiphonRegion),
                        preferences: ref.watch(ConfigOptions.unblockerPsiphonRegion.notifier),
                        choices: PsiphonRegion.values,
                        title: t.pages.settings.chain.psiphon.selectServerRegion,
                        showFlag: true,
                        icon: Icons.place_rounded,
                        presentChoice: (value) => value.present(t),
                        onChanged: (val) async {
                          await ref.read(ConfigOptions.unblockerPsiphonRegion.notifier).update(val);
                        },
                      ),
                      ChoicePreferenceWidget(
                        selected: ref.watch(ConfigOptions.unblockerPsiphonProtocolMode),
                        preferences: ref.watch(ConfigOptions.unblockerPsiphonProtocolMode.notifier),
                        choices: PsiphonProtocolMode.values,
                        title: t.pages.settings.chain.psiphon.protocolMode,
                        icon: Icons.alt_route_rounded,
                        presentChoice: (value) => value.present(t),
                      ),
                      // the core pairs with a personal Conduit in the in-proxy mode only
                      if (ref.watch(ConfigOptions.unblockerPsiphonProtocolMode) == PsiphonProtocolMode.inproxy)
                        ValuePreferenceWidget(
                          value: ref.watch(ConfigOptions.unblockerPsiphonConduitPairingId),
                          preferences: ref.watch(ConfigOptions.unblockerPsiphonConduitPairingId.notifier),
                          title: t.pages.settings.chain.profile.conduitPairingId,
                          icon: Icons.link_rounded,
                          presentValue: (value) => value.isEmpty ? t.common.notSet : value,
                        ),
                      ValuePreferenceWidget(
                        value: ref.watch(ConfigOptions.unblockerPsiphonOslRootUrl),
                        preferences: ref.watch(ConfigOptions.unblockerPsiphonOslRootUrl.notifier),
                        title: t.pages.settings.chain.psiphon.oslRootUrl,
                        icon: Icons.dns_rounded,
                        presentValue: (value) => value.isEmpty ? t.common.auto : value,
                      ),
                      SwitchListTile.adaptive(
                        title: Text(t.pages.settings.chain.psiphon.beastMode),
                        subtitle: Text(t.pages.settings.chain.psiphon.beastModeMsg),
                        secondary: const Icon(Icons.bolt_rounded),
                        value: ref.watch(ConfigOptions.unblockerPsiphonBeastMode),
                        onChanged: ref.read(ConfigOptions.unblockerPsiphonBeastMode.notifier).update,
                      ),
                      const PsiphonKeepServerTile(),
                    ],
                    ChainMode.warp => [WarpHopOptions(ConfigOptions.unblockerWarp)],
                    ChainMode.profile when ownHop != null => [ownHop, const HopFilterTile(ChainType.unblocker)],
                    ChainMode.profile => [
                      ChoicePreferenceWidget(
                        selected: ref.watch(chainProfileNotifierProvider(ChainType.unblocker)).value,
                        preferences: ref.watch(ConfigOptions.unblockerProfileId.notifier),
                        choices: profiles,
                        title: t.pages.settings.chain.profile.selectProfile,
                        icon: Icons.view_list_rounded,
                        presentChoice: (value) => (value as ProfileEntity?)?.name ?? '',
                        autoUpdate: false,
                        onChanged: (val) async {
                          if (val is ProfileEntity) {
                            await ref.read(ConfigOptions.unblockerProfileId.notifier).update(val.id);
                          }
                        },
                      ),
                      const HopFilterTile(ChainType.unblocker),
                    ],
                  }
                : [],
          ),
          const ChainTimeline(level: ChainTimelineLevel.filtering),
        ],
      ),
    );
  }
}

// SwitchListTile.adaptive(
//   title: Text(t.pages.settings.warp.enable),
//   value: isWarpEnabled,
//   secondary: const Icon(Icons.cloud_rounded),
//   onChanged: (value) async {
//     await ref.read(ConfigOptions.enableWarp.notifier).update(value);
//     if (value) await ref.read(warpOptionNotifierProvider.notifier).genWarps();
//   },
// ),
// ListTile(
//   title: Text(t.pages.settings.warp.generateConfig),
//   subtitle: !isWarpEnabled
//       ? null
//       : warpOptions.when(
//           loading: () => null,
//           data: (_) => null,
//           error: (_, _) =>
//               Text(t.pages.settings.warp.missingConfig, style: TextStyle(color: theme.colorScheme.error)),
//         ),
//   trailing: warpOptions.isLoading
//       ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator())
//       : null,
//   leading: const Icon(Icons.build_rounded),
//   enabled: isWarpEnabled && !warpOptions.isLoading,
//   onTap: warpOptions.isLoading
//       ? null
//       : () async {
//           await ref.read(warpOptionNotifierProvider.notifier).genWarps();
//         },
// ),
// ChoicePreferenceWidget(
//   selected: ref.watch(ConfigOptions.warpDetourMode),
//   preferences: ref.watch(ConfigOptions.warpDetourMode.notifier),
//   enabled: isWarpEnabled,
//   choices: WarpDetourMode.values,
//   title: t.pages.settings.warp.detourMode,
//   icon: Icons.alt_route_rounded,
//   presentChoice: (value) => value.present(t),
// ),
