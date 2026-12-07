import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

/// What desktop App-based routing stores and finds, put together at connect.
class DesktopAppRoutingState {
  const DesktopAppRoutingState({
    required this.platform,
    required this.list,
    this.pickedIds = const {},
    this.edits = const {},
    this.customApps = const {},
    this.installed = const {},
  });

  final DesktopPlatform platform;
  final HiddifyAppList list;
  final Set<String> pickedIds;
  final Map<String, AppEditEntry> edits;
  final Map<String, CustomAppEntry> customApps;

  /// Installed apps the list lacks, by scan key: their program names from the scan.
  final Map<String, List<DesktopAppProgram>> installed;

  /// An app's programs as the user has them: its own (from the list, the custom app or the scan), plus the ones
  /// the user added, minus the ones they unticked.
  List<DesktopAppProgram> programsOf(String id) {
    final edit = edits[id];
    final own = list.byId(id)?.programs ?? customApps[id]?.programs ?? installed[id] ?? const [];
    final removed = edit?.removed.toSet() ?? const {};
    return {
      for (final p in own)
        if (!removed.contains(p.value)) p,
      ...?edit?.added,
    }.toList();
  }
}

/// The route rules for desktop App-based routing in [mode], to go before the user's own rules (as on Android,
/// where App-based routing works below every rule).
///
/// Exclude sends the picked apps' programs direct. The core ANDs the conditions inside one rule, so names, paths
/// and Linux Flatpak ids each get their own rule. Include needs the core's inverted "name or path" rule and is
/// not built yet: it returns no rules.
List<Rule> desktopAppRules(AppProxyMode? mode, DesktopAppRoutingState state) {
  if (mode != AppProxyMode.exclude || state.pickedIds.isEmpty) return const [];
  final names = <String>{};
  final paths = <String>{};
  final packages = <String>{};
  for (final id in state.pickedIds) {
    for (final p in state.programsOf(id)) {
      (p.kind == ProgramKind.name ? names : paths).add(p.value);
    }
    if (state.platform == DesktopPlatform.linux) packages.addAll(state.list.byId(id)?.flatpakIds ?? const []);
  }
  Rule rule(String name) => Rule(listOrder: 0, enabled: true, name: name, outbound: Outbound.direct);
  return [
    if (names.isNotEmpty) rule('App-based routing: names')..processNames.addAll(names),
    if (paths.isNotEmpty) rule('App-based routing: paths')..processPaths.addAll(paths),
    if (packages.isNotEmpty) rule('App-based routing: Flatpak')..packageNames.addAll(packages),
  ];
}
