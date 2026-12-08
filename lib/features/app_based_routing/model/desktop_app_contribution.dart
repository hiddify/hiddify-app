import 'dart:convert';

import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';

/// What desktop Share can send to Hiddify's app list (hiddify/app-geo): apps the list lacks (the user's own, and
/// installed ones) and the user's changes to the list's apps. Only program file names leave the computer, never a
/// path: a path holds the user's folder names.
class DesktopAppContribution {
  const DesktopAppContribution({required this.platform, this.newApps = const [], this.edited = const []});

  /// From the list's apps: the user's own apps and every installed app the list lacks are new apps; the list's apps
  /// with programs added or unticked are edited ones.
  factory DesktopAppContribution.of(DesktopPlatform platform, Iterable<DesktopAppEntry> apps) => DesktopAppContribution(
    platform: platform,
    newApps: [
      for (final a in apps)
        if (a.origin != DesktopAppOrigin.list) a,
    ],
    edited: [
      for (final a in apps)
        if (a.origin == DesktopAppOrigin.list && a.edited) a,
    ],
  );

  final DesktopPlatform platform;
  final List<DesktopAppEntry> newApps;
  final List<DesktopAppEntry> edited;

  /// Ticked when the sheet opens: the user's own apps, picked installed apps, and every edit. Installed apps nobody
  /// picked are offered unticked.
  bool tickedAtFirst(DesktopAppEntry app) => app.origin != DesktopAppOrigin.installed || app.picked;

  /// What the bar counts: the apps ticked at first.
  int get count => [...newApps, ...edited].where(tickedAtFirst).length;

  static List<String> _names(Iterable<DesktopAppProgram> programs) =>
      {for (final p in programs) DesktopAppCatalog.fileName(p.value)}.toList();

  /// The issue's body: a sentence, then the ticked apps as JSON a script can read.
  String issueBody(Set<String> ticked) {
    final json = {
      'platform': platform.name,
      'newApps': [
        for (final a in newApps)
          if (ticked.contains(a.id))
            {
              'name': a.name,
              'processNames': _names([
                for (final p in a.programs)
                  if (p.ticked) p.program,
              ]),
              if (a.tags.isNotEmpty) 'tags': a.tags,
            },
      ],
      'edited': [
        for (final a in edited)
          if (ticked.contains(a.id))
            {
              'id': a.id,
              'added': _names([
                for (final p in a.programs)
                  if (p.added && p.ticked) p.program,
              ]),
              'removed': _names([
                for (final p in a.programs)
                  if (!p.added && !p.ticked) p.program,
              ]),
            },
      ],
    };
    return "Apps for Hiddify's app list, sent from the app.\n\n"
        '```json\n${const JsonEncoder.withIndent('  ').convert(json)}\n```\n';
  }

  /// The prefilled new issue on GitHub; nothing is sent until the user submits it there.
  Uri issueUrl(Set<String> ticked) {
    final n = [...newApps, ...edited].where((a) => ticked.contains(a.id)).length;
    return Uri.https('github.com', '/hiddify/app-geo/issues/new', {
      'title': '${platform.name} | $n ${n == 1 ? 'app' : 'apps'}',
      'body': issueBody(ticked),
    });
  }
}
