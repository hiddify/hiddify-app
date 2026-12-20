import 'dart:math';

import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/widget/adaptive_icon.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_widgets.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/proxy/widget/proxy_tile.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProxiesOverviewPage extends HookConsumerWidget with PresLogger {
  const ProxiesOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final proxies = ref.watch(proxiesOverviewNotifierProvider);
    final sortBy = ref.watch(proxiesSortNotifierProvider);
    final filter = ref.watch(proxiesFilterNotifierProvider);
    // the proxies keep top left at rest, under the list: shown at first, then folded or not as the user left them
    final showResting = ref.watch(Preferences.showSleepingProxies);

    // final selectActiveProxyMutation = useMutation(
    //   initialOnFailure: (error) => CustomToast.error(t.presentShortError(error)).show(context),
    // );

    return Scaffold(
      appBar: AppBar(
        title: Text(t.pages.proxies.title),
        actions: [
          const KeepTopAction(),
          IconButton(
            icon: Icon(filter.active ? Icons.filter_alt_rounded : Icons.filter_alt_outlined),
            tooltip: t.pages.proxies.filter.title,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => _FilterDialog(protocols: proxyProtocols(proxies.value?.items ?? const [])),
            ),
          ),
          PopupMenuButton<ProxiesSort>(
            initialValue: sortBy,
            onSelected: ref.read(proxiesSortNotifierProvider.notifier).update,
            icon: const Icon(Icons.import_export_rounded),
            tooltip: t.pages.proxies.sort,
            itemBuilder: (context) {
              return [...ProxiesSort.values.map((e) => PopupMenuItem(value: e, child: Text(e.present(t))))];
            },
          ),
          // "Signal style" (off by default) shows pings as the signal instead of numbers; "Flag
          // shows" opens its own short menu: the server's and the exit's country (the default), or one
          const _ProxiesMenu(),
          const Gap(8),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // the speed of the proxies listed: what it tests and the data it takes show first, and
          // it starts from there
          if (proxies.value case final group?)
            FloatingActionButton.small(
              heroTag: 'upload-test',
              onPressed: () async {
                final count = group.items.where((e) => !e.isGroup && !e.resting).length;
                if (await ref.read(dialogNotifierProvider.notifier).showSpeedTest(count: count)) {
                  await ref.read(proxiesOverviewNotifierProvider.notifier).speedTestAll();
                }
              },
              tooltip: t.pages.proxies.speedTest.title,
              child: const Icon(Icons.speed_rounded),
            ),
          const Gap(12),
          FloatingActionButton(
            // the group shown: the main one, or a routing rule's
            onPressed: () async =>
                await ref.read(proxiesOverviewNotifierProvider.notifier).urlTest(proxies.value?.tag ?? "select"),
            tooltip: t.pages.proxies.testDelay,
            child: const Icon(Icons.bolt_rounded),
          ),
        ],
      ),
      body: proxies.when(
        data: (group) => group != null
            ? LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  // columns wide enough for a proxy's name: two on a usual window, more only when wider
                  final crossAxisCount = PlatformUtils.isMobile && width < 600 ? 1 : max(1, (width / 420).floor());
                  // the proxies in use, then, folded, the ones keep top left at rest
                  final inUse = filter.apply(group.items.where((e) => !e.resting).toList(), selectedTag: group.selected);
                  final resting = filter.apply(group.items.where((e) => e.resting).toList(), selectedTag: group.selected);
                  // a routing rule's group has its own auto groups, "lowest §rule-1§": by their shown name
                  final listed = inUse
                      .where((e) => !(e.isGroup && (e.tagDisplay == lowestGroupTag || e.tagDisplay == balanceGroupTag)))
                      .length;
                  final groups = ref.read(proxiesOverviewNotifierProvider.notifier).groups;
                  Widget grid(List<OutboundInfo> items) => SliverGrid.builder(
                    itemCount: items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisExtent: 72,
                    ),
                    itemBuilder: (context, index) {
                      final proxy = items[index];
                      return ProxyTile(
                        proxy,
                        // a row keeps its own proxy when the list re-sorts, so a pop plays only on arrival
                        key: ValueKey(proxy.tag),
                        selected: group.selected == proxy.tag,
                        // a pick goes through hundreds of proxies, a row or two change every second:
                        // their values change in place, nothing pops or loops
                        quiet: group.keepTopPicking,
                        // selecting one at rest loads it and tests it
                        onTap: () async {
                          await ref.read(proxiesOverviewNotifierProvider.notifier).changeProxy(group.tag, proxy.tag);
                        },
                      );
                    },
                  );
                  // a big profile: how many of its proxies run, and what changes it
                  final keepTop = SliverToBoxAdapter(
                    child: KeepTopFooter(listed: listed, picking: group.keepTopPicking, proxies: group.items),
                  );
                  return CustomScrollView(
                    slivers: [
                      // the main group and, beside it, the group of each routing rule's proxy filter
                      if (groups.length > 1)
                        SliverToBoxAdapter(
                          child: _GroupSwitcher(
                            groups: groups,
                            shown: group.tag,
                            onShow: ref.read(proxiesOverviewNotifierProvider.notifier).showGroup,
                          ),
                        ),
                      if (filter.active && inUse.isEmpty && resting.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(t.pages.proxies.filter.noMatch, textAlign: TextAlign.center),
                          ),
                        ),
                      // under the proxies that run; over the ones still being tested, none of which
                      // is kept yet
                      if (group.keepTopPicking) ...[
                        keepTop,
                        const SliverPadding(padding: EdgeInsets.only(top: 12)),
                        grid(inUse),
                      ] else ...[
                        grid(inUse),
                        keepTop,
                      ],
                      if (resting.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: RestingProxiesHeader(
                            count: resting.length,
                            shown: showResting,
                            onToggle: () => ref.read(Preferences.showSleepingProxies.notifier).update(!showResting),
                          ),
                        ),
                        if (showResting) grid(resting),
                      ],
                      // room for the buttons over the list's end
                      const SliverPadding(padding: EdgeInsets.only(bottom: 140)),
                    ],
                  );
                },
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    ref.watch(serviceRunningProvider) ? t.pages.proxies.empty : t.pages.proxies.connectToSeeProxies,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t.pages.proxies.loadFailed, textAlign: TextAlign.center),
                const Gap(12),
                TextButton(
                  onPressed: () => ref.invalidate(proxiesOverviewNotifierProvider),
                  child: Text(t.connection.tapToRetry),
                ),
              ],
            ),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

/// The items of the proxies page menu.

/// The groups the proxies page shows, one at a time: the main one, and the group of each routing
/// rule's proxy filter, with a word on what such a group is while it is shown.
class _GroupSwitcher extends ConsumerWidget {
  const _GroupSwitcher({required this.groups, required this.shown, required this.onShow});

  final List<OutboundGroup> groups;
  final String shown;
  final Future<void> Function(String tag) onShow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final group in groups)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      avatar: isRuleGroupTag(group.tag)
                          ? const Icon(Icons.alt_route_rounded, size: 18)
                          : isChainProfileGroupTag(group.tag)
                          ? const Icon(Icons.link_rounded, size: 18)
                          : null,
                      label: Text(
                        isRuleGroupTag(group.tag) || isChainProfileGroupTag(group.tag)
                            ? groupTagName(group.tag)
                            : t.pages.proxies.mainGroup,
                      ),
                      selected: group.tag == shown,
                      onSelected: (_) => onShow(group.tag),
                    ),
                  ),
              ],
            ),
          ),
          if (isRuleGroupTag(shown))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                t.pages.proxies.ruleGroupNote(filter: groupTagName(shown)),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

/// The proxies page's menu: the ping's look, forgetting the used marks, and whose country the
/// flag is, in a menu of its own.
class _ProxiesMenu extends ConsumerWidget {
  const _ProxiesMenu();

  static IconData _flagIcon(ProxyFlag flag) => switch (flag) {
    ProxyFlag.bubble => Icons.mode_comment_rounded,
    ProxyFlag.both => Icons.flaky_rounded,
    ProxyFlag.server => Icons.dns_rounded,
    ProxyFlag.exit => Icons.public_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final selectedFlag = ref.watch(proxyFlagNotifierProvider);
    final signal = ref.watch(proxyPingStyleNotifierProvider) == ProxyPingStyle.signal;
    return MenuAnchor(
      menuChildren: [
        // an icon in front and a check behind, as in the flag's menu, not a checkbox: a checkbox
        // is wider than the other items' icons and pushed this item's text out of line with theirs
        MenuItemButton(
          leadingIcon: const Icon(Icons.signal_cellular_alt_rounded),
          trailingIcon: signal ? const Icon(Icons.check_rounded, size: 20) : null,
          onPressed: () => ref.read(proxyPingStyleNotifierProvider.notifier).toggle(),
          child: Semantics(toggled: signal, child: Text(t.pages.proxies.signalStyle)),
        ),
        // the marks of the proxies picked before (the history icon) go, of every profile.
        // Only while connected: the core that runs the proxies keeps the marks, and with
        // none running the call reached no core (mobile) or one that keeps other marks
        // (the VPN service of a desktop), so the marks were back at the next connect
        MenuItemButton(
          leadingIcon: const Icon(Icons.history_toggle_off_rounded),
          onPressed: ref.watch(serviceRunningProvider)
              ? () => ref.read(proxiesOverviewNotifierProvider.notifier).clearUsedMarks()
              : null,
          child: Text(t.pages.proxies.clearUsedMarks),
        ),
        const Divider(height: 1),
        SubmenuButton(
          leadingIcon: Icon(_flagIcon(selectedFlag)),
          menuChildren: [
            for (final flag in ProxyFlag.values)
              MenuItemButton(
                leadingIcon: Icon(_flagIcon(flag)),
                trailingIcon: flag == selectedFlag ? const Icon(Icons.check_rounded, size: 20) : null,
                onPressed: () => ref.read(proxyFlagNotifierProvider.notifier).update(flag),
                child: Semantics(selected: flag == selectedFlag, child: Text(flag.present(t))),
              ),
          ],
          child: Text(t.pages.proxies.flag.title),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        icon: Icon(AdaptiveIcon(context).more),
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// The proxies page's filter: the highest ping shown, one protocol or REALITY only, and hiding the
/// insecure and the invalid proxies. Each change applies at once and is kept.
class _FilterDialog extends ConsumerWidget {
  const _FilterDialog({required this.protocols});

  /// The protocols of the proxies the page lists, to pick one from.
  final List<String> protocols;

  static const _pings = [100, 200, 300, 500, 1000];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final filter = ref.watch(proxiesFilterNotifierProvider);
    final notifier = ref.read(proxiesFilterNotifierProvider.notifier);
    // the one chosen stays offered even when no proxy of it is listed now
    final shownProtocols = [...protocols, if (filter.protocol.isNotEmpty && !protocols.contains(filter.protocol)) filter.protocol];
    final title = Theme.of(context).textTheme.titleSmall;
    return AlertDialog(
      title: Text(t.pages.proxies.filter.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.pages.proxies.filter.maxPing, style: title),
            const Gap(8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text(t.pages.proxies.filter.any),
                  selected: filter.maxPing == 0,
                  onSelected: (_) => notifier.update(filter.copyWith(maxPing: 0)),
                ),
                for (final ping in _pings)
                  ChoiceChip(
                    label: Text('≤ $ping'),
                    selected: filter.maxPing == ping,
                    onSelected: (_) => notifier.update(filter.copyWith(maxPing: ping)),
                  ),
              ],
            ),
            const Gap(16),
            Text(t.pages.proxies.filter.protocol, style: title),
            const Gap(8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text(t.pages.proxies.filter.any),
                  selected: filter.protocol.isEmpty,
                  onSelected: (_) => notifier.update(filter.copyWith(protocol: '')),
                ),
                for (final protocol in shownProtocols)
                  ChoiceChip(
                    label: Text(protocol),
                    selected: filter.protocol == protocol,
                    onSelected: (_) => notifier.update(filter.copyWith(protocol: protocol)),
                  ),
              ],
            ),
            const Gap(16),
            Text(t.pages.proxies.filter.hide, style: title),
            const Gap(8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilterChip(
                  avatar: const Icon(Icons.lock_open_rounded, size: 18),
                  label: Text(t.pages.proxies.filter.insecure),
                  selected: filter.hideInsecure,
                  onSelected: (v) => notifier.update(filter.copyWith(hideInsecure: v)),
                ),
                FilterChip(
                  avatar: const Icon(Icons.error_outline_rounded, size: 18),
                  label: Text(t.pages.proxies.filter.invalid),
                  selected: filter.hideInvalid,
                  onSelected: (v) => notifier.update(filter.copyWith(hideInvalid: v)),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: filter.active ? notifier.clear : null, child: Text(t.pages.proxies.filter.clear)),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}
