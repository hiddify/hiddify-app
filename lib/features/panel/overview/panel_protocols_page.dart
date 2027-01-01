import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/panel/widget/panel_prompts.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

typedef _Preference<T> = StateNotifierProvider<PreferencesNotifier<T, T>, T>;

/// What people connect with. All but [socks] are encrypted, and may serve the internet.
enum PanelProtocol {
  hysteria2('Hysteria2', Icons.bolt_rounded),
  vless('VLESS', Icons.enhanced_encryption_rounded),
  shadowsocks('Shadowsocks', Icons.blur_on_rounded),
  ikev2('IKEv2', Icons.vpn_key_rounded),
  socks('SOCKS', Icons.home_rounded);

  const PanelProtocol(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Android and iOS give no app the ports of IKEv2.
  static final available = [
    for (final protocol in values)
      if (protocol != ikev2 || !(PlatformUtils.isAndroid || PlatformUtils.isIOS)) protocol,
  ];

  _Preference<bool> get on => switch (this) {
    hysteria2 => ConfigOptions.panelHysteria2,
    vless => ConfigOptions.panelVless,
    shadowsocks => ConfigOptions.panelShadowsocks,
    ikev2 => ConfigOptions.panelIkev2,
    socks => ConfigOptions.panelSocks,
  };

  /// Null for IKEv2, whose ports are fixed.
  _Preference<int>? get port => switch (this) {
    hysteria2 => ConfigOptions.panelHysteria2Port,
    vless => ConfigOptions.panelVlessPort,
    shadowsocks => ConfigOptions.panelShadowsocksPort,
    ikev2 => null,
    socks => ConfigOptions.lanSharingPort,
  };

  String hint(Translations$pages$settings$panel$en text) => switch (this) {
    hysteria2 => text.hysteria2,
    vless => text.vless,
    shadowsocks => text.shadowsocks,
    ikev2 => text.ikev2,
    socks => text.socks,
  };
}

/// Which servers the people of the connection's sharing have, and their ports.
class PanelProtocolsPage extends ConsumerWidget {
  const PanelProtocolsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.protocols)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  text.protocolsHint,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              _Group(
                icon: Icons.lock_rounded,
                title: text.encrypted,
                hint: text.encryptedHint,
                protocols: [
                  for (final protocol in PanelProtocol.available)
                    if (protocol != PanelProtocol.socks) protocol,
                ],
              ),
              _Group(
                icon: Icons.lock_open_rounded,
                title: text.plain,
                hint: text.plainHint,
                protocols: const [PanelProtocol.socks],
              ),
              const Gap(24),
              const _SharePageTile(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.icon, required this.title, required this.hint, required this.protocols});

  final IconData icon;
  final String title;
  final String hint;
  final List<PanelProtocol> protocols;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 24, 8, 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text(title, style: theme.textTheme.titleMedium)),
                    Text(
                      hint,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Material(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, protocol) in protocols.indexed) ...[
                if (index > 0) Divider(height: 1, indent: 64, color: theme.colorScheme.outlineVariant),
                _ProtocolTile(protocol),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProtocolTile extends ConsumerWidget {
  const _ProtocolTile(this.protocol);

  final PanelProtocol protocol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final colors = Theme.of(context).colorScheme;
    final on = ref.watch(protocol.on);
    final port = protocol.port;
    // only the core that runs knows whether it may open the ports of IKEv2
    final status = ref.watch(serviceRunningProvider) ? ref.watch(panelStatusProvider).value : null;
    final refused = protocol == PanelProtocol.ikev2 && on && status != null && !status.ikev2Available;

    return SwitchListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(20, 6, 16, 6),
      secondary: Icon(protocol.icon, color: on ? colors.primary : colors.onSurfaceVariant),
      title: Row(
        children: [
          Flexible(child: Text(protocol == PanelProtocol.socks ? 'SOCKS / HTTP' : protocol.label)),
          const Gap(8),
          if (port != null)
            _PortPill(port: ref.watch(port), onTap: () => _editPort(ref, port)),
        ],
      ),
      subtitle: Text(
        refused ? text.ikev2NeedsAdmin : protocol.hint(text),
        style: refused ? TextStyle(color: colors.error) : null,
      ),
      value: on,
      onChanged: (value) =>
          value && protocol == PanelProtocol.socks ? turnSocksOn(ref) : ref.read(protocol.on.notifier).update(value),
    );
  }

  Future<void> _editPort(WidgetRef ref, _Preference<int> port) async {
    final text = ref.read(translationsProvider).requireValue.pages.settings.panel;
    final taken = usedPorts(ref)..remove(ref.read(port));
    final notifier = ref.read(port.notifier);
    final value = await ref
        .read(dialogNotifierProvider.notifier)
        .showSettingInput<int>(
          title: '${protocol.label} · ${text.port}',
          initialValue: ref.read(port),
          validator: (input) => isPort(input) && !taken.contains(int.tryParse(input)),
          mapTo: int.tryParse,
          digitsOnly: true,
          onReset: notifier.reset,
        );
    if (value != null) await notifier.update(value);
  }
}

/// The page a link opens, and its port.
class _SharePageTile extends ConsumerWidget {
  const _SharePageTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final colors = Theme.of(context).colorScheme;
    final port = ref.watch(ConfigOptions.panelPagePort);
    final status = ref.watch(serviceRunningProvider) ? ref.watch(panelStatusProvider).value : null;
    final taken = pagePortTaken(status, port);
    void change() => changePagePort(ref, problem: taken ? status : null);
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(20, 6, 16, 6),
        leading: const Icon(Icons.qr_code_2_rounded),
        title: Row(
          children: [
            Flexible(child: Text(text.sharePage)),
            const Gap(8),
            _PortPill(port: port, onTap: change),
          ],
        ),
        subtitle: Text(
          taken ? text.pagePortTaken(port: port) : text.sharePageHint,
          style: taken ? TextStyle(color: colors.error) : null,
        ),
        onTap: change,
      ),
    );
  }
}

/// The port beside a server's name; a tap changes it.
class _PortPill extends ConsumerWidget {
  const _PortPill({required this.port, required this.onTap});

  final int port;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Tooltip(
      message: ref.watch(translationsProvider).requireValue.pages.settings.panel.port,
      child: Material(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 8, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$port', style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
                const Gap(4),
                Icon(Icons.edit_rounded, size: 12, color: theme.colorScheme.onSecondaryContainer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
