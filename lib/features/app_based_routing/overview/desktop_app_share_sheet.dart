import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_contribution.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows exactly what Share sends and where, as Android's share sheet does, before anything leaves. Three groups as
/// always-visible headers (title, what it holds, how many are ticked, Select all) that open on a tap, so all three are
/// seen at once. Nothing starts ticked: the user decides what goes.
class DesktopAppShareSheet extends HookConsumerWidget {
  const DesktopAppShareSheet({super.key, required this.contribution});

  final DesktopAppContribution contribution;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final share = t.pages.settings.routing.appBasedRouting.share;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = contribution;
    final ticked = useState(<String>{});
    final expanded = useState(<String>{});
    final opened = useState(<String>{});
    const added = Color(0xFF2E7D32);

    void toggle(String id) =>
        ticked.value = ticked.value.contains(id) ? ({...ticked.value}..remove(id)) : {...ticked.value, id};

    List<(String, bool)> changesOf(DesktopAppEntry a) => [
      for (final p in a.programs)
        if (p.added && p.ticked) (DesktopAppCatalog.fileName(p.program.value), true),
      for (final p in a.programs)
        if (!p.added && !p.ticked) (DesktopAppCatalog.fileName(p.program.value), false),
    ];

    Widget row(DesktopAppEntry app, {bool edited = false}) {
      final changes = edited ? changesOf(app) : const <(String, bool)>[];
      final lines = edited
          ? changes
          : [for (final p in app.programs) (DesktopAppCatalog.fileName(p.program.value), true)];
      final opens = lines.length > 1;
      final open = opened.value.contains(app.id);
      final summary = edited
          ? desktop.shareEdited(n: changes.length)
          : lines.isEmpty
          ? ''
          : '${lines.first.$1}${opens ? ' +${lines.length - 1}' : ''}';
      final small = theme.textTheme.bodySmall;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            dense: true,
            contentPadding: const EdgeInsetsDirectional.only(start: 24, end: 16),
            leading: DesktopAppAvatar(app, size: 36, badges: false),
            title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            // its programs; a long file name is cut, never overflowing
            // the count line is as wide as its text, not the row
            subtitle: Align(
              alignment: AlignmentDirectional.centerStart,
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: opens
                    ? () => opened.value = open ? ({...opened.value}..remove(app.id)) : {...opened.value, app.id}
                    : null,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: small?.copyWith(color: opens ? scheme.primary : scheme.onSurfaceVariant),
                      ),
                    ),
                    if (opens)
                      Icon(
                        open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                  ],
                ),
              ),
            ),
            trailing: Checkbox(value: ticked.value.contains(app.id), onChanged: (_) => toggle(app.id)),
            onTap: () => toggle(app.id),
          ),
          if (opens && open)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(84, 0, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (name, plus) in lines)
                    Text(
                      edited ? '${plus ? '+' : '−'} $name' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small?.copyWith(
                        color: !edited
                            ? scheme.onSurfaceVariant
                            : plus
                            ? added
                            : scheme.error,
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
    }

    List<Widget> group(String key, String title, String note, List<DesktopAppEntry> apps, {bool edited = false}) {
      if (apps.isEmpty) return const [];
      final chosen = apps.where((a) => ticked.value.contains(a.id)).length;
      final all = chosen == apps.length;
      final open = expanded.value.contains(key);
      void flip() => expanded.value = open ? ({...expanded.value}..remove(key)) : {...expanded.value, key};
      return [
        // always shown: the group, what it holds, how many are ticked; a tap opens or closes it
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: flip,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: open ? .25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.chevron_right_rounded, color: scheme.primary),
                  ),
                  const Gap(8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // the title with how many of its apps are ticked
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: title),
                              const WidgetSpan(child: SizedBox(width: 8)),
                              // a small pill, filled once some apps are ticked
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: chosen > 0 ? scheme.primary : scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$chosen/${apps.length}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: chosen > 0 ? scheme.onPrimary : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary),
                        ),
                        Text(note, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  // the whole group: ticked, partly (some apps), or not
                  Checkbox(
                    tristate: true,
                    value: all
                        ? true
                        : chosen == 0
                        ? false
                        : null,
                    onChanged: (_) => ticked.value = all
                        ? ({...ticked.value}..removeAll(apps.map((a) => a.id)))
                        : {...ticked.value, ...apps.map((a) => a.id)},
                  ),
                ],
              ),
            ),
          ),
        ),
        if (open)
          for (final a in apps) row(a, edited: edited),
        const Divider(height: 1, indent: 16, endIndent: 16),
      ];
    }

    final mine = [
      for (final a in c.newApps)
        if (a.origin == DesktopAppOrigin.custom) a,
    ];
    final installed = [
      for (final a in c.newApps)
        if (a.origin == DesktopAppOrigin.installed) a,
    ];
    final n = ticked.value.length;
    final screen = MediaQuery.sizeOf(context).height;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.min(640.0, screen * .85)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 4),
              child: Text(share.title, style: theme.textTheme.titleLarge),
            ),
            Flexible(
              child: ClipRect(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ...group('mine', desktop.madeByYou, desktop.shareMineNote, mine),
                    ...group('installed', desktop.shareInstalled, desktop.shareInstalledNote, installed),
                    ...group('edited', desktop.shareEditedApps, desktop.fromList, c.edited, edited: true),
                  ],
                ),
              ),
            ),
            // where it goes stays in view under any number of apps
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.public_rounded, size: 18, color: scheme.onSurfaceVariant),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          desktop.shareNote,
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  const Gap(12),
                  FilledButton.icon(
                    onPressed: n == 0
                        ? null
                        : () async {
                            Navigator.of(context).pop();
                            final chosen = ticked.value;
                            if (c.fitsUrl(chosen)) {
                              await UriUtils.tryLaunch(c.issueUrl(chosen));
                              return;
                            }
                            // too long for a link: the list goes through the clipboard, and the issue asks to paste it
                            await Clipboard.setData(ClipboardData(text: c.issueBody(chosen)));
                            ref.read(inAppNotificationControllerProvider).showInfoToast(desktop.shareCopied);
                            await UriUtils.tryLaunch(c.issueUrl(chosen, pasteBody: true));
                          },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(desktop.shareAction(n: n)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
