import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/panel/overview/panel_protocols_page.dart';
import 'package:hiddify/features/panel/widget/panel_prompts.dart';
import 'package:hiddify/features/panel/widget/person_dialogs.dart';
import 'package:hiddify/features/panel/widget/person_sheet.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shares this device's connection: the switch, who may join (this network, the internet), and the
/// people, each with a link of their own. What they connect with is one page further in.
class PanelPage extends ConsumerWidget {
  const PanelPage({super.key});

  /// The ports the user was asked about: once for each, the button on a person's sheet stays.
  static final _asked = <int>{};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final on = ref.watch(ConfigOptions.allowConnectionFromLan);
    ref.listen(panelStatusProvider, (_, status) {
      final port = ref.read(ConfigOptions.panelPagePort);
      if (on && pagePortTaken(status.value, port) && _asked.add(port)) changePagePort(ref, problem: status.value);
    });

    return Scaffold(
      appBar: AppBar(title: Text(text.title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              const _Hero(),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: on ? 1 : 0.38,
                // off, the rest only shows what sharing would offer
                child: IgnorePointer(
                  ignoring: !on,
                  child: ExcludeFocus(
                    excluding: !on,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Heading(text.who),
                        const _Who(),
                        _Heading(text.people, trailing: on ? const _AddPerson() : null),
                        const _People(),
                        const Gap(12),
                        const _Protocols(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(8, 20, 0, 8),
    child: SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

/// The switch, on a card that takes the app's colour while the connection is shared, and what to do next.
class _Hero extends ConsumerWidget {
  const _Hero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final on = ref.watch(ConfigOptions.allowConnectionFromLan);
    final running = ref.watch(serviceRunningProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final live = on && running;
    final foreground = on ? colors.onPrimary : colors.onSurface;

    void toggle(bool value) {
      HapticFeedback.lightImpact();
      ref.read(ConfigOptions.allowConnectionFromLan.notifier).update(value);
    }

    return MergeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: on
                ? [colors.primary, Color.lerp(colors.primary, colors.tertiary, 0.65)!]
                : [colors.surfaceContainerHigh, colors.surfaceContainerHigh],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => toggle(!on),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(live ? Icons.wifi_tethering_rounded : Icons.wifi_tethering_off_rounded, color: foreground, size: 32),
                      const Spacer(),
                      Switch(
                        value: on,
                        onChanged: toggle,
                        activeThumbColor: colors.primary,
                        activeTrackColor: colors.onPrimary,
                      ),
                    ],
                  ),
                  const Gap(12),
                  Text(
                    !on ? text.off : (running ? text.on : text.waiting),
                    style: textTheme.headlineSmall?.copyWith(color: foreground, fontWeight: FontWeight.w600),
                  ),
                  const Gap(4),
                  Text(
                    on && !running ? text.waitingHint : text.about,
                    style: textTheme.bodyMedium?.copyWith(color: on ? foreground.withValues(alpha: 0.86) : colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Who it is for: those on this network always, and those on the internet when asked for.
class _Who extends ConsumerWidget {
  const _Who();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final internet = ref.watch(ConfigOptions.panelInternet);
    final host = ref.watch(ConfigOptions.panelHost);
    final colors = Theme.of(context).colorScheme;
    final status = ref.watch(panelStatusProvider).value;
    // with an address of its own on the internet, no router stands before this device
    final direct = status?.publicAddresses.contains(host) ?? false;

    Future<void> askHost() async {
      // read now: this card may be gone when the answer comes
      final saveHost = ref.read(ConfigOptions.panelHost.notifier).update;
      final saveInternet = ref.read(ConfigOptions.panelInternet.notifier).update;
      final answer = await ref
          .read(dialogNotifierProvider.notifier)
          .show<String>(InternetAddressDialog(address: host.isEmpty ? status?.publicAddresses.firstOrNull ?? '' : host));
      if (answer == null) return;
      await saveHost(answer);
      await saveInternet(true);
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Choice(
                  icon: Icons.home_rounded,
                  title: text.local,
                  hint: text.localHint,
                  selected: true,
                  onTap: null,
                ),
              ),
              const Gap(12),
              Expanded(
                child: _Choice(
                  icon: Icons.public_rounded,
                  title: text.internet,
                  hint: text.internetHint,
                  selected: internet,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (internet || host.isNotEmpty) {
                      ref.read(ConfigOptions.panelInternet.notifier).update(!internet);
                    } else {
                      askHost();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !internet
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Material(
                    color: colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const Icon(Icons.pin_drop_outlined),
                      // left to right, at the start of the line of a right-to-left page
                      title: Text('\u2066$host\u2069'),
                      subtitle: direct ? null : Text(_openPorts(ref, text)),
                      trailing: const Icon(Icons.edit_outlined, size: 20),
                      onTap: askHost,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  static String _openPorts(WidgetRef ref, Translations$pages$settings$panel$en text) {
    int? port(PanelProtocol protocol) => ref.watch(protocol.on) ? ref.watch(protocol.port!) : null;
    final hysteria2 = port(PanelProtocol.hysteria2);
    final vless = port(PanelProtocol.vless);
    final shadowsocks = port(PanelProtocol.shadowsocks);
    final ikev2 = ref.watch(ConfigOptions.panelIkev2);
    return text.openPorts(
      tcp: [ref.watch(ConfigOptions.panelPagePort), ?vless, ?shadowsocks].join(', '),
      udp: [?hysteria2, ?shadowsocks, if (ikev2) ...[500, 4500]].join(', '),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.icon, required this.title, required this.hint, required this.selected, required this.onTap});

  final IconData icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;
    return Semantics(
      checked: selected,
      button: onTap != null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? colors.primaryContainer : colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? colors.primary : colors.outlineVariant, width: selected ? 1.5 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(icon, color: foreground),
                      Icon(
                        selected ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                        size: 20,
                        color: selected ? colors.primary : colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const Gap(10),
                  Text(title, style: textTheme.titleSmall?.copyWith(color: foreground)),
                  const Gap(2),
                  Text(
                    hint,
                    style: textTheme.bodySmall?.copyWith(
                      color: selected ? foreground.withValues(alpha: 0.8) : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddPerson extends ConsumerWidget {
  const _AddPerson();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    // while there is nobody, the empty list has the button
    if (ref.watch(panelUsersNotifierProvider).value?.isEmpty ?? true) return const SizedBox.shrink();
    return FilledButton.tonalIcon(
      onPressed: () => addPerson(ref),
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(text.add),
    );
  }
}

/// Adds a person and, done, opens their sheet: the link is what one is added for.
Future<void> addPerson(WidgetRef ref) async {
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  final added = await dialogs.show<SingboxPanelUser>(const PersonDialog());
  if (added != null) await showPersonSheet(added.id);
}

class _People extends ConsumerWidget {
  const _People();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final colors = Theme.of(context).colorScheme;
    final users = ref.watch(panelUsersNotifierProvider);
    final traffic = {
      for (final item in ref.watch(panelStatusProvider).value?.traffic ?? const <PanelTraffic>[]) item.id: item,
    };
    final people = users.value ?? const <SingboxPanelUser>[];

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (users case AsyncError(:final error))
            ListTile(
              leading: Icon(Icons.error_outline_rounded, color: colors.error),
              title: Text(panelErrorText(error)),
              trailing: IconButton(
                onPressed: () => ref.invalidate(panelUsersNotifierProvider),
                icon: const Icon(Icons.refresh_rounded),
              ),
            )
          else if (!users.hasValue)
            const Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator())
          else if (people.isEmpty)
            _Empty(onAdd: () => addPerson(ref)),
          for (final user in people)
            ListTile(
              contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 4),
              leading: PersonAvatar(name: user.name),
              title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                text.traffic(
                  upload: (traffic[user.id]?.upload.toInt() ?? 0).size(),
                  download: (traffic[user.id]?.download.toInt() ?? 0).size(),
                ),
              ),
              trailing: IconButton.filledTonal(
                tooltip: text.scan,
                onPressed: () => showPersonSheet(user.id),
                icon: const Icon(Icons.qr_code_2_rounded),
              ),
              onTap: () => showPersonSheet(user.id),
            ),
          Divider(height: 1, indent: 16, endIndent: 16, color: colors.outlineVariant),
          // the one password of the sharing port, for devices that need no name
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 20, 0),
            leading: CircleAvatar(
              backgroundColor: colors.surfaceContainerHighest,
              foregroundColor: colors.onSurfaceVariant,
              child: const Icon(Icons.key_rounded, size: 20),
            ),
            title: Text(text.everyone),
            subtitle: Text(text.everyoneHint),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final dialogs = ref.read(dialogNotifierProvider.notifier);
              if (ref.read(ConfigOptions.panelSocks) || await turnSocksOn(ref)) await dialogs.showLanSharingQr();
            },
          ),
        ],
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    Widget face(Color color, Color icon) => CircleAvatar(
      radius: 26,
      backgroundColor: colors.surfaceContainerLow,
      child: CircleAvatar(radius: 23, backgroundColor: color, child: Icon(Icons.person_rounded, color: icon)),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 120,
              height: 52,
              child: Stack(
                children: [
                  Positioned(left: 0, child: face(colors.secondaryContainer, colors.onSecondaryContainer)),
                  Positioned(right: 0, child: face(colors.tertiaryContainer, colors.onTertiaryContainer)),
                  Positioned(left: 34, child: face(colors.primaryContainer, colors.onPrimaryContainer)),
                ],
              ),
            ),
          ),
          const Gap(16),
          Text(text.empty, style: textTheme.titleMedium),
          const Gap(4),
          Text(
            text.emptyHint,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          const Gap(20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.person_add_rounded, size: 20),
            label: Text(text.addPerson),
          ),
        ],
      ),
    );
  }
}

class _Protocols extends ConsumerWidget {
  const _Protocols();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.settings.panel;
    final on = [
      for (final protocol in PanelProtocol.available)
        if (ref.watch(protocol.on)) protocol.label,
    ];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 4),
        leading: const Icon(Icons.shield_outlined),
        title: Text(text.protocols),
        // names in Latin letters keep their order in a right-to-left text
        subtitle: Text(on.isEmpty ? text.protocolsNone : '\u2066${on.join(' · ')}\u2069'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.goNamed('panelProtocols'),
      ),
    );
  }
}
