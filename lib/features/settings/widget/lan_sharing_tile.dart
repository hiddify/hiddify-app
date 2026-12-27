import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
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
    // adminbg.SharedPort); the kill switch keeps VPN mode
    final needsSecret =
        enabled &&
        PlatformUtils.isDesktop &&
        (mode == ServiceMode.tun || mode == ServiceMode.router || ref.watch(ConfigOptions.killSwitch)) &&
        ref.watch(ConfigOptions.lanSharingPassword).isEmpty;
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

    // every install has a secret (PreferencesVersion4Migration); one the user removed stays removed
    Future<void> setEnabled(bool value) => ref.read(ConfigOptions.allowConnectionFromLan.notifier).update(value);

    return ListTile(
      leading: showLeading ? const Icon(Icons.share_rounded, size: 28) : null,
      title: Text(showLeading ? t.pages.settings.inbound.lanSharing : t.pages.settings.inbound.connectionSharing),
      subtitle: problem == null ? null : Text(problem, style: TextStyle(color: theme.colorScheme.error)),
      // the row opens the dialog; only the switch turns sharing on or off
      onTap: () => ref.read(dialogNotifierProvider.notifier).showLanSharingQr(),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (enabled) ...[
            // opens what other devices need to use the shared proxy
            IconButton.filledTonal(
              tooltip: t.pages.settings.inbound.qrCode,
              onPressed: () => ref.read(dialogNotifierProvider.notifier).showLanSharingQr(),
              icon: const Icon(Icons.qr_code_rounded),
            ),
            SizedBox(height: 32, child: VerticalDivider(width: 16, color: theme.colorScheme.outlineVariant)),
          ],
          Switch.adaptive(value: enabled, onChanged: setEnabled),
        ],
      ),
    );
  }
}
