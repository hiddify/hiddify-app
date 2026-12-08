import 'dart:convert';

import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

/// Desktop App-based routing's Export file. It keeps Android's `include` / `exclude` keys (empty here: desktop has no
/// package names), so an Android build reading it imports nothing and keeps working, and adds `desktopApps`:
/// - `picks`: per mode, the picked ids; ids of Hiddify's list are the same on every platform, so a file from another
///   platform picks the same apps;
/// - `custom`: the user's own apps, each with its platform (only this platform's are shown);
/// - `edits`: programs the user added to or unticked in apps that aren't theirs, and their tags.
class DesktopAppBackup {
  const DesktopAppBackup({this.picks = const {}, this.custom = const [], this.edits = const []});

  static const key = 'desktopApps';
  static const version = 1;

  final Map<AppProxyMode, List<String>> picks;
  final List<CustomAppEntry> custom;
  final List<AppEditEntry> edits;

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'include': const {'selected': <String>[], 'deselected': <String>[]},
    'exclude': const {'selected': <String>[], 'deselected': <String>[]},
    key: {
      'version': version,
      'picks': {for (final mode in AppProxyMode.values) mode.name: picks[mode] ?? const <String>[]},
      'custom': [
        for (final c in custom)
          {
            'id': c.id,
            'name': c.name,
            'platform': c.platform.name,
            'programs': [for (final p in c.programs) p.toJson()],
            'tags': c.tags,
          },
      ],
      'edits': [
        for (final e in edits)
          {
            'appId': e.appId,
            'added': [for (final p in e.added) p.toJson()],
            'removed': e.removed,
            'tags': ?e.tags,
          },
      ],
    },
  });

  /// Throws [FormatException] for text that isn't an Export file with desktop apps in it.
  factory DesktopAppBackup.decode(String source) {
    final json = jsonDecode(source);
    final apps = json is Map ? json[key] : null;
    if (apps is! Map || apps['version'] != version) throw const FormatException('no desktop apps in this file');
    List<String> strings(Object? v) => [
      if (v is List)
        for (final e in v)
          if (e is String) e,
    ];
    List<DesktopAppProgram> programs(Object? v) => [
      if (v is List)
        for (final e in v)
          if (e is Map) DesktopAppProgram.fromJson(e.cast()),
    ];
    final now = DateTime.now();
    final picks = apps['picks'] is Map ? apps['picks'] as Map : const {};
    return DesktopAppBackup(
      picks: {for (final mode in AppProxyMode.values) mode: strings(picks[mode.name])},
      custom: [
        for (final c in apps['custom'] is List ? apps['custom'] as List : const [])
          if (c is Map && c['id'] is String && c['name'] is String)
            CustomAppEntry(
              id: c['id'] as String,
              name: c['name'] as String,
              platform: DesktopPlatform.values.byName(c['platform'] as String),
              programs: programs(c['programs']),
              tags: strings(c['tags']),
              createdAt: now,
            ),
      ],
      edits: [
        for (final e in apps['edits'] is List ? apps['edits'] as List : const [])
          if (e is Map && e['appId'] is String)
            AppEditEntry(
              appId: e['appId'] as String,
              added: programs(e['added']),
              removed: strings(e['removed']),
              tags: e['tags'] == null ? null : strings(e['tags']),
              editedAt: now,
            ),
      ],
    );
  }
}
