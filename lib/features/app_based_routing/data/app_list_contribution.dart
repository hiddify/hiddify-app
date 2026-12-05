import 'dart:convert';

import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

/// The apps a user added to a region's auto-selection list and the auto picks they removed, as
/// the file the issues bot takes. The bot reads [kind] and [version] to know the file, and turns
/// it into an issue in hiddify/Android-GFW-Apps; `addedPkgs` and `removedPkgs` are the same keys
/// the GitHub issue body has always carried, so one script reads both.
///
/// Version 1:
///
/// ```json
/// {
///   "kind": "hiddify-app-list",
///   "version": 1,
///   "region": "ir",                      // Region.name
///   "mode": "exclude",                   // AppProxyMode.name: exclude = bypass, include = proxy
///   "addedPkgs": ["ir.example.bank"],    // sorted, no duplicates
///   "removedPkgs": ["com.example.app"],
///   "names": {"ir.example.bank": "Bank"},// the label on the phone, when it has one
///   "app": {"version": "5.9.15", "build": "50915"},
///   "os": {"name": "android", "version": "16"},
///   "createdAt": "2026-12-05T10:00:00.000Z"
/// }
/// ```
class AppListContribution {
  const AppListContribution({
    required this.region,
    required this.mode,
    required this.added,
    required this.removed,
    required this.names,
    required this.appVersion,
    required this.build,
    required this.os,
    required this.osVersion,
    required this.createdAt,
  });

  static const kind = 'hiddify-app-list';
  static const version = 1;

  final Region region;
  final AppProxyMode mode;
  final List<String> added;
  final List<String> removed;

  /// Package name to the app's label; only the listed packages are kept.
  final Map<String, String> names;
  final String appVersion;
  final String build;
  final String os;
  final String osVersion;
  final DateTime createdAt;

  /// `hiddify-apps-ir-exclude.json`: the bot also knows the file by this prefix.
  String get fileName => 'hiddify-apps-${region.name}-${mode.name}.json';

  Map<String, Object?> toJson() {
    final addedPkgs = ({...added}.toList()..sort());
    final removedPkgs = ({...removed}.toList()..sort());
    final listed = {...addedPkgs, ...removedPkgs};
    return {
      'kind': kind,
      'version': version,
      'region': region.name,
      'mode': mode.name,
      'addedPkgs': addedPkgs,
      'removedPkgs': removedPkgs,
      'names': {
        for (final pkg in listed)
          if (names[pkg] case final name? when name.trim().isNotEmpty && name != pkg) pkg: name.trim(),
      },
      'app': {'version': appVersion, 'build': build},
      'os': {'name': os, 'version': osVersion},
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// What goes with the file as its caption, in English for the team, the way an issue opens:
  /// what it is, the counts and the build. Short of Telegram's 1024-character caption limit.
  String caption() {
    final counts = [
      if (added.isNotEmpty) '${{...added}.length} added',
      if (removed.isNotEmpty) '${{...removed}.length} removed',
    ].join(' · ');
    return '#apps App list for auto selection: ${region.name} · ${mode.name}\n'
        '$counts\n'
        'Hiddify $appVersion ($build) · $os $osVersion';
  }
}
