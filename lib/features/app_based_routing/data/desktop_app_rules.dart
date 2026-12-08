import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

/// The route rules for desktop App-based routing in [mode], to go before the user's own rules (as on Android,
/// where App-based routing works below every rule).
///
/// Exclude sends the picked apps' ticked programs direct. The core ANDs the conditions inside one rule, so names,
/// paths and Linux Flatpak ids each get their own rule. Include needs the core's inverted "name or path" rule and
/// is not built yet: it returns no rules.
List<Rule> desktopAppRules(AppProxyMode? mode, DesktopAppCatalog catalog, Set<String> pickedIds) {
  if (mode != AppProxyMode.exclude || pickedIds.isEmpty) return const [];
  final names = <String>{};
  final paths = <String>{};
  final packages = <String>{};
  for (final id in pickedIds) {
    for (final p in catalog.programsOf(id)) {
      (p.kind == ProgramKind.name ? names : paths).add(p.value);
    }
    if (catalog.platform == DesktopPlatform.linux) packages.addAll(catalog.list.byId(id)?.flatpakIds ?? const []);
  }
  Rule rule(String name) => Rule(listOrder: 0, enabled: true, name: name, outbound: Outbound.direct);
  return [
    if (names.isNotEmpty) rule('App-based routing: names')..processNames.addAll(names),
    if (paths.isNotEmpty) rule('App-based routing: paths')..processPaths.addAll(paths),
    if (packages.isNotEmpty) rule('App-based routing: Flatpak')..packageNames.addAll(packages),
  ];
}
