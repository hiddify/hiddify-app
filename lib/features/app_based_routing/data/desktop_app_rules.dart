import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

/// The route rules for desktop App-based routing in [mode], to go before the user's own rules (as on Android,
/// where App-based routing works below every rule).
///
/// Exclude sends the picked apps' ticked programs direct. The core ANDs the conditions inside one rule, so names,
/// paths and Linux Flatpak ids each get their own rule. Include needs the core's inverted "name or path" rule and
/// is not built yet: it returns no rules. On iOS an app is its sites and IP addresses, one rule per kind as well.
List<Rule> desktopAppRules(AppProxyMode? mode, DesktopAppCatalog catalog, Set<String> pickedIds) {
  if (mode != AppProxyMode.exclude || pickedIds.isEmpty) return const [];
  final byKind = <ProgramKind, Set<String>>{};
  final packages = <String>{};
  for (final id in pickedIds) {
    for (final p in catalog.programsOf(id)) {
      (byKind[p.kind] ??= {}).add(p.value);
    }
    if (catalog.platform == DesktopPlatform.linux) packages.addAll(catalog.list.byId(id)?.flatpakIds ?? const []);
  }
  Rule rule(String name) => Rule(listOrder: 0, enabled: true, name: name, outbound: Outbound.direct);
  Rule? of(ProgramKind kind, List<String> Function(Rule r) field) {
    final values = byKind[kind];
    if (values == null) return null;
    final r = rule('App-based routing: ${kind.name}');
    field(r).addAll(values);
    return r;
  }

  return [
    ?of(ProgramKind.name, (r) => r.processNames),
    ?of(ProgramKind.path, (r) => r.processPaths),
    if (packages.isNotEmpty) rule('App-based routing: Flatpak')..packageNames.addAll(packages),
    ?of(ProgramKind.domain, (r) => r.domains),
    ?of(ProgramKind.domainSuffix, (r) => r.domainSuffixes),
    ?of(ProgramKind.domainKeyword, (r) => r.domainKeywords),
    ?of(ProgramKind.domainRegex, (r) => r.domainRegexes),
    ?of(ProgramKind.ipCidr, (r) => r.ipCidrs),
  ];
}
