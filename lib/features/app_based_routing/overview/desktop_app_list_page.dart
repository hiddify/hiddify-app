import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_contribution.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_share_bar.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_list_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_sheet.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// App-based routing's list on Windows, macOS and Linux: Hiddify's list, the installed apps it lacks and the user's
/// own apps, picked whole or program by program.
class DesktopAppListPage extends HookConsumerWidget {
  const DesktopAppListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final localizations = MaterialLocalizations.of(context);
    final mode = ref.watch(Preferences.perAppProxyMode);
    final apps = ref.watch(desktopAppListProvider(mode));
    final notifier = ref.read(desktopAppListProvider(mode).notifier);

    final searching = useState(false);
    final query = useState('');
    final filter = useState<DesktopAppFilter>(const AllApps());

    // what is installed may have changed since the last look
    useEffect(() {
      Future.microtask(() => ref.invalidate(installedDesktopAppsProvider));
      return null;
    }, const []);

    final all = apps.value ?? const <DesktopAppEntry>[];
    // as on Android, the order holds while the user ticks, so a picked row doesn't vanish from under the pointer; the
    // list is sorted again when the page opens again or the filter or the search changes. An app added meanwhile (New
    // app) goes to the top, where the picked apps start.
    final order = useRef(<String>[]);
    final sortedFor = useRef<(DesktopAppFilter, String)?>(null);
    final matching = searchDesktopApps(all.where(filter.value.matches), query.value).map((a) => a.id).toList();
    if (sortedFor.value != (filter.value, query.value) || order.value.isEmpty) {
      order.value = matching;
      if (all.isNotEmpty) sortedFor.value = (filter.value, query.value);
    } else {
      final known = order.value.toSet();
      final now = matching.toSet();
      order.value = [
        for (final id in matching)
          if (!known.contains(id)) id,
        for (final id in order.value)
          if (now.contains(id)) id,
      ];
    }
    final byId = {for (final a in all) a.id: a};
    final shown = [for (final id in order.value) ?byId[id]];

    final tagBar = PreferredSize(
      preferredSize: const Size.fromHeight(48),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _TagFilter(apps: all, filter: filter.value, onChanged: (f) => filter.value = f),
        ),
      ),
    );

    Widget body() {
      if (apps.hasError && !apps.hasValue) {
        return _Message(
          icon: Icons.error_outline_rounded,
          title: desktop.scanFailed,
          text: apps.error.toString(),
          action: FilledButton.tonal(
            onPressed: () => ref.invalidate(installedDesktopAppsProvider),
            child: Text(desktop.tryAgain),
          ),
        );
      }
      if (!apps.hasValue) return const Center(child: CircularProgressIndicator());
      if (shown.isEmpty && query.value.trim().isNotEmpty) {
        return _Message(
          icon: Icons.search_off_rounded,
          title: desktop.noMatch(query: query.value.trim()),
          text: desktop.noMatchHint,
          action: FilledButton.tonalIcon(
            onPressed: () => startNewDesktopApp(ref, mode),
            icon: const Icon(Icons.add_rounded),
            label: Text(desktop.newApp),
          ),
        );
      }
      // iOS routes apps differently, said once above the list
      final note = currentDesktopPlatform == DesktopPlatform.ios ? 1 : 0;
      Widget tile(DesktopAppEntry app) => DesktopAppTile(
        key: ValueKey(app.id),
        app: app,
        onTap: () => ref
            .read(bottomSheetsNotifierProvider.notifier)
            .showDesktopApp(mode: mode, draft: DesktopAppDraft.of(app), app: app),
        onPick: () => notifier.togglePick(app),
      );
      // wide screens: cards side by side, one column per 420 wide, as the proxies page does; a card that opens its
      // programs grows only its own row
      return LayoutBuilder(
        builder: (context, box) {
          final columns = PlatformUtils.isMobile && box.maxWidth < 600 ? 1 : max(1, (box.maxWidth / 420).floor());
          if (columns == 1) {
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: shown.length + note,
              itemBuilder: (context, i) => i < note ? const _IosNote() : tile(shown[i - note]),
            );
          }
          final rows = (shown.length / columns).ceil();
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
            itemCount: rows + note,
            itemBuilder: (context, i) {
              if (i < note) return const _IosNote();
              final start = (i - note) * columns;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var c = 0; c < columns; c++)
                    Expanded(
                      child: start + c < shown.length
                          ? Card.outlined(
                              margin: const EdgeInsets.all(4),
                              clipBehavior: Clip.antiAlias,
                              child: tile(shown[start + c]),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              );
            },
          );
        },
      );
    }

    // while there are apps or edits the shared list lacks, a bar invites the user to send them; it can't be closed
    final contribution = DesktopAppContribution.of(currentDesktopPlatform!, all);
    final mineCount = contribution.newApps.where((a) => a.origin == DesktopAppOrigin.custom).length;
    final installedCount = contribution.newApps.length - mineCount;
    final shareBar = contribution.count > 0 && MediaQuery.viewInsetsOf(context).bottom == 0
        ? AppListShareBar(
            title: desktop.shareInvite,
            // the share sheet's three groups, counted
            counts: [
              if (mineCount > 0) desktop.shareMineCount(n: mineCount),
              if (installedCount > 0) desktop.shareInstalledCount(n: installedCount),
              if (contribution.edited.isNotEmpty) desktop.shareEdited(n: contribution.edited.length),
            ].join(' · '),
            label: t.common.share,
            onShare: () => ref.read(bottomSheetsNotifierProvider.notifier).showDesktopAppShare(contribution),
          )
        : null;

    void closeSearch() {
      query.value = '';
      searching.value = false;
    }

    // Ctrl+F (Cmd+F on macOS) opens the search, Esc closes it, as in a desktop app
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () => searching.value = true,
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true): () => searching.value = true,
        if (searching.value) const SingleActivator(LogicalKeyboardKey.escape): closeSearch,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          bottomNavigationBar: shareBar,
          appBar: searching.value
              ? AppBar(
                  title: TextFormField(
                    onChanged: (value) => query.value = value,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: '${localizations.searchFieldLabel}...',
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                    ),
                  ),
                  leading: IconButton(
                    onPressed: closeSearch,
                    icon: const Icon(Icons.close),
                    tooltip: localizations.cancelButtonLabel,
                  ),
                  bottom: tagBar,
                )
              : AppBar(
                  title: Text(mode.listTitle(t)),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => searching.value = true,
                      tooltip: localizations.searchFieldLabel,
                    ),
                    // M3 top app bar: trailing icons 4 apart, the last one 8 from the edge
                    const SizedBox(width: 4),
                    _MoreMenu(notifier: notifier),
                    const SizedBox(width: 8),
                  ],
                  bottom: tagBar,
                ),
          floatingActionButton: FloatingActionButton.extended(
            elevation: 0,
            onPressed: () => startNewDesktopApp(ref, mode),
            icon: const Icon(Icons.add_rounded),
            label: Text(desktop.newApp),
          ),
          body: body(),
        ),
      ),
    );
  }
}

/// One chip under the app bar: All apps, or one tag, or the apps with no tag. A chosen tag fills the chip.
class _TagFilter extends ConsumerWidget {
  const _TagFilter({required this.apps, required this.filter, required this.onChanged});

  final List<DesktopAppEntry> apps;
  final DesktopAppFilter filter;
  final ValueChanged<DesktopAppFilter> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final names = desktop.tagNames;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final counts = desktopAppTagCounts(apps);
    // regions first, then the categories, in the app's own order; a tag the app doesn't know yet comes last
    final known = [
      for (final tag in names.keys)
        if (counts.containsKey(tag)) tag,
    ];
    final regions = known.where((tag) => tag.startsWith('region:')).toList();
    final categories = known.where((tag) => !tag.startsWith('region:')).toList();
    final unknown = counts.keys.where((tag) => !names.containsKey(tag)).toList()..sort();
    final others = apps.where(const OtherApps().matches).length;
    final on = filter is! AllApps;
    final label = switch (filter) {
      AllApps() => desktop.allApps,
      TaggedApps(:final tag) => names[tag] ?? tag,
      OtherApps() => desktop.otherApps,
    };
    final countStyle = theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant);

    Widget item(DesktopAppFilter f, String text, int? n) => MenuItemButton(
      onPressed: () => onChanged(f),
      leadingIcon: SizedBox(width: 24, child: f == filter ? const Icon(Icons.check_rounded) : null),
      // clear of the menu's scrollbar
      trailingIcon: n == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Text('$n', style: countStyle),
            ),
      child: Text(text),
    );

    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      style: MenuStyle(
        maximumSize: const WidgetStatePropertyAll(Size(280, 470)),
        elevation: const WidgetStatePropertyAll(3),
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
      ),
      menuChildren: [
        item(const AllApps(), desktop.allApps, null),
        if (regions.isNotEmpty) const Divider(height: 9),
        for (final tag in regions) item(TaggedApps(tag), names[tag]!, counts[tag]),
        if (categories.isNotEmpty || unknown.isNotEmpty) const Divider(height: 9),
        for (final tag in categories) item(TaggedApps(tag), names[tag]!, counts[tag]),
        for (final tag in unknown) item(TaggedApps(tag), tag, counts[tag]),
        const Divider(height: 9),
        item(const OtherApps(), desktop.otherApps, others),
      ],
      builder: (context, controller, _) => Material(
        color: on ? scheme.secondaryContainer : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: on ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: () => controller.isOpen ? controller.close() : controller.open(),
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 32,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 8),
                Icon(Icons.sell_outlined, size: 18, color: on ? scheme.onSecondaryContainer : scheme.primary),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: on ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 20,
                  color: on ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A full-page message: nothing found, or the apps couldn't be read.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.text, this.action});

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: muted),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Import, Export and Clear all selections, as on Android.
class _MoreMenu extends ConsumerWidget {
  const _MoreMenu({required this.notifier});

  final DesktopAppList notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final options = t.pages.settings.routing.appBasedRouting.options;
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    Future<void> confirmImport(String title, String message, Future<void> Function() import) async {
      if (await dialogs.showConfirmation(title: title, message: message)) await import();
    }

    return MenuAnchor(
      menuChildren: [
        SubmenuButton(
          menuChildren: [
            MenuItemButton(
              onPressed: () => confirmImport(t.common.msg.import.confirm, options.import.msg, notifier.importClipboard),
              child: Text(options.import.clipboard),
            ),
            MenuItemButton(
              onPressed: () => confirmImport(options.import.file, options.import.msg, notifier.importFile),
              child: Text(options.import.file),
            ),
          ],
          child: Text(t.common.import),
        ),
        SubmenuButton(
          menuChildren: [
            MenuItemButton(onPressed: notifier.exportClipboard, child: Text(options.export.clipboard)),
            MenuItemButton(onPressed: notifier.exportFile, child: Text(options.export.file)),
          ],
          child: Text(t.common.export),
        ),
        const PopupMenuDivider(),
        MenuItemButton(onPressed: notifier.clearAll, child: Text(options.clearAllSelections)),
      ],
      builder: (context, controller, _) => IconButton(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.more_vert_rounded),
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
      ),
    );
  }
}

/// Why iOS works differently, said once, in a card that catches the eye.
class _IosNote extends ConsumerWidget {
  const _IosNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = ref.watch(translationsProvider).requireValue.pages.settings.routing.appBasedRouting.desktop;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [scheme.primaryContainer, scheme.tertiaryContainer],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            desktop.iosNoteTitle,
            style: theme.textTheme.titleSmall?.copyWith(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(desktop.iosNote, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onPrimaryContainer)),
        ],
      ),
    );
  }
}
