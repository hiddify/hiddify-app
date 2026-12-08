import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_list_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a program comes from: a file on this computer, or a typed file name.
enum DesktopProgramSource { browse, type }

/// What New app found: the app's name, its programs, and the sheet's note about where they came from.
typedef DesktopNewApp = ({String name, List<DesktopAppProgram> programs, String note});

/// Opens the file picker or the name dialog. With [wholeApp], Browse brings every program of the picked file's app
/// (grouped the way the scan groups apps); without, only the picked file.
Future<DesktopNewApp?> pickDesktopPrograms(WidgetRef ref, DesktopProgramSource source, {required bool wholeApp}) async {
  final t = ref.read(translationsProvider).requireValue.pages.settings.routing.appBasedRouting.desktop;
  switch (source) {
    case DesktopProgramSource.type:
      final typed = await ref.read(dialogNotifierProvider.notifier).showSettingText(lable: t.programFileName);
      final name = typed?.trim() ?? '';
      if (name.isEmpty) return null;
      final dot = name.lastIndexOf('.');
      return (
        name: dot > 0 ? name.substring(0, dot) : name,
        programs: [DesktopAppProgram(name, ProgramKind.name)],
        note: t.namedAfter(program: name),
      );
    case DesktopProgramSource.browse:
      final picked = await FilePicker.pickFile(
        type: Platform.isWindows ? FileType.custom : FileType.any,
        allowedExtensions: Platform.isWindows ? ['exe', 'lnk'] : null,
      );
      final path = picked?.path;
      if (path == null) return null;
      final app = await DesktopAppScanner.forPlatform()?.fromFile(path);
      if (app == null || app.exePaths.isEmpty) {
        ref.read(inAppNotificationControllerProvider).showErrorToast(t.notAProgram);
        return null;
      }
      final main = app.exePaths.firstWhere(
        (e) => e.toLowerCase() == path.toLowerCase(),
        orElse: () => app.exePaths.first,
      );
      final paths = wholeApp
          ? [
              main,
              ...(app.exePaths.toList()
                ..remove(main)
                ..sort()),
            ]
          : [main];
      final folder = main.substring(0, main.lastIndexOf(RegExp(r'[\\/]')));
      return (
        name: app.name,
        programs: [for (final p in paths) DesktopAppProgram(p, ProgramKind.path)],
        note: t.programsIn(folder: app.roots.firstOrNull ?? folder),
      );
  }
}

/// New app: where its first program comes from, then the app's sheet.
Future<void> startNewDesktopApp(WidgetRef ref, AppProxyMode mode) async {
  final t = ref.read(translationsProvider).requireValue.pages.settings.routing.appBasedRouting.desktop;
  final sheets = ref.read(bottomSheetsNotifierProvider.notifier);
  final source = await sheets.showDesktopProgramSource(title: t.newApp, wholeApp: true);
  if (source == null) return;
  final found = await pickDesktopPrograms(ref, source, wholeApp: true);
  if (found == null) return;
  await sheets.showDesktopApp(mode: mode, draft: DesktopAppDraft.custom(found.name, found.programs), note: found.note);
}

/// The sheet + opens: Browse for a program, or Type a name.
class DesktopProgramSourceSheet extends ConsumerWidget {
  const DesktopProgramSourceSheet({super.key, required this.title, required this.wholeApp});

  final String title;
  final bool wholeApp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue.pages.settings.routing.appBasedRouting.desktop;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget option(IconData icon, String label, String hint, DesktopProgramSource source) => ListTile(
      onTap: () => Navigator.of(context).pop(source),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: scheme.onSecondaryContainer, size: 22),
      ),
      title: Text(label),
      subtitle: Text(hint),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            option(
              Icons.folder_open_rounded,
              t.browse,
              wholeApp ? t.browseHint : t.browseOneHint,
              DesktopProgramSource.browse,
            ),
            option(Icons.keyboard_rounded, t.typeName, t.typeNameHint, DesktopProgramSource.type),
          ],
        ),
      ),
    );
  }
}

/// One app's sheet, the same for New app and for editing any app: the app, its programs to tick, Add a program,
/// and Save. Hiddify's and installed apps have Reset; the user's own apps have Delete, confirmed in place.
class DesktopAppSheet extends HookConsumerWidget {
  const DesktopAppSheet({super.key, required this.mode, required this.initial, this.note, this.app});

  final AppProxyMode mode;
  final DesktopAppDraft initial;

  /// The app as the list shows it, for its icon; null for a new app.
  final DesktopAppEntry? app;

  /// Overrides the note under the name (New app: where its programs came from).
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final draft = useState(initial);
    final confirmDelete = useState(false);
    final notifier = ref.read(desktopAppListProvider(mode).notifier);
    final d = draft.value;
    final all = ref.watch(desktopAppListProvider(mode)).value ?? const <DesktopAppEntry>[];
    final names = desktop.tagNames;
    final counts = desktopAppTagCounts(all);
    final offered = [
      for (final tag in names.keys)
        if (counts.containsKey(tag) || d.tags.contains(tag)) tag,
    ];

    final edited = d.added.isNotEmpty || d.removed.isNotEmpty;
    final noteLines = note != null
        ? [note!]
        : switch (d.origin) {
            DesktopAppOrigin.custom => [desktop.madeByYou],
            DesktopAppOrigin.list => [desktop.fromList, if (edited) desktop.edited],
            DesktopAppOrigin.installed => [desktop.installedHere, if (edited) desktop.edited],
          };

    Future<void> addProgram() async {
      final sheets = ref.read(bottomSheetsNotifierProvider.notifier);
      final source = await sheets.showDesktopProgramSource(title: desktop.addTo(name: d.name), wholeApp: false);
      if (source == null) return;
      final found = await pickDesktopPrograms(ref, source, wholeApp: false);
      if (found != null) draft.value = draft.value.add(found.programs);
    }

    final avatarApp = app ?? DesktopAppEntry(id: '', name: d.name, origin: DesktopAppOrigin.custom);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
      child: Row(
        children: [
          if (confirmDelete.value)
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(14)),
              child: Icon(Icons.delete_outline_rounded, color: scheme.onErrorContainer),
            )
          else
            DesktopAppAvatar(avatarApp, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // the name, then the note's parts stacked beside it; Delete's question takes the note's place
                Row(
                  children: [
                    Flexible(
                      flex: 3,
                      child: Text(
                        d.name,
                        style: theme.textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      flex: 2,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final line in confirmDelete.value ? [desktop.deleteQuestion] : noteLines)
                            Text(
                              line,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                height: 1.25,
                                color: confirmDelete.value ? scheme.error : scheme.onSurfaceVariant,
                                fontWeight: confirmDelete.value ? FontWeight.w500 : null,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // the tags, then the header's buttons; Delete asks here, so the height never changes
                SizedBox(
                  height: 36,
                  child: Row(
                    children: [
                      if (!confirmDelete.value)
                        _TagPill(
                          tags: d.tags,
                          names: names,
                          offered: offered,
                          editable: d.tagsEditable,
                          addLabel: desktop.addTag,
                          onToggle: (tag) => draft.value = draft.value.toggleTag(tag),
                        ),
                      const Spacer(),
                      if (d.canReset)
                        TextButton.icon(
                          onPressed: () => draft.value = draft.value.reset(),
                          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                          icon: const Icon(Icons.restore_rounded, size: 18),
                          label: Text(t.common.reset),
                        ),
                      if (d.origin == DesktopAppOrigin.custom && !d.isNew && !confirmDelete.value)
                        TextButton(
                          onPressed: () => confirmDelete.value = true,
                          style: TextButton.styleFrom(
                            foregroundColor: scheme.error,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: Text(t.common.delete),
                        ),
                      if (confirmDelete.value) ...[
                        OutlinedButton(
                          onPressed: () => confirmDelete.value = false,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: scheme.onSurfaceVariant,
                            side: BorderSide(color: scheme.outlineVariant),
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: Text(t.common.cancel),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () async {
                            await notifier.delete(d.id!);
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.error,
                            foregroundColor: scheme.onError,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: Text(t.common.delete),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final muted = scheme.onSurfaceVariant;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const Divider(height: 1, indent: 16, endIndent: 16),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in d.programs)
                    ListTile(
                      dense: true,
                      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              DesktopAppCatalog.fileName(p.program.value),
                              style: theme.textTheme.bodyLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (p.added) ...[
                            const SizedBox(width: 6),
                            Text(
                              desktop.added,
                              style: theme.textTheme.labelMedium?.copyWith(color: muted, fontWeight: FontWeight.w400),
                            ),
                          ],
                        ],
                      ),
                      subtitle: DesktopProgramWhere(p.program),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (d.canDelete(p.program))
                            IconButton(
                              onPressed: () => draft.value = draft.value.delete(p.program),
                              icon: Icon(Icons.delete_outline_rounded, color: muted),
                              tooltip: t.common.delete,
                            ),
                          Checkbox(
                            value: p.ticked,
                            onChanged: (_) => draft.value = draft.value.toggle(p.program.value),
                          ),
                        ],
                      ),
                    ),
                  ListTile(
                    onTap: addProgram,
                    contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: scheme.secondaryContainer,
                      child: Icon(Icons.add_rounded, color: scheme.onSecondaryContainer),
                    ),
                    title: Text(desktop.addProgram),
                    subtitle: Text(desktop.addProgramHint, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: FilledButton(
                onPressed: d.canSave && !confirmDelete.value
                    ? () async {
                        await notifier.save(draft.value);
                        if (context.mounted) Navigator.of(context).pop();
                      }
                    : null,
                child: Text(d.isNew ? desktop.addApp : t.common.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An app's tags, small, beside its name. Several take turns with a soft fade, tiny dots saying how many. The
/// user's apps and installed apps open a menu of tags to tick; Hiddify's apps show the list's tags only.
class _TagPill extends HookWidget {
  const _TagPill({
    required this.tags,
    required this.names,
    required this.offered,
    required this.editable,
    required this.addLabel,
    required this.onToggle,
  });

  final List<String> tags;
  final Map<String, String> names;
  final List<String> offered;
  final bool editable;
  final String addLabel;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = useState(0);
    useEffect(() {
      if (tags.length < 2) return null;
      final timer = Timer.periodic(const Duration(seconds: 3), (_) => shown.value++);
      return timer.cancel;
    }, [tags.length]);
    if (tags.isEmpty && !editable) return const SizedBox.shrink();
    final empty = tags.isEmpty;
    final current = empty ? addLabel : (names[tags[shown.value % tags.length]] ?? tags[shown.value % tags.length]);
    final fg = !editable
        ? scheme.onSurfaceVariant
        : empty
        ? scheme.primary
        : scheme.onSecondaryContainer;
    final pill = Container(
      height: 24,
      padding: EdgeInsetsDirectional.only(start: 6, end: editable && !empty ? 2 : 8),
      decoration: BoxDecoration(
        color: empty ? null : (editable ? scheme.secondaryContainer : scheme.surfaceContainerHighest),
        borderRadius: BorderRadius.circular(6),
        border: empty ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(empty ? Icons.add_rounded : Icons.sell_outlined, size: 14, color: fg),
          const SizedBox(width: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              current,
              key: ValueKey(current),
              style: theme.textTheme.labelMedium?.copyWith(color: fg),
            ),
          ),
          if (tags.length > 1) ...[
            const SizedBox(width: 5),
            for (var i = 0; i < tags.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fg.withValues(alpha: i == shown.value % tags.length ? 1 : .3),
                ),
              ),
            ],
          ],
          if (editable && !empty) Icon(Icons.arrow_drop_down_rounded, size: 18, color: fg),
        ],
      ),
    );
    if (!editable) return pill;
    return MenuAnchor(
      style: MenuStyle(
        maximumSize: const WidgetStatePropertyAll(Size(280, 400)),
        elevation: const WidgetStatePropertyAll(3),
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
      ),
      menuChildren: [
        for (final tag in offered)
          CheckboxMenuButton(
            value: tags.contains(tag),
            onChanged: (_) => onToggle(tag),
            closeOnActivate: false,
            child: Text(names[tag] ?? tag),
          ),
      ],
      builder: (context, controller, _) => InkWell(
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
        borderRadius: BorderRadius.circular(6),
        child: pill,
      ),
    );
  }
}
