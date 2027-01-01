import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class LanSharingPreferenceWidget extends ConsumerWidget {
  const LanSharingPreferenceWidget({super.key, this.showLeading = true});

  /// Whether to show the leading icon of the [ListTile].
  ///
  /// Hidden when the widget is embedded in the quick settings modal, where it is titled Connection
  /// sharing.
  final bool showLeading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final enabled = ref.watch(ConfigOptions.allowConnectionFromLan);
    final mode = ref.watch(ConfigOptions.serviceMode);
    // on a desktop the VPN runs in a privileged service, which shares only with a secret (hiddify-core
    // adminbg.SharedPorts); the kill switch keeps VPN mode
    final needsSecret =
        enabled &&
        PlatformUtils.isDesktop &&
        (mode == ServiceMode.tun || mode == ServiceMode.router || ref.watch(ConfigOptions.killSwitch)) &&
        ref.watch(ConfigOptions.lanSharingPassword).isEmpty &&
        (ref.watch(panelUsersNotifierProvider).value?.isEmpty ?? true);
    // on Linux the firewall tells the core's traffic by its marks, which an answer to a device of the network
    // does not carry; Windows and macOS let the whole program through
    final blocked =
        enabled &&
        PlatformUtils.isLinux &&
        ref.watch(ConfigOptions.killSwitch) &&
        ref.watch(ConfigOptions.killSwitchFirewall) &&
        !ref.watch(ConfigOptions.killSwitchAllowLan);
    final problem = needsSecret
        ? t.pages.settings.inbound.vpnNeedsSecret
        : blocked
        ? t.pages.settings.inbound.killSwitchBlocksLan
        : null;

    // who it is shared with, and how, is on the page of its own
    void open() {
      final router = GoRouter.of(context);
      // the quick settings are a sheet over the page
      if (!showLeading) Navigator.of(context).pop();
      router.goNamed('panel');
    }

    Future<void> setEnabled(bool value) async {
      await ref.read(ConfigOptions.allowConnectionFromLan.notifier).update(value);
      if (value && context.mounted) open();
    }

    return ListTile(
      leading: showLeading ? const Icon(Icons.wifi_tethering_rounded) : null,
      title: Text(showLeading ? t.pages.settings.inbound.lanSharing : t.pages.settings.inbound.connectionSharing),
      subtitle: problem == null ? null : Text(problem, style: TextStyle(color: theme.colorScheme.error)),
      onTap: open,
      trailing: Switch.adaptive(value: enabled, onChanged: setEnabled),
    );
  }
}
