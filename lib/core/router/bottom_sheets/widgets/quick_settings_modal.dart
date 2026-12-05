import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/chain/overview/chain_quick_settings.dart';
import 'package:hiddify/features/chain/overview/chain_quick_toggles.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/lan_sharing_tile.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The chain in the quick settings: true brings back the previous App → Extra security → Main
/// profile → Unblocker → Filtering layout ([ChainQuickSettings]) in place of the two switches.
const _classicChainLayout = false;

class QuickSettingsModal extends HookConsumerWidget {
  const QuickSettingsModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    // the kill switch keeps VPN mode: the other modes can not be picked while it is on
    final killSwitch = ref.watch(ConfigOptions.killSwitch);

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton(
                showSelectedIcon: false,
                segments: ServiceMode.choices
                    .map(
                      (e) => ButtonSegment(
                        value: e,
                        enabled: !killSwitch || e == ServiceMode.tun || e == ServiceMode.router,
                        tooltip: killSwitch && e != ServiceMode.tun && e != ServiceMode.router
                            ? t.pages.killSwitch.modeLocked
                            : null,
                        label: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(e.presentShort(t), textAlign: TextAlign.center),
                        ),
                      ),
                    )
                    .toList(),
                selected: {ref.watch(ConfigOptions.serviceMode)},
                onSelectionChanged: (newSet) => ref.read(ConfigOptions.serviceMode.notifier).update(newSet.first),
              ),
            ),
            const Divider(height: 2, thickness: 2),
            const LanSharingPreferenceWidget(showLeading: false),
            const Divider(height: 2, thickness: 2),
            if (_classicChainLayout) const ChainQuickSettings() else const ChainQuickToggles(),
            // its own divider: the row is there only while on, or when the user keeps it there
            const KillSwitchQuickRow(),
            // const Gap(12),
            // ListTile(
            //   leading: const Icon(Icons.cloud_rounded),
            //   title: Text(ref.watch(ConfigOptions.warpDetourMode).presentExplain(t)),
            //   onLongPress: () {
            //     context.pop();
            //     context.goNamed('warpOptions');
            //   },
            //   onTap: () async {
            //     final value = ref.watch(ConfigOptions.enableWarp);
            //     await ref.read(ConfigOptions.enableWarp.notifier).update(!value);
            //   },
            //   trailing: Switch.adaptive(
            //     value: ref.watch(ConfigOptions.enableWarp),
            //     onChanged: (value) async {
            //       await ref.read(ConfigOptions.enableWarp.notifier).update(value);
            //       // await ref.read(warpOptionNotifierProvider.notifier).genWarps();
            //     },
            //   ),
            // ),
            // ListTile(
            //   leading: const Icon(Icons.content_cut_rounded),
            //   title: Text(t.pages.settings.tlsTricks.title),
            //   onTap: () {
            //     context.pop();
            //     context.goNamed('tlsTricks');
            //   },
            //   trailing: Switch.adaptive(
            //     value: ref.watch(ConfigOptions.enableTlsFragment),
            //     onChanged: ref.read(ConfigOptions.enableTlsFragment.notifier).update,
            //   ),
            // ),
          ],
        ),
      ),
    );
  }
}
