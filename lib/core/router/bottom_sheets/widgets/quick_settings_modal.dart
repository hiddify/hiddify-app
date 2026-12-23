import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/chain/overview/chain_quick_settings.dart';
import 'package:hiddify/features/chain/overview/chain_quick_toggles.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/lan_sharing_tile.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The chain in the quick settings: true brings back the previous App → Extra security → Main
/// profile → Unblocker → Filtering layout ([ChainQuickSettings]) in place of the two switches.
const _classicChainLayout = false;

/// The rows the user can add to or remove from the quick settings, in the order they show.
const _rowKeys = ['mode', 'lan', 'extra', 'unblocker', 'combine', 'ipv6', 'apps', 'killswitch'];

class QuickSettingsModal extends HookConsumerWidget {
  const QuickSettingsModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    // the kill switch keeps VPN mode: the other modes can not be picked while it is on
    final killSwitch = ref.watch(ConfigOptions.killSwitch);
    final rows = ref.watch(Preferences.quickSettingsItems).toSet();
    const divider = Divider(height: 2, thickness: 2);
    final shownRows = <Widget>[
      if (rows.contains('mode'))
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
      if (rows.contains('lan')) const LanSharingPreferenceWidget(showLeading: false),
      if (_classicChainLayout)
        const ChainQuickSettings()
      else if (rows.contains('extra') || rows.contains('unblocker'))
        ChainQuickToggles(extraSecurity: rows.contains('extra'), unblocker: rows.contains('unblocker')),
      if (rows.contains('combine'))
        SwitchListTile.adaptive(
          secondary: Icon(_icon('combine')),
          title: Text(_label(t, 'combine')),
          value: ref.watch(ConfigOptions.combineNetworks),
          onChanged: ref.read(ConfigOptions.combineNetworks.notifier).update,
        ),
      if (rows.contains('ipv6')) const _ToggleRow(QuickToggle.ipv6, icon: Icons.language_rounded),
      if (rows.contains('apps') && QuickToggle.bypassApps.available)
        const _ToggleRow(QuickToggle.bypassApps, icon: Icons.apps_rounded),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            // the sheet's title, and the way to choose its rows at the title's end
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(child: Text(t.pages.home.quickSettings, style: Theme.of(context).textTheme.titleMedium)),
                  TextButton.icon(
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: Text(t.pages.home.quickSettingsCustomize),
                    onPressed: () => showDialog<void>(context: context, builder: (_) => const _QuickSettingsEditor()),
                  ),
                ],
              ),
            ),
            // the rows the user keeps here (the editor above), one divider between each
            for (final (i, row) in shownRows.indexed) ...[if (i > 0) divider, row],
            // its own divider: the row is there only while on, or when the user keeps it there;
            // none when it is the only row
            KillSwitchQuickRow(divider: shownRows.isNotEmpty),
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

/// A setting the user added to the quick settings, as a row with a switch.
class _ToggleRow extends ConsumerWidget {
  const _ToggleRow(this.toggle, {required this.icon});

  final QuickToggle toggle;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final on = quickToggleOn(ref.watch, toggle);
    return ListTile(
      leading: Icon(icon),
      title: Text(_label(t, toggle.key)),
      onTap: () => flipQuickToggle(ref.read, toggle),
      trailing: Switch.adaptive(value: on, onChanged: (_) => flipQuickToggle(ref.read, toggle)),
    );
  }
}

String _label(Translations t, String key) {
  final a = t.pages.homeWidget.actions;
  return switch (key) {
    'mode' => t.pages.settings.inbound.serviceMode,
    'lan' => a.lan,
    'extra' => a.extra,
    'unblocker' => a.unblocker,
    'combine' => t.pages.settings.routing.combineNetworks,
    'ipv6' => a.ipv6,
    'apps' => a.apps,
    'killswitch' => a.killswitch,
    _ => key,
  };
}

IconData _icon(String key) => switch (key) {
  'mode' => Icons.alt_route_rounded,
  'lan' => Icons.share_rounded,
  'extra' => Icons.security_rounded,
  'unblocker' => Icons.vpn_lock_rounded,
  'combine' => Icons.call_merge_rounded,
  'ipv6' => Icons.language_rounded,
  'apps' => Icons.apps_rounded,
  'killswitch' => Icons.public_off_rounded,
  _ => Icons.tune_rounded,
};

/// Picks the rows the quick settings show.
class _QuickSettingsEditor extends ConsumerWidget {
  const _QuickSettingsEditor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final rows = ref.watch(Preferences.quickSettingsItems);
    final killSwitchRow = ref.watch(ConfigOptions.killSwitchInQuickSettings);

    bool shown(String key) => key == 'killswitch' ? killSwitchRow : rows.contains(key);

    Future<void> set(String key, bool show) async {
      if (key == 'killswitch') {
        await ref.read(ConfigOptions.killSwitchInQuickSettings.notifier).update(show);
        return;
      }
      // kept in the sheet's own order, whatever order they were picked in; read now, so a second
      // tap before the dialog is built again does not undo the first
      final next = ref.read(Preferences.quickSettingsItems).where(_rowKeys.contains).toSet();
      if (show) {
        next.add(key);
      } else {
        next.remove(key);
      }
      await ref.read(Preferences.quickSettingsItems.notifier).update(_rowKeys.where(next.contains).toList());
    }

    final theme = Theme.of(context);
    return AlertDialog(
      icon: const Icon(Icons.dashboard_customize_rounded),
      title: Text(t.pages.home.quickSettings),
      contentPadding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                t.pages.home.quickSettingsEdit,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            for (final key in _rowKeys)
              if (key != 'apps' || QuickToggle.bypassApps.available)
                SwitchListTile.adaptive(
                  contentPadding: const EdgeInsetsDirectional.only(start: 24, end: 16),
                  secondary: Icon(_icon(key), color: shown(key) ? theme.colorScheme.primary : null),
                  value: shown(key),
                  title: Text(_label(t, key)),
                  onChanged: (value) => set(key, value),
                ),
          ],
        ),
      ),
      actions: [
        FilledButton.tonal(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.pages.home.quickSettingsEditDone),
        ),
      ],
    );
  }
}
