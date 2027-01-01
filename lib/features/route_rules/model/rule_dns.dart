import 'dart:io';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

/// Why the core can not use the DNS server of a rule (route_rule.proto proxy_dns). The core refuses to start with
/// such a rule, and never asks another server quietly: so the editor does not save one, and a start with one that
/// came in another way (an import, Fake DNS turned on by a profile) names the rule and the reason.
enum RuleDnsProblem {
  /// Not an address with an IP.
  address,

  /// No proxies chosen by name for the rule.
  needsFilter,

  /// Nothing to look up: the rule has no domain.
  needsDomain,

  /// Conditions a DNS query can not be matched on ([ruleDnsConflicts]).
  otherConditions,

  /// Fake DNS answers every name itself.
  fakeDns;

  String present(Translations t, List<RuleEnum> conflicts) {
    final strings = t.pages.settings.routing.routeRule.rule;
    return switch (this) {
      address => strings.proxyDnsInvalid,
      needsFilter => strings.proxyDnsNeedsFilter,
      needsDomain => strings.proxyDnsNeedsDomain,
      otherConditions => strings.proxyDnsOnlyDomains(conditions: conflicts.map((e) => e.present(t)).join(', ')),
      fakeDns => strings.proxyDnsFakeDns,
    };
  }
}

/// Why the DNS server of [rule] can not be used, as the core judges it (hiddify-core appRouteRules.proxyDNS); null when
/// it can, or when the rule has none.
RuleDnsProblem? ruleDnsProblem(Rule rule, {required bool fakeDns}) {
  if (rule.proxyDns.isEmpty) return null;
  if (!isRuleDnsAddress(rule.proxyDns)) return RuleDnsProblem.address;
  if (rule.outbound != Outbound.proxy || rule.proxyFilter.trim().isEmpty) return RuleDnsProblem.needsFilter;
  if (ruleDnsConflicts(rule).isNotEmpty) return RuleDnsProblem.otherConditions;
  if (rule.domains.isEmpty &&
      rule.domainSuffixes.isEmpty &&
      rule.domainKeywords.isEmpty &&
      rule.domainRegexes.isEmpty) {
    return RuleDnsProblem.needsDomain;
  }
  return fakeDns ? RuleDnsProblem.fakeDns : null;
}

/// The conditions of [rule] that do not go with a DNS server of its own.
List<RuleEnum> ruleDnsConflicts(Rule rule) => [
  if (rule.ruleSets.isNotEmpty) RuleEnum.ruleSet,
  if (rule.packageNames.isNotEmpty) RuleEnum.packageName,
  if (rule.processNames.isNotEmpty) RuleEnum.processName,
  if (rule.processPaths.isNotEmpty) RuleEnum.processPath,
  if (rule.network != Network.all) RuleEnum.network,
  if (rule.portRanges.isNotEmpty) RuleEnum.portRange,
  if (rule.sourcePortRanges.isNotEmpty) RuleEnum.sourcePortRange,
  if (rule.protocols.isNotEmpty) RuleEnum.protocol,
  if (rule.ipCidrs.isNotEmpty) RuleEnum.ipCidr,
  if (rule.sourceIpCidrs.isNotEmpty) RuleEnum.sourceIpCidr,
];

/// The first enabled rule of [rules] whose DNS server can not be used, with why.
({Rule rule, RuleDnsProblem problem})? brokenRuleDns(Iterable<Rule> rules, {required bool fakeDns}) {
  for (final rule in rules) {
    if (!rule.enabled) continue;
    if (ruleDnsProblem(rule, fakeDns: fakeDns) case final problem?) return (rule: rule, problem: problem);
  }
  return null;
}

final _address = RegExp(
  r'^(?:(https|h3|tcp|udp|tls|quic)://)?(?:\[([0-9a-f:.]+)\]|([0-9.]+))(?::(\d{1,5}))?(/[^\s%?#]*)?$',
  caseSensitive: false,
);

/// Whether the core takes [value] as the DNS server of a rule: an IP, alone or as an address such as
/// `https://1.1.1.1/dns-query` or `tls://8.8.8.8:853`. A name would need a lookup outside of the rule.
bool isRuleDnsAddress(String value) {
  final address = value.trim();
  // an IPv6 alone needs no brackets
  if (!address.contains('%') && InternetAddress.tryParse(address)?.type == InternetAddressType.IPv6) return true;
  final match = _address.firstMatch(address);
  if (match == null) return false;
  final [scheme, ipv6, ipv4, port, path] = [for (var i = 1; i <= 5; i++) match[i]];
  if (ipv6 != null && InternetAddress.tryParse(ipv6)?.type != InternetAddressType.IPv6) return false;
  if (ipv4 != null && !_isIPv4(ipv4)) return false;
  if (port != null && (int.parse(port) < 1 || int.parse(port) > 65535)) return false;
  return path == null || const {'https', 'h3'}.contains(scheme?.toLowerCase());
}

bool _isIPv4(String value) {
  final parts = value.split('.');
  return parts.length == 4 &&
      parts.every((part) => RegExp(r'^(?:0|[1-9]\d{0,2})$').hasMatch(part) && int.parse(part) < 256);
}
