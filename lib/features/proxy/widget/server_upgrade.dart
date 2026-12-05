import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A compatibility path the core keeps for servers that have not caught up with a client update
/// (hiddify-sing-box hiddify/sunset) shows here once its warning has started: the core sends
/// only those. The path is off from [ServerUpgrade.removeAt], and the server stops working
/// unless it is upgraded.
extension OutboundInfoServerUpgrade on OutboundInfo {
  bool get needsServerUpgrade => needsUpgrade.isNotEmpty;
}

/// The compatibility paths that the proxies in use take, each once: those of the core's main list
/// (each group's pick, and the chain's hop). Empty when the service does not run.
List<ServerUpgrade> serverUpgradesOf(OutboundGroupList list) {
  final byId = <String, ServerUpgrade>{};
  for (final item in [for (final group in list.items) ...group.items, if (list.hasChainHop()) list.chainHop]) {
    for (final upgrade in item.needsUpgrade) {
      byId.putIfAbsent(upgrade.id, () => upgrade);
    }
  }
  return byId.values.toList();
}

/// The compatibility paths that the active profile's proxies in use take: the profile card warns
/// that a server of the profile needs an upgrade.
final activeServerUpgradesProvider = Provider.autoDispose<List<ServerUpgrade>>((ref) {
  final list = ref.watch(mainOutboundsNotifierProvider).value;
  return list == null ? const [] : serverUpgradesOf(list);
});

/// What [upgrade] means for the server, in the user's words.
String serverUpgradeText(Translations t, ServerUpgrade upgrade) {
  final s = t.pages.proxies.serverUpgrade;
  final date = DateFormat.yMMMd().format(upgrade.removeAt.toDateTime(toLocal: true));
  return switch (upgrade.id) {
    'reality_classical_key_share' => s.realityClassicalKeyShare(date: date),
    _ => s.unknown(id: upgrade.id, date: date),
  };
}

Color _warningColor(BuildContext context) => Theme.of(context).colorScheme.tertiary;

/// The "Server needs an update" mark of a proxy row; a tap on it says why.
class ServerUpgradeBadge extends ConsumerWidget {
  const ServerUpgradeBadge(this.proxy, {super.key, this.faded = false});

  final OutboundInfo proxy;
  final bool faded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final color = _warningColor(context).withValues(alpha: faded ? .5 : 1);
    return Semantics(
      button: true,
      label: t.pages.proxies.serverUpgrade.title,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => showServerUpgradeNote(context, proxy.needsUpgrade),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 6, top: 2, bottom: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.update_rounded, size: 14, color: color),
              const Gap(3),
              Text(
                t.pages.proxies.serverUpgrade.badge,
                maxLines: 1,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mark of the active profile card when a server it uses needs an upgrade; a tap says why.
class ProfileServerUpgradeIcon extends ConsumerWidget {
  const ProfileServerUpgradeIcon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upgrades = ref.watch(activeServerUpgradesProvider);
    if (upgrades.isEmpty) return const SizedBox.shrink();
    final t = ref.watch(translationsProvider).requireValue;
    return IconButton(
      tooltip: t.pages.proxies.serverUpgrade.profile,
      visualDensity: VisualDensity.compact,
      icon: Icon(Icons.update_rounded, color: _warningColor(context)),
      onPressed: () => showServerUpgradeNote(context, upgrades),
    );
  }
}

/// A dialog that says why the server needs an upgrade.
Future<void> showServerUpgradeNote(BuildContext context, List<ServerUpgrade> upgrades) => showDialog<void>(
  context: context,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final t = ref.watch(translationsProvider).requireValue;
      return AlertDialog(
        icon: Icon(Icons.update_rounded, color: _warningColor(context)),
        title: Text(t.pages.proxies.serverUpgrade.title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(child: ServerUpgradeNote(upgrades, framed: false)),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.close))],
      );
    },
  ),
);

/// Why the server needs an upgrade and what to do; [framed] puts it in a box, as the proxy's
/// details show it.
class ServerUpgradeNote extends ConsumerWidget {
  const ServerUpgradeNote(this.upgrades, {super.key, this.framed = true});

  final List<ServerUpgrade> upgrades;
  final bool framed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final textColor = framed ? s.onTertiaryContainer : null;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (framed) ...[
          Row(
            children: [
              Icon(Icons.update_rounded, size: 18, color: textColor),
              const Gap(8),
              Expanded(
                child: Text(
                  t.pages.proxies.serverUpgrade.title,
                  style: theme.textTheme.labelLarge?.copyWith(color: textColor),
                ),
              ),
            ],
          ),
          const Gap(8),
        ],
        for (final upgrade in upgrades) ...[
          Text(serverUpgradeText(t, upgrade), style: theme.textTheme.bodyMedium?.copyWith(color: textColor)),
          const Gap(8),
        ],
        Text(
          t.pages.proxies.serverUpgrade.advice,
          style: theme.textTheme.bodySmall?.copyWith(color: textColor ?? s.onSurfaceVariant),
        ),
      ],
    );
    if (!framed) return body;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: s.tertiaryContainer.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: body),
    );
  }
}
