import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_list_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hiddify/utils/validators.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a program comes from: a file on this computer, or a typed file name.
/// Where a program comes from; on iOS an app's entry is a site or an IP address, typed by the user.
enum DesktopProgramSource { browse, type, site }

/// What New app found: the app's name, its programs, and the sheet's note about where they came from.
typedef DesktopNewApp = ({String name, List<DesktopAppProgram> programs, String note});

/// What a program's name looks like on this system.
String get desktopProgramExample => Platform.isWindows
    ? 'app.exe'
    : Platform.isMacOS
    ? 'App Name'
    : 'app';

/// Opens the file picker or the name dialog. With [wholeApp], Browse brings every program of the picked file's app
/// (grouped the way the scan groups apps); without, only the picked file.
Future<DesktopNewApp?> pickDesktopPrograms(WidgetRef ref, DesktopProgramSource source, {required bool wholeApp}) async {
  final t = ref.read(translationsProvider).requireValue.pages.settings.routing.appBasedRouting.desktop;
  switch (source) {
    case DesktopProgramSource.site:
      final typed = await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingText(
            lable: t.siteOrIp,
            hint: 'example.com, 1.2.3.0/24',
            validator: (value) => _siteOf((value ?? '').trim()) != null ? null : t.notASite,
          );
      final site = _siteOf(typed?.trim() ?? '');
      if (site == null) return null;
      return (name: site.value, programs: [site], note: t.madeByYou);
    case DesktopProgramSource.type:
      final rule = ref.read(translationsProvider).requireValue.pages.settings.routing.routeRule.rule;
      // the rule pages' check, for this computer's system
      final typed = await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingText(
            lable: t.programName,
            // what a program's file name looks like on this system
            hint: desktopProgramExample,
            validator: (value) => isProcessNameHere((value ?? '').trim()) ? null : rule.validProcessName,
          );
      final name = typed?.trim() ?? '';
      if (name.isEmpty) return null;
      final dot = name.lastIndexOf('.');
      return (
        name: dot > 0 ? name.substring(0, dot) : name,
        programs: [DesktopAppProgram(name, ProgramKind.name)],
        note: t.namedAfter(program: name),
      );
    case DesktopProgramSource.browse:
      final PlatformFile? picked;
      try {
        picked = await FilePicker.pickFile(
          type: Platform.isWindows ? FileType.custom : FileType.any,
          allowedExtensions: Platform.isWindows ? ['exe', 'lnk'] : null,
        );
      } catch (e) {
        // the picker couldn't open (on Linux, no zenity or portal): say so rather than close in silence
        ref
            .read(inAppNotificationControllerProvider)
            .showErrorToast(e is PlatformException ? e.message ?? e.code : '$e');
        return null;
      }
      final path = picked?.path;
      if (path == null) return null;
      final app = await DesktopAppScanner.forPlatform()?.fromFile(path);
      if (app == null || app.exePaths.isEmpty) {
        ref.read(inAppNotificationControllerProvider).showErrorToast(t.notAProgram);
        return null;
      }
      // the picked file, or for a picked app (a macOS bundle) its main program rather than a helper
      final main = app.exePaths.firstWhere(
        (e) => e.toLowerCase() == path.toLowerCase(),
        orElse: () => app.exePaths.firstWhere(
          (e) => !DesktopAppProgram(e, ProgramKind.path).isHelper,
          orElse: () => app.exePaths.first,
        ),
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
        // the folder's name only; each program then shows where it sits in it
        note: t.programsIn(folder: DesktopAppCatalog.fileName(app.roots.firstOrNull ?? folder)),
      );
  }
}

/// A typed site or IP address as what routes it: an IP range, or the site with its subdomains.
DesktopAppProgram? _siteOf(String value) => isIpCidr(value)
    ? DesktopAppProgram(value, ProgramKind.ipCidr)
    : isDomainSuffix(value)
    ? DesktopAppProgram(value.toLowerCase(), ProgramKind.domainSuffix)
    : null;

/// New app: where its first program comes from, then the app's sheet. On iOS it starts from a site.
Future<void> startNewDesktopApp(WidgetRef ref, AppProxyMode mode) async {
  final t = ref.read(translationsProvider).requireValue.pages.settings.routing.appBasedRouting.desktop;
  final sheets = ref.read(bottomSheetsNotifierProvider.notifier);
  final source = currentDesktopPlatform == DesktopPlatform.ios
      ? DesktopProgramSource.site
      : await sheets.showDesktopProgramSource(title: t.newApp);
  if (source == null) return;
  final found = await pickDesktopPrograms(ref, source, wholeApp: true);
  if (found == null) return;
  await sheets.showDesktopApp(mode: mode, draft: DesktopAppDraft.custom(found.name, found.programs), note: found.note);
}

/// New app's first question: Browse for a program, or Type a name.
class DesktopProgramSourceSheet extends ConsumerWidget {
  const DesktopProgramSourceSheet({super.key, required this.title});

  final String title;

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
            option(Icons.folder_open_rounded, t.browse, t.browseHint, DesktopProgramSource.browse),
            option(
              Icons.keyboard_rounded,
              t.typeName,
              t.typeNameHint(example: desktopProgramExample),
              DesktopProgramSource.type,
            ),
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
    // a new app is kept only by Add app, so closing it first asks, in Delete's place
    final confirmDiscard = useState(false);
    final asking = confirmDelete.value;
    // an app already in the list keeps each change at once, one save after another
    final saving = useRef<Future<void>>(Future.value());
    final notifier = ref.read(desktopAppListProvider(mode).notifier);
    final d = draft.value;
    final all = ref.watch(desktopAppListProvider(mode)).value ?? const <DesktopAppEntry>[];
    final names = desktop.tagNames;
    final counts = desktopAppTagCounts(all);
    final offered = [
      for (final tag in names.keys)
        if (counts.containsKey(tag) || d.tags.contains(tag)) tag,
    ];

    final noteLines = note != null
        ? [note!]
        : switch (d.origin) {
            DesktopAppOrigin.custom => [desktop.madeByYou],
            DesktopAppOrigin.list => [desktop.fromList],
            DesktopAppOrigin.installed => [desktop.installedHere],
          };

    void update(DesktopAppDraft next) {
      draft.value = next;
      if (!next.isNew) saving.value = saving.value.then((_) => notifier.save(next));
    }

    Future<void> rename() async {
      final typed = await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingText(
            lable: desktop.appName,
            value: draft.value.name,
            validator: (value) => (value ?? '').trim().isEmpty ? desktop.appNameEmpty : null,
          );
      final name = typed?.trim() ?? '';
      if (name.isNotEmpty) draft.value = draft.value.copyWith(name: name);
    }

    Future<void> addProgram(DesktopProgramSource source) async {
      final found = await pickDesktopPrograms(ref, source, wholeApp: false);
      if (found != null) update(draft.value.add(found.programs));
    }

    final avatarApp = app ?? DesktopAppEntry(id: '', name: d.name, origin: DesktopAppOrigin.custom);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
      child: Row(
        children: [
          if (asking)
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
                // the name, then the note under it, wrapping rather than cut; Delete's question takes the note's place
                // a new app's name can be changed: a small pen after it
                if (d.isNew && !asking)
                  InkWell(
                    onTap: rename,
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(d.name, style: theme.textTheme.titleLarge)),
                        const SizedBox(width: 6),
                        Icon(Icons.edit_outlined, size: 18, color: scheme.primary, semanticLabel: desktop.appName),
                      ],
                    ),
                  )
                else
                  Text(d.name, style: theme.textTheme.titleLarge),
                Text(
                  confirmDelete.value ? desktop.deleteQuestion : noteLines.join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: asking ? scheme.error : scheme.onSurfaceVariant,
                    fontWeight: asking ? FontWeight.w500 : null,
                  ),
                ),
                const SizedBox(height: 4),
                // the tags, then the header's buttons; Delete asks here, so the height never changes. As tall as the
                // compact buttons, so the pill sits close under the note
                SizedBox(
                  height: 32,
                  child: Row(
                    children: [
                      if (!asking)
                        _TagPill(
                          tags: d.tags,
                          names: names,
                          offered: offered,
                          editable: d.tagsEditable,
                          addLabel: desktop.addTag,
                          onToggle: (tag) => update(draft.value.toggleTag(tag)),
                        ),
                      const Spacer(),
                      // "edited" and Reset in one button: pops in when the app is edited
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(scale: animation, child: child),
                        ),
                        child: d.canReset && !asking
                            ? _EditedPill(
                                label: desktop.edited,
                                reset: t.common.reset,
                                onReset: () => update(draft.value.reset()),
                              )
                            : const SizedBox.shrink(),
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
    final ios = currentDesktopPlatform == DesktopPlatform.ios;
    final own = d.origin == DesktopAppOrigin.custom;
    final base = DesktopAppCatalog.baseFolder(d.programs.map((p) => p.program));
    final split = DesktopHelpersGroup.split(d.programs, (p) => p.program);
    Widget row(DesktopAppProgramEntry p) => ListTile(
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
      // no empty second line: the row stays one line high
      subtitle: DesktopProgramWhere.text(p.program, base).isEmpty ? null : DesktopProgramWhere(p.program, base: base),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (d.canDelete(p.program))
            IconButton(
              onPressed: () => update(draft.value.delete(p.program)),
              icon: Icon(Icons.delete_outline_rounded, color: muted),
              tooltip: t.common.delete,
            ),
          Checkbox(value: p.ticked, onChanged: (_) => update(draft.value.toggle(p.program.value))),
        ],
      ),
    );
    // never the full height, as Add profile: a fixed ceiling on desktop, part of the screen on a phone; a long list of
    // programs scrolls inside it
    final screen = MediaQuery.sizeOf(context).height;
    final maxHeight = PlatformUtils.isDesktop ? math.min(640.0, screen * .85) : screen * .7;
    // closing a new app (back, a tap outside) asks first; Discard and Add app close it themselves
    return PopScope(
      canPop: !d.isNew,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) confirmDiscard.value = true;
      },
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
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
                      if (ios) ...[
                        // the user's own app is all theirs: everything sits under Added by you
                        // what a pick routes, as small chips: the list's sites, its IP addresses, then the user's own,
                        // each with a delete mark
                        for (final (title, entries) in [
                          (
                            desktop.sites,
                            [
                              for (final p in d.programs)
                                if (!own && !p.added && p.program.kind != ProgramKind.ipCidr) p,
                            ],
                          ),
                          (
                            desktop.ipAddresses,
                            [
                              for (final p in d.programs)
                                if (!own && !p.added && p.program.kind == ProgramKind.ipCidr) p,
                            ],
                          ),
                          (
                            desktop.addedByYou,
                            [
                              for (final p in d.programs)
                                if (own || p.added) p,
                            ],
                          ),
                        ])
                          if (entries.isNotEmpty)
                            _SiteSection(
                              title: title,
                              values: [for (final p in entries) p.program.value],
                              onDelete: (i) => update(draft.value.delete(entries[i].program)),
                              deletable: [for (final p in entries) own || d.canDelete(p.program)],
                            ),
                        ListTile(
                          onTap: () => addProgram(DesktopProgramSource.site),
                          contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                          leading: CircleAvatar(
                            radius: 18,
                            backgroundColor: scheme.secondaryContainer,
                            child: Icon(Icons.add_rounded, color: scheme.onSecondaryContainer),
                          ),
                          title: Text(desktop.addSite),
                          subtitle: Text(desktop.addSiteHint, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                        ),
                      ] else ...[
                        for (final p in split.main) row(p),
                        if (split.helpers.isNotEmpty)
                          DesktopHelpersGroup(start: 16, children: [for (final p in split.helpers) row(p)]),
                        // a menu, not a second sheet over this one
                        MenuAnchor(
                          style: MenuStyle(
                            elevation: const WidgetStatePropertyAll(3),
                            backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
                            shape: const WidgetStatePropertyAll(
                              RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                            ),
                          ),
                          alignmentOffset: const Offset(56, 0),
                          menuChildren: [
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.folder_open_rounded),
                              onPressed: () => addProgram(DesktopProgramSource.browse),
                              child: Text(desktop.browse),
                            ),
                            MenuItemButton(
                              leadingIcon: const Icon(Icons.keyboard_rounded),
                              onPressed: () => addProgram(DesktopProgramSource.type),
                              child: Text(desktop.typeName),
                            ),
                          ],
                          builder: (context, controller, _) => ListTile(
                            onTap: () => controller.isOpen ? controller.close() : controller.open(),
                            contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: scheme.secondaryContainer,
                              child: Icon(Icons.add_rounded, color: scheme.onSecondaryContainer),
                            ),
                            title: Text(desktop.addProgram),
                            subtitle: Text(
                              desktop.addProgramHint,
                              style: theme.textTheme.bodySmall?.copyWith(color: muted),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (confirmDiscard.value)
                  // closing a new app asks in Add app's place, where the eye already is: one line, two quiet buttons
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 16, 0),
                    child: Row(
                      children: [
                        Expanded(child: Text(desktop.discardQuestion, style: theme.textTheme.bodyMedium)),
                        TextButton(onPressed: () => confirmDiscard.value = false, child: Text(desktop.keepEditing)),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(foregroundColor: scheme.error),
                          child: Text(desktop.discard),
                        ),
                      ],
                    ),
                  )
                else if (d.isNew)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: FilledButton(
                      onPressed: d.canSave && !asking
                          ? () async {
                              await notifier.save(draft.value);
                              if (context.mounted) Navigator.of(context).pop();
                            }
                          : null,
                      child: Text(desktop.addApp),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "edited" as a capsule button like Delete beside it: the undo arrow first; it puts the app back to how the list
/// or the scan has it.
class _EditedPill extends StatelessWidget {
  const _EditedPill({required this.label, required this.reset, required this.onReset});

  final String label;
  final String reset;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onReset,
    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
    icon: Icon(Icons.undo_rounded, size: 18, semanticLabel: reset),
    label: Text(label),
  );
}

/// iOS: one kind of what a pick routes, under its title: the first few entries as chips and "+N" that shows the rest.
class _SiteSection extends HookWidget {
  const _SiteSection({required this.title, required this.values, required this.deletable, required this.onDelete});

  final String title;
  final List<String> values;
  final List<bool> deletable;
  final void Function(int index) onDelete;

  static const _first = 6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final all = useState(false);
    final shown = all.value ? values.length : math.min(_first, values.length);
    Widget chip(String text, {VoidCallback? onTap, VoidCallback? onDelete, bool more = false}) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: more ? scheme.primary.withValues(alpha: .12) : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: more ? scheme.primary : scheme.onSurfaceVariant,
                  fontWeight: more ? FontWeight.w600 : null,
                ),
              ),
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: onDelete,
                child: Icon(Icons.close_rounded, size: 14, color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // a section title in the accent colour, like the desktop's Helpers
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary)),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < shown; i++) chip(values[i], onDelete: deletable[i] ? () => onDelete(i) : null),
              if (shown < values.length) chip('+${values.length - shown}', more: true, onTap: () => all.value = true),
            ],
          ),
        ],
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
          _FadeLabel(current, style: theme.textTheme.labelMedium?.copyWith(color: fg)),
          if (tags.length > 1) ...[
            const SizedBox(width: 5),
            for (var i = 0; i < tags.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOut,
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

/// A label that changes in three calm steps: the old text fades out, the box eases to the new width, then the new
/// text fades in. Nothing is cut off or drifts, as it did when the fade and the resize ran together.
class _FadeLabel extends HookWidget {
  const _FadeLabel(this.text, {this.style});

  final String text;
  final TextStyle? style;

  static const _fade = Duration(milliseconds: 320);
  static const _resize = Duration(milliseconds: 360);

  @override
  Widget build(BuildContext context) {
    final shown = useState(text);
    final visible = useState(true);
    useEffect(() {
      if (text == shown.value) return null;
      var cancelled = false;
      visible.value = false;
      Future<void>.delayed(_fade, () {
        if (cancelled || !context.mounted) return;
        shown.value = text;
        Future<void>.delayed(_resize, () {
          if (!cancelled && context.mounted) visible.value = true;
        });
      });
      return () => cancelled = true;
    }, [text]);
    return AnimatedSize(
      duration: _resize,
      curve: Curves.easeInOutCubic,
      alignment: AlignmentDirectional.centerStart,
      child: AnimatedOpacity(
        opacity: visible.value ? 1 : 0,
        duration: _fade,
        curve: Curves.easeInOut,
        child: Text(shown.value, style: style),
      ),
    );
  }
}
