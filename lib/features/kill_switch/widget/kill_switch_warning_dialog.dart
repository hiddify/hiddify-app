import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What turning the kill switch on means, before it is on: no internet while the VPN is down, VPN
/// mode only, administrator rights on a computer, the region's sites through the proxy (or, with
/// custom routing on, around it), and holding the button to stop. Pops true when the user turns it
/// on.
class KillSwitchWarningDialog extends ConsumerWidget {
  const KillSwitchWarningDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final w = t.pages.killSwitch.warning;
    final theme = Theme.of(context);
    final core = ref.watch(hiddifyCoreServiceProvider).core;
    Widget point(IconData icon, String text, {bool strong = false}) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: strong ? killSwitchColor : theme.colorScheme.onSurfaceVariant),
          const Gap(12),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: strong ? FontWeight.w600 : null)),
          ),
        ],
      ),
    );

    return AlertDialog(
      icon: const KillSwitchIcon(on: true, size: 32),
      title: Text(w.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.intro, style: theme.textTheme.bodyMedium),
              point(Icons.wifi_off_rounded, w.noInternet, strong: true),
              point(Icons.vpn_lock_rounded, w.vpnMode),
              if (core.killSwitchBySystem)
                point(Icons.verified_user_rounded, w.system)
              else if (core.hasKillSwitchFirewall)
                point(Icons.admin_panel_settings_rounded, w.admin),
              // with custom routing on, the region's sites go direct: the user reads that here too
              point(
                Icons.public_rounded,
                ref.watch(ConfigOptions.killSwitchCustomRouting) ? t.pages.killSwitch.how.customRouting : w.region,
              ),
              if (ref.watch(ConfigOptions.killSwitchHold)) point(Icons.touch_app_rounded, w.hold),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(false), child: Text(t.common.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: killSwitchColor, foregroundColor: Colors.white),
          onPressed: () => context.pop(true),
          child: Text(w.confirm),
        ),
      ],
    );
  }
}
