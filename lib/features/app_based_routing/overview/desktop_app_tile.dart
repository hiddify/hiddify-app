import 'dart:convert';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// An app's icon: the installed program's, Hiddify's list's, or its first letter on a colored circle. Not installed:
/// a download badge on its top-end corner; running now: a green dot in the same spot.
class DesktopAppAvatar extends HookConsumerWidget {
  const DesktopAppAvatar(this.app, {super.key, this.size = 40, this.badges = true});

  final DesktopAppEntry app;
  final double size;

  /// Off where only the logo is wanted, such as the Routing page's row of picked apps.
  final bool badges;

  static const online = Color(0xFF34A853);

  /// The letter circles' colors, as Telegram gives people without a photo.
  static const letterColors = [
    Color(0xFFE17076), // red
    Color(0xFFFAA774), // orange
    Color(0xFFA695E7), // violet
    Color(0xFF7BC862), // green
    Color(0xFF6EC9CB), // cyan
    Color(0xFF65AADD), // blue
    Color(0xFFEE7AAE), // pink
  ];

  /// The same color for a name on every run and device: FNV-1a of its UTF-8 bytes (String.hashCode may change
  /// between Dart versions).
  static Color letterColor(String name) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(name)) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
    return letterColors[hash % letterColors.length];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final listIcon = useMemoized(() => app.listIcon.isEmpty ? null : base64Decode(app.listIcon), [app.listIcon]);
    // an installed app shows its own program's icon, the one this computer shows; a store's icon can be another
    // version (Docker's store tile is purple, the app's own icon blue). Hiddify's list icon is for apps not installed,
    // and stands in while the program's icon loads.
    final scanned = app.iconSource != null ? (ref.watch(desktopAppIconsProvider).value?[app.iconSource]) : null;
    final image = scanned != null
        ? Image.memory(scanned)
        : listIcon != null
        ? (listIcon[0] == 0x89 ? Image.memory(listIcon) : SvgPicture.memory(listIcon))
        : null;
    final face = image != null
        ? SizedBox.square(
            dimension: size,
            child: Padding(padding: EdgeInsets.all(size / 10), child: image),
          )
        : SizedBox.square(
            dimension: size,
            child: Padding(
              padding: EdgeInsets.all(size / 10),
              child: DecoratedBox(
                decoration: BoxDecoration(color: letterColor(app.name), shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    app.name.characters.first.toUpperCase(),
                    // sized to the circle, so a small logo (the Routing page's row) keeps its letter whole
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: size * .4, height: 1),
                  ),
                ),
              ),
            ),
          );
    final notInstalled = !app.installed && app.origin != DesktopAppOrigin.custom;
    if (!badges || (!notInstalled && !app.online)) return face;
    final badge = size * .42;
    final dot = size * .28;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          face,
          if (notInstalled)
            PositionedDirectional(
              end: -size * .02,
              top: -size * .02,
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surface, width: 1.5),
                ),
                child: Icon(Icons.download_rounded, size: badge * .7, color: scheme.onSecondaryContainer),
              ),
            )
          else
            PositionedDirectional(
              end: size * .02,
              top: size * .02,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: online,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surface, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Where a program matches: by name in any folder, or by path in one folder.
class DesktopProgramWhere extends ConsumerWidget {
  const DesktopProgramWhere(this.program, {super.key, this.base});

  final DesktopAppProgram program;

  /// The app's folder ([DesktopAppCatalog.baseFolder]): a path shows only where it sits inside it, and nothing in it.
  final String? base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final byName = program.kind == ProgramKind.name;
    final path = program.value;
    final folder = DesktopAppCatalog.folderOf(path);
    final b = base;
    final where = byName
        ? t.pages.settings.routing.appBasedRouting.desktop.anyFolder
        : b == null
        ? folder
        : folder.length > b.length
        ? folder.substring(b.length + 1)
        : '';
    if (where.isEmpty) return const SizedBox.shrink();
    return Tooltip(
      message: byName ? '' : folder,
      child: Text(
        where,
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// A row of the desktop list. The row opens the app's sheet; the box picks the app whole; an app with more than one program opens from its count
/// line, listing each program with its own box.
class DesktopAppTile extends ConsumerWidget {
  const DesktopAppTile({
    super.key,
    required this.app,
    required this.open,
    required this.onOpen,
    required this.onTap,
    required this.onPick,
    required this.onPickProgram,
  });

  final DesktopAppEntry app;
  final bool open;
  final VoidCallback onOpen;

  /// Opens the app's sheet.
  final VoidCallback onTap;
  final VoidCallback onPick;
  final void Function(DesktopAppProgramEntry program) onPickProgram;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.labelMedium;
    final opens = app.programs.length > 1;
    final first = app.programs.firstOrNull?.program.value;
    final id = first == null
        ? app.detail
        : [DesktopAppCatalog.fileName(first), if (opens) '+${app.programs.length - 1}'].join(' ');
    final idText = Text(id, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis);
    final tile = ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
      onTap: onTap,
      leading: DesktopAppAvatar(app),
      title: Row(
        children: [
          Flexible(child: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (app.edited) ...[
            const SizedBox(width: 6),
            Text(
              '· ${desktop.edited}',
              style: small?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
            ),
          ],
        ],
      ),
      subtitle: opens
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: idText),
                    Icon(
                      open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: scheme.primary,
                    ),
                  ],
                ),
              ),
            )
          : idText,
      trailing: Checkbox(value: app.checked, tristate: true, onChanged: (_) => onPick()),
    );
    if (!(opens && open)) return tile;
    final base = DesktopAppCatalog.baseFolder(app.programs.map((p) => p.program));
    final programs = DesktopHelpersTitle.order(app.programs, (p) => p.program);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile,
        for (final (i, p) in programs.list.indexed) ...[
          if (i == programs.helpersFrom) DesktopHelpersTitle(programs.list.length - i, start: 72),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(72, 0, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(DesktopAppCatalog.fileName(p.program.value), style: theme.textTheme.bodyMedium),
                          ),
                          if (p.added) ...[
                            const SizedBox(width: 6),
                            Text(
                              desktop.added,
                              style: small?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w400),
                            ),
                          ],
                        ],
                      ),
                      DesktopProgramWhere(p.program, base: base),
                    ],
                  ),
                ),
                Checkbox(value: app.picked && p.ticked, onChanged: (_) => onPickProgram(p)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 4),
      ],
    );
  }
}

/// The title over an app's helpers, after its main programs.
class DesktopHelpersTitle extends ConsumerWidget {
  const DesktopHelpersTitle(this.count, {super.key, required this.start});

  final int count;
  final double start;

  /// [items] with the main programs first, and where the helpers start: null when there is nothing to split (no
  /// helper, or only helpers).
  static ({List<T> list, int? helpersFrom}) order<T>(Iterable<T> items, DesktopAppProgram Function(T) program) {
    final main = [
      for (final i in items)
        if (!program(i).isHelper) i,
    ];
    final helpers = [
      for (final i in items)
        if (program(i).isHelper) i,
    ];
    return (list: [...main, ...helpers], helpersFrom: main.isEmpty || helpers.isEmpty ? null : main.length);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(start, 12, 16, 4),
      child: Text(
        '${t.pages.settings.routing.appBasedRouting.desktop.helpers} · $count',
        style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
