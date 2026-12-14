import 'dart:convert';

import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';

/// Hiddify's app list for one platform (compiled by hiddify/app-geo): common apps with their program names, so
/// users pick an app instead of typing its names. The file layout is in tool/app_list/FORMAT.md.
class HiddifyAppList {
  const HiddifyAppList({required this.platform, required this.version, required this.apps, this.source = ''});

  /// The only layout this app reads; a file with another one is refused, so the copy in use stays.
  static const format = 1;

  final DesktopPlatform platform;

  /// Higher is newer; the app keeps the newer of its bundled and downloaded copies.
  final int version;
  final List<HiddifyApp> apps;

  /// The file as it was read, kept to write the cache unchanged.
  final String source;

  /// Throws [FormatException] for a file that isn't [platform]'s list in a known layout, so a broken or foreign
  /// download never replaces a good copy.
  factory HiddifyAppList.parse(String source, DesktopPlatform platform) {
    final json = jsonDecode(source);
    if (json is! Map<String, dynamic> ||
        json['format'] != format ||
        json['platform'] != platform.name ||
        json['version'] is! int ||
        json['apps'] is! List) {
      throw FormatException('not a ${platform.name} app list of format $format');
    }
    final apps = [for (final a in json['apps'] as List) HiddifyApp.fromJson(a as Map<String, dynamic>)];
    final ids = <String>{};
    for (final app in apps) {
      if (!ids.add(app.id)) throw FormatException('duplicate app id ${app.id}');
    }
    return HiddifyAppList(platform: platform, version: json['version'] as int, apps: apps, source: source);
  }

  HiddifyApp? byId(String id) {
    for (final app in apps) {
      if (app.id == id) return app;
    }
    return null;
  }
}

/// One app of Hiddify's list, on the list's platform.
class HiddifyApp {
  const HiddifyApp({
    required this.id,
    required this.name,
    this.tags = const [],
    this.icon = '',
    this.processNames = const [],
    this.bundleIds = const [],
    this.flatpakIds = const [],
    this.snapNames = const [],
    this.sites = const [],
  });

  /// From the app's file name in app-geo (`telegram`): it never changes, even when [name] does.
  final String id;
  final String name;
  final List<String> tags;

  /// Base64 of an SVG or a PNG; empty when there is none yet.
  final String icon;

  /// Program names, matched in any folder.
  final List<String> processNames;

  /// macOS: tells whether the app is installed.
  final List<String> bundleIds;

  /// Linux.
  final List<String> flatpakIds;
  final List<String> snapNames;

  /// iOS: what the app is routed by, since iPhone doesn't let apps see each other: its sites and IP addresses.
  final List<DesktopAppProgram> sites;

  factory HiddifyApp.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      throw const FormatException('an app needs an id and a name');
    }
    List<String> strings(Object? v) => v is List
        ? [
            for (final e in v)
              if (e is String && e.isNotEmpty) e,
          ]
        : const [];
    return HiddifyApp(
      id: id,
      name: name,
      tags: strings(json['tags']),
      icon: json['icon'] is String ? json['icon'] as String : '',
      processNames: strings(json['processNames']),
      bundleIds: strings(json['bundleIds']),
      flatpakIds: strings(json['flatpakIds']),
      snapNames: strings(json['snapNames']),
      sites: [
        for (final (key, kind) in const [
          ('domains', ProgramKind.domain),
          ('domainSuffixes', ProgramKind.domainSuffix),
          ('domainKeywords', ProgramKind.domainKeyword),
          ('domainRegexes', ProgramKind.domainRegex),
          ('ipCidrs', ProgramKind.ipCidr),
        ])
          for (final v in strings(json[key])) DesktopAppProgram(v, kind),
      ],
    );
  }

  /// What a pick routes: process names, matched in any folder; on iOS the sites and IP addresses.
  List<DesktopAppProgram> get programs => [
    for (final n in processNames) DesktopAppProgram(n, ProgramKind.name),
    ...sites,
  ];
}
