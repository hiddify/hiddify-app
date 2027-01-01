import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/widget/shimmer_skeleton.dart';
import 'package:hiddify/features/app_based_routing/data/auto_selection_repository.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/model/pkg_flag.dart';
import 'package:hiddify/features/app_based_routing/overview/app_based_routing_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/auto_selection_notifier.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/route_rules/widget/rule_tile.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class RoutingOptionsPage extends HookConsumerWidget {
  const RoutingOptionsPage({super.key, required this.routeRule});

  // Import route rule from deep link
  final String? routeRule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final rules = ref.watch(rulesNotifierProvider);

    useMemoized(() {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (routeRule != null && context.mounted) {
          await ref.read(rulesNotifierProvider.notifier).importRulesFromDeepLink(routeRule!);
        }
      });
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(t.pages.settings.routing.title),
        actions: [
          const _RegionChip(),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert_rounded),
            itemBuilder: (_) {
              final notifier = ref.read(rulesNotifierProvider.notifier);
              final options = t.pages.settings.routing.routeRule.options;
              return <PopupMenuEntry>[
                // which rule a site matches, tested on the connections page (#3079)
                PopupMenuItem(
                  onTap: () => context.goNamed('routeTest'),
                  child: Text(t.pages.connections.testRoute),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(onTap: notifier.importRulesFromClipboard, child: Text(options.import.clipboard)),
                PopupMenuItem(onTap: notifier.importRulesFromJsonFile, child: Text(options.import.file)),
                const PopupMenuDivider(),
                PopupMenuItem(onTap: notifier.exportJsonToClipboard, child: Text(options.export.clipboard)),
                PopupMenuItem(onTap: notifier.saveRulesAsJsonFile, child: Text(options.export.file)),
                const PopupMenuDivider(),
                // the app's own files on GitHub (free profiles, app lists, updates) come through it when
                // neither GitHub nor jsDelivr answers; rule sets never use it. A rare setting: it lives
                // in this menu, not on the page
                PopupMenuItem(onTap: () => _editGithubProxy(ref), child: Text(t.pages.settings.routing.githubProxy)),
                const PopupMenuDivider(),
                PopupMenuItem(onTap: notifier.resetRules, child: Text(options.reset)),
              ];
            },
          ),
          const Gap(8),
        ],
      ),
      // the built-in rules are always there, so the list is never empty
      body: ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 56 + 16 + 16),
        buildDefaultDragHandles: false,
        header: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // native, so it applies before every rule
            if (PlatformUtils.isAndroid) const _AppBasedRoutingSection(),
            const _PinnedOptions(),
          ],
        ),
        // after the last rule, as it takes what no rule matched (#2979)
        footer: const _DefaultOutboundOption(),
        onReorderItem: ref.read(rulesNotifierProvider.notifier).reorder,
        itemBuilder: (context, index) => RuleTile(key: Key('$index'), index: index, rule: rules[index]),
        itemCount: rules.length,
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: t.pages.settings.routing.routeRule.add,
        onPressed: () => context.goNamed('rule', pathParameters: {'orderId': 'new'}),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

Future<void> _editGithubProxy(WidgetRef ref) async {
  final t = ref.read(translationsProvider).requireValue;
  final preferences = ref.read(ConfigOptions.githubProxy.notifier);
  final input = await ref
      .read(dialogNotifierProvider.notifier)
      .showSettingInput(
        title: t.pages.settings.routing.githubProxy,
        initialValue: ref.read(ConfigOptions.githubProxy),
        validator: isGithubProxy,
        onReset: preferences.reset,
        mapTo: (input) => input.trim(),
        possibleValues: preferences.possibleValues,
      );
  if (input != null) await preferences.update(input);
}

/// The region decides the region rule and auto selection, so it stays in sight; the flag shows which one.
class _RegionChip extends ConsumerWidget {
  const _RegionChip();

  static const _radius = BorderRadius.all(Radius.circular(8));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final region = ref.watch(ConfigOptions.region);
    final colorScheme = theme.colorScheme;
    // a popup menu, so back closes it and not the page
    return PopupMenuButton<Region>(
      tooltip: region.presentName(t),
      position: PopupMenuPosition.under,
      borderRadius: _radius,
      onSelected: ref.read(ConfigOptions.region.notifier).update,
      itemBuilder: (_) => [
        for (final option in Region.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                _RegionFlag(option),
                const Gap(12),
                Expanded(child: Text(option.presentName(t))),
                if (option == region) const Icon(Icons.check_rounded),
              ],
            ),
          ),
      ],
      child: Container(
        height: 32,
        decoration: BoxDecoration(
          border: Border.all(color: colorScheme.outline),
          borderRadius: _radius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // as tall as the chip: its outer corners follow the line's, its inner ones meet the word
            _RegionFlag(
              region,
              size: 30,
              borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(7)),
            ),
            const Gap(8),
            Text(
              t.pages.settings.routing.region,
              style: theme.textTheme.labelLarge?.copyWith(color: colorScheme.onSurface),
            ),
            Icon(Icons.arrow_drop_down_rounded, size: 20, color: colorScheme.onSurfaceVariant),
            const Gap(4),
          ],
        ),
      ),
    );
  }
}

/// Square, like the other flags in the app; Other has a gray tile with a globe in the same shape.
class _RegionFlag extends StatelessWidget {
  const _RegionFlag(this.region, {this.size = 24, this.borderRadius = const BorderRadius.all(Radius.circular(6))});

  final Region region;
  final double size;
  final BorderRadiusGeometry borderRadius;

  @override
  Widget build(BuildContext context) {
    if (region == Region.other) {
      final colorScheme = Theme.of(context).colorScheme;
      return Container(
        width: size,
        height: size,
        // a tint of the text color, so it shows on any background
        decoration: BoxDecoration(color: colorScheme.onSurface.withValues(alpha: 0.1), borderRadius: borderRadius),
        child: Icon(Icons.public_rounded, size: size * 2 / 3, color: colorScheme.onSurfaceVariant),
      );
    }
    return countryFlag(
      region.name,
      size: size,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
    );
  }
}

/// App-based routing works through the Android VPN app list, so it sits above the rules and can't be moved.
class _AppBasedRoutingSection extends ConsumerWidget {
  const _AppBasedRoutingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final appBasedRouting = t.pages.settings.routing.appBasedRouting;
    final mode = ref.watch(Preferences.perAppProxyModeInUse);
    final region = ref.watch(ConfigOptions.region);
    final service = ref.read(appBasedRoutingProvider.notifier);
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // both modes sit under the name, the other one a tap away; only the switch turns it off
          ListTile(
            title: Text(appBasedRouting.title),
            subtitle: mode == null
                ? null
                // the pills start where the title starts, a little below it
                : Transform.translate(
                    offset: const Offset(0, 2),
                    child: Wrap(
                      spacing: 4,
                      children: [
                        for (final option in const [AppProxyMode.exclude, AppProxyMode.include])
                          _ModeOption(
                            label: option.present(t),
                            selected: option == mode,
                            onTap: () => service.changeMode(option),
                          ),
                      ],
                    ),
                  ),
            onTap: mode == null ? () => service.setEnabled(true) : null,
            trailing: Switch(value: mode != null, onChanged: service.setEnabled),
          ),
          if (mode != null) ...[
            _AppListRow(mode: mode),
            if (region != Region.other) ...[
              const Divider(height: 1, indent: 16, endIndent: 16),
              _AutoSelection(region: region),
            ],
          ],
          const Divider(height: 3, thickness: 3),
        ],
      ),
    );
  }
}

/// A mode under the section's name: the current one sits in a tinted pill, the other is a tap away.
class _ModeOption extends StatelessWidget {
  const _ModeOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const radius = BorderRadius.all(Radius.circular(12));
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: selected ? null : onTap,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: selected ? BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: radius) : null,
          child: Text(
            label,
            style: TextStyle(color: selected ? colorScheme.onSecondaryContainer : colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _AppListRow extends ConsumerWidget {
  const _AppListRow({required this.mode});

  final AppProxyMode mode;

  static const _maxLogos = 10;
  static const _loadingLogo = ClipOval(child: ShimmerSkeleton(width: 24, height: 24));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final appBasedRouting = t.pages.settings.routing.appBasedRouting;
    final flags = ref.watch(appListProvider(mode)).value;
    // the text sits close to the logos and is smaller than a list title; the row is 48 dp, like auto selection
    ListTile row({required Widget leading, required Widget title}) => ListTile(
      minTileHeight: 48,
      horizontalTitleGap: 8,
      titleTextStyle: theme.textTheme.bodyMedium,
      leading: leading,
      title: title,
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.goNamed('appList'),
    );

    // placeholders until the list loads, at the loaded row's height, so nothing jumps
    if (flags == null) {
      return row(
        leading: _LogoStack(children: List.filled(3, _loadingLogo)),
        title: const Align(alignment: AlignmentDirectional.centerStart, child: ShimmerSkeleton(width: 56, height: 14)),
      );
    }
    bool active(int flag) => !PkgFlag.forceDeselection.check(flag);
    // your own picks get a logo first
    final apps = [
      for (final entry in flags.entries)
        if (active(entry.value) && PkgFlag.userSelection.check(entry.value)) entry.key,
      for (final entry in flags.entries)
        if (active(entry.value) && !PkgFlag.userSelection.check(entry.value)) entry.key,
    ];
    if (apps.isEmpty) {
      final color = theme.colorScheme.primary;
      return row(
        // an empty slot the size of a logo
        leading: _LogoStack(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 1.5),
              ),
              child: Icon(Icons.add_rounded, size: 16, color: color),
            ),
          ],
        ),
        title: Text(appBasedRouting.chooseApps, style: TextStyle(color: color)),
      );
    }
    final logoApps = apps.take(_maxLogos).toList();
    // decoded at the screen's density, so the logos stay sharp
    final logoPx = (24 * MediaQuery.devicePixelRatioOf(context)).round();
    return row(
      // each logo fills its place when it loads; the text is final already
      leading: _LogoStack(
        children: [
          for (final pkg in logoApps)
            switch (ref.watch(appLogoProvider(pkg))) {
              AsyncData(value: final icon?) => ClipOval(
                child: Image.memory(icon, width: 24, height: 24, cacheWidth: logoPx, cacheHeight: logoPx),
              ),
              AsyncLoading() => _loadingLogo,
              _ => const Icon(Icons.android_rounded),
            },
        ],
      ),
      // the logos stand for the first apps, so the text counts only the rest
      title: Text(
        apps.length > logoApps.length
            ? appBasedRouting.moreApps(n: apps.length - logoApps.length)
            : appBasedRouting.apps(n: apps.length),
      ),
    );
  }
}

/// App logos laid over each other, each in a ring of the page color so it stays clear.
class _LogoStack extends StatelessWidget {
  const _LogoStack({required this.children});

  final List<Widget> children;

  // a 24 dp logo in a 2 dp ring
  static const _size = 28.0;
  static const _step = 16.0;

  @override
  Widget build(BuildContext context) {
    final ring = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      width: _size + (children.length - 1) * _step,
      height: _size,
      child: Stack(
        children: [
          for (final (index, child) in children.indexed)
            PositionedDirectional(
              start: index * _step,
              child: Container(
                width: _size,
                height: _size,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                child: child,
              ),
            ),
        ],
      ),
    );
  }
}

class _AutoSelection extends ConsumerWidget {
  const _AutoSelection({required this.region});

  final Region region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final autoSelection = t.pages.settings.routing.appBasedRouting.autoSelection;
    final theme = Theme.of(context);
    final service = ref.read(appBasedRoutingProvider.notifier);
    final loading = ref.watch(autoSelectionLoadingProvider);
    final isOn = ref.watch(Preferences.autoAppsSelectionRegion) != null;
    final lastUpdate = ref.watch(Preferences.autoAppsSelectionLastUpdate);
    final issue = ref.watch(autoSelectionIssueProvider);

    final Widget? status = switch (issue) {
      AutoSelectionResult.notFound => _AutoSelectionIssue(
        icon: Icons.cloud_off_rounded,
        text: autoSelection.noList,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      AutoSelectionResult.failure => _AutoSelectionIssue(
        icon: Icons.error_outline_rounded,
        text: autoSelection.loadFailed,
        color: theme.colorScheme.error,
      ),
      AutoSelectionResult.unreachable => _AutoSelectionIssue(
        icon: Icons.error_outline_rounded,
        text: t.errors.githubUnreachable,
        color: theme.colorScheme.error,
      ),
      _ when isOn && lastUpdate != null => Text(
        // in hours, since the day a clock change falls in has 23 or 25 of them
        autoSelection.updated(
          n: (DateUtils.dateOnly(DateTime.now()).difference(DateUtils.dateOnly(lastUpdate)).inHours / 24).round(),
        ),
      ),
      _ => null,
    };

    // the switch already spaces the row, so the status is its subtitle and refresh sits beside it;
    // smaller text and padding keep the row 48 dp with or without the status, so turning it on moves nothing
    return ListTile(
      minTileHeight: 48,
      minVerticalPadding: 6,
      titleTextStyle: theme.textTheme.bodyMedium,
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      title: Text(autoSelection.title(region: region.presentName(t))),
      subtitle: status,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isOn)
            IconButton(
              tooltip: autoSelection.performNow,
              onPressed: loading ? null : service.updateAutoSelection,
              icon: const Icon(Icons.sync_rounded),
            ),
          // the bar takes the switch's place and keeps its space, so nothing moves
          Stack(
            alignment: Alignment.center,
            children: [
              Visibility(
                visible: !loading,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Switch(value: isOn, onChanged: service.setAutoSelection),
              ),
              if (loading)
                const SizedBox(
                  width: 52,
                  child: LinearProgressIndicator(borderRadius: BorderRadius.all(Radius.circular(2))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AutoSelectionIssue extends StatelessWidget {
  const _AutoSelectionIssue({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const Gap(4),
        Flexible(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
    );
  }
}

/// Options for every rule, so they head the rules and can't be moved.
/// The kill switch page's push switch, here too, as it is a routing choice (hiddify-app #3011).
class _ApplePushOption extends ConsumerWidget {
  const _ApplePushOption();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.killSwitch;
    final killSwitch = ref.watch(ConfigOptions.killSwitch);
    final applePush = ref.watch(ConfigOptions.killSwitchApplePush);
    return SwitchListTile.adaptive(
      title: Text(k.applePush),
      subtitle: Text(killSwitch ? k.applePushSubtitle : '${k.applePushSubtitle} ${k.applePushTurnsOn}'),
      value: killSwitch && applePush,
      // the container's: the page may be gone by the time the user answers the kill switch warning
      onChanged: (value) => setKillSwitchApplePush(ProviderScope.containerOf(context, listen: false).read, value),
    );
  }
}

class _PinnedOptions extends ConsumerWidget {
  const _PinnedOptions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final routing = t.pages.settings.routing;
    const divider = Divider(height: 1, indent: 16, endIndent: 16);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // the goal and the test interval are on their own page (#2522)
        ListTile(
          title: Text(t.pages.settings.autoSelect.title),
          subtitle: Text(ref.watch(ConfigOptions.defaultProxy).present(t)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.goNamed('autoSelect'),
        ),
        divider,
        SwitchListTile.adaptive(
          title: Text(routing.resolveDestination),
          subtitle: Text(routing.resolveDestinationHint),
          value: ref.watch(ConfigOptions.resolveDestination),
          onChanged: ref.read(ConfigOptions.resolveDestination.notifier).update,
        ),
        divider,
        _MenuOption(
          title: routing.ipv6Route,
          helpTitle: routing.ipv6RouteHelpTitle,
          help: routing.ipv6RouteHelp,
          selected: ref.watch(ConfigOptions.ipv6Mode),
          choices: IPv6Mode.values,
          present: (value) => value.present(t),
          onSelected: ref.read(ConfigOptions.ipv6Mode.notifier).update,
          describe: (value) => value.describe(t),
          // turning IPv6 on is the one choice that can break sites: say why first
          confirm: (context, value) async {
            if (value == IPv6Mode.ipv4Only || ref.read(ConfigOptions.ipv6Mode) != IPv6Mode.ipv4Only) return true;
            final turnOn = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(routing.ipv6RouteTurnOnTitle),
                content: SingleChildScrollView(child: Text(routing.ipv6RouteHelp)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                  ),
                  FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(routing.ipv6RouteTurnOn)),
                ],
              ),
            );
            return turnOn ?? false;
          },
        ),
        divider,
        SwitchListTile.adaptive(
          title: Text(routing.combineNetworks),
          subtitle: Text(routing.combineNetworksHint),
          value: ref.watch(ConfigOptions.combineNetworks),
          onChanged: ref.read(ConfigOptions.combineNetworks.notifier).update,
        ),
        divider,
        SwitchListTile.adaptive(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(routing.blockQuic)),
              _HelpButton(title: routing.blockQuic, help: routing.blockQuicHelp),
            ],
          ),
          subtitle: Text(routing.blockQuicHint),
          value: ref.watch(ConfigOptions.blockQuic),
          onChanged: ref.read(ConfigOptions.blockQuic.notifier).update,
        ),
        divider,
        SwitchListTile.adaptive(
          title: Text(routing.strictProxyFilter),
          subtitle: Text(routing.strictProxyFilterHint),
          value: ref.watch(ConfigOptions.strictProxyFilter),
          onChanged: ref.read(ConfigOptions.strictProxyFilter.notifier).update,
        ),
        if (PlatformUtils.isIOS) ...[divider, const _ApplePushOption()],
        if (PlatformUtils.isAndroid) ...[
          divider,
          _MenuOption(
            title: routing.unownedTun,
            helpTitle: routing.unownedTun,
            help: routing.unownedTunHelp,
            selected: ref.watch(ConfigOptions.unownedTun),
            choices: UnownedTun.values,
            present: (value) => value.present(t),
            onSelected: ref.read(ConfigOptions.unownedTun.notifier).update,
            describe: (value) => value.describe(t),
          ),
        ],
        const Divider(height: 3, thickness: 3),
      ],
    );
  }
}

/// Where the traffic no rule matches goes: the proxy, direct so only the rules' traffic uses it, or blocked.
class _DefaultOutboundOption extends ConsumerWidget {
  const _DefaultOutboundOption();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final routing = t.pages.settings.routing;
    final selected = ref.watch(ConfigOptions.defaultOutbound);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 3, thickness: 3),
        _MenuOption(
          title: routing.defaultOutbound,
          helpTitle: routing.defaultOutbound,
          help: routing.defaultOutboundHelp,
          selected: selected,
          subtitle: selected.describe(t),
          choices: DefaultOutbound.values,
          present: (value) => value.present(t),
          onSelected: ref.read(ConfigOptions.defaultOutbound.notifier).update,
        ),
      ],
    );
  }
}

/// A choice on one line: the value sits at the end, and its menu opens there.
class _MenuOption<T> extends HookWidget {
  const _MenuOption({
    required this.title,
    required this.selected,
    required this.choices,
    required this.present,
    required this.onSelected,
    this.describe,
    this.subtitle,
    this.helpTitle,
    this.help,
    this.confirm,
  });

  final String title;

  /// One short line under the title, shown whenever the picked choice's description is not.
  final String? subtitle;

  /// The longer story, behind a small info button next to the title.
  final String? helpTitle;
  final String? help;

  /// Asked before a pick is applied; false leaves the setting as it was.
  final Future<bool> Function(BuildContext context, T value)? confirm;
  final T selected;
  final List<T> choices;
  final String Function(T value) present;
  final ValueChanged<T> onSelected;
  final String Function(T value)? describe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final menu = useMemoized(GlobalKey<PopupMenuButtonState<T>>.new);
    // the description shows for a few seconds after a pick; a new pick restarts the count
    final picked = useState(false);
    useEffect(() {
      if (!picked.value) return null;
      final hide = Timer(const Duration(seconds: 8), () => picked.value = false);
      return hide.cancel;
    }, [picked.value, selected]);
    return ListTile(
      title: help == null
          ? Text(title)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title),
                IconButton(
                  icon: Icon(Icons.info_outline_rounded, size: 18, color: color),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: helpTitle,
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: helpTitle != null ? Text(helpTitle!) : null,
                      content: SingleChildScrollView(child: Text(help!)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(MaterialLocalizations.of(context).okButtonLabel),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      subtitle: describe != null && picked.value
          ? Text(describe!(selected))
          : subtitle != null
          ? Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: color))
          : null,
      // the row takes the tap, so all of it ripples
      onTap: () => menu.currentState?.showButtonMenu(),
      trailing: IgnorePointer(
        // a popup menu, so back closes it and not the page
        child: PopupMenuButton<T>(
          key: menu,
          position: PopupMenuPosition.under,
          onSelected: (value) async {
            if (confirm != null && !await confirm!(context, value)) return;
            if (!context.mounted) return;
            picked.value = true;
            onSelected(value);
          },
          itemBuilder: (_) => [
            for (final choice in choices)
              PopupMenuItem(
                value: choice,
                child: Row(
                  children: [
                    Expanded(child: Text(present(choice))),
                    if (choice == selected) const Icon(Icons.check_rounded),
                  ],
                ),
              ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(present(selected), style: theme.textTheme.bodyMedium?.copyWith(color: color)),
              Icon(Icons.arrow_drop_down_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small info button next to a title, with the longer story in a dialog.
class _HelpButton extends StatelessWidget {
  const _HelpButton({required this.title, required this.help});

  final String title;
  final String help;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.info_outline_rounded, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      tooltip: title,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(help)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
