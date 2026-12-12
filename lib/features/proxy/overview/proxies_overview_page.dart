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
import 'package:hiddify/gen/fonts.gen.dart';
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
          // shows" picks whose country the flag is: the server's and the exit's (the default), or one
          PopupMenuButton<Object>(
            onSelected: (value) async {
              switch (value) {
                case _ProxiesMenuItem.signalStyle:
                  await ref.read(proxyPingStyleNotifierProvider.notifier).toggle();
                case _ProxiesMenuItem.clearUsedMarks:
                  await ref.read(proxiesOverviewNotifierProvider.notifier).clearUsedMarks();
                case final ProxyFlag flag:
                  await ref.read(proxyFlagNotifierProvider.notifier).update(flag);
              }
            },
            icon: Icon(AdaptiveIcon(context).more),
            tooltip: MaterialLocalizations.of(context).showMenuTooltip,
            itemBuilder: (context) => [
              // a null value would close the menu as cancelled
              PopupMenuItem<Object>(
                value: _ProxiesMenuItem.signalStyle,
                child: Row(
                  children: [
                    Checkbox(
                      value: ref.read(proxyPingStyleNotifierProvider) == ProxyPingStyle.signal,
                      // a tap on the box itself does what a tap on the item does
                      onChanged: (_) => Navigator.pop(context, _ProxiesMenuItem.signalStyle),
                    ),
                    const Gap(8),
                    Text(t.pages.proxies.signalStyle),
                  ],
                ),
              ),
              // the marks of the proxies picked before (the history icon) go, of every profile.
              // Only while connected: the core that runs the proxies keeps the marks, and with
              // none running the call reached no core (mobile) or one that keeps other marks
              // (the VPN service of a desktop), so the marks were back at the next connect
              PopupMenuItem<Object>(
                value: _ProxiesMenuItem.clearUsedMarks,
                enabled: ref.read(serviceRunningProvider),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.history_toggle_off_rounded),
                    ),
                    const Gap(8),
                    Text(t.pages.proxies.clearUsedMarks),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<Object>(
                enabled: false,
                child: Text(t.pages.proxies.flag.title, style: Theme.of(context).textTheme.labelMedium),
              ),
              for (final flag in ProxyFlag.values)
                PopupMenuItem<Object>(
                  value: flag,
                  child: Semantics(
                    selected: ref.read(proxyFlagNotifierProvider) == flag,
                    child: Row(
                      children: [
                        SizedBox.square(
                          dimension: 40,
                          child: ref.read(proxyFlagNotifierProvider) == flag
                              ? const Icon(Icons.check_rounded, size: 20)
                              : null,
                        ),
                        const Gap(8),
                        Text(flag.present(t)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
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
              child: const Icon(Icons.speed_rounded, size: 26),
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
                  final inUse = group.items.where((e) => !e.resting).toList();
                  final resting = group.items.where((e) => e.resting).toList();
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
enum _ProxiesMenuItem { signalStyle, clearUsedMarks }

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
                      avatar: isRuleGroupTag(group.tag) ? const Icon(Icons.alt_route_rounded, size: 18) : null,
                      label: Text(
                        isRuleGroupTag(group.tag) ? groupTagName(group.tag) : t.pages.proxies.mainGroup,
                        style: TextStyle(fontFamily: PlatformUtils.isWindows ? FontFamily.emoji : null),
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
