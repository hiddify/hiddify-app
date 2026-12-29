import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/data/zone_countries.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

/// An address with where it is and whose network it belongs to.
class IpGeo {
  const IpGeo({
    required this.ip,
    this.countryCode = '',
    this.asn = 0,
    this.org = '',
    this.city = '',
    this.region = '',
    this.network = '',
    this.timeZone = '',
    this.registeredCountry = '',
  });

  final String ip;

  /// Lower case, empty when unknown.
  final String countryCode;

  /// 0 when unknown.
  final int asn;
  final String org;

  /// Where the address is, as finely as the lookup tells; empty when unknown.
  final String city;
  final String region;

  /// The network the address is announced in, as 104.28.0.0/16; empty when unknown.
  final String network;

  /// The time zone of the address's place, as Europe/Berlin: a site compares it with the browser's.
  final String timeZone;

  /// Lower case: the country the network is registered in, which may not be where it is.
  final String registeredCountry;

  bool get isV6 => ip.contains(':');

  /// The same network: the same autonomous system, or the same address.
  bool sameNetwork(IpGeo other) => ip == other.ip || (asn != 0 && asn == other.asn);

  IpGeo withGeo(IpGeo? geo) => geo == null
      ? this
      : IpGeo(
          ip: ip,
          countryCode: geo.countryCode,
          asn: geo.asn,
          org: geo.org,
          city: geo.city,
          region: geo.region,
          network: geo.network,
          timeZone: geo.timeZone,
          registeredCountry: geo.registeredCountry,
        );

  /// An answer of ip.sb's GeoIP API (https://api.ip.sb/geoip), or null without an address. It leaves out
  /// the time zone where it does not know the place, as for an anycast address.
  static IpGeo? fromIpSb(Map<String, dynamic> json) {
    final ip = json['ip'];
    if (ip is! String || ip.isEmpty) return null;
    String text(String key) => json[key] is String ? json[key] as String : '';
    final org = text('asn_organization');
    return IpGeo(
      ip: ip,
      countryCode: text('country_code').toLowerCase(),
      asn: (json['asn'] as num?)?.toInt() ?? 0,
      org: org.isNotEmpty ? org : text('organization'),
      timeZone: text('timezone'),
    );
  }

  /// An answer of ipleak.net's JSON API (https://ipleak.net/json/), or null without an address.
  static IpGeo? fromIpLeak(Map<String, dynamic> json) {
    final ip = json['ip'];
    if (ip is! String || ip.isEmpty) return null;
    String text(String key) => json[key] is String ? json[key] as String : '';
    return IpGeo(
      ip: ip,
      countryCode: text('country_code').toLowerCase(),
      asn: (json['as_number'] as num?)?.toInt() ?? 0,
      org: text('isp_name'),
      city: text('city_name'),
      region: text('region_name'),
      network: text('as_network'),
      timeZone: text('time_zone'),
      registeredCountry: text('registered_country_code').toLowerCase(),
    );
  }
}

/// What one check found.
enum LeakVerdict {
  /// Not run yet, or running.
  pending,

  /// Nothing leaks.
  safe,

  /// Something answers from outside the proxy's network, and whether it is the user's own
  /// network cannot be told: the user knows.
  unsure,

  /// The user's own network shows.
  leak,

  /// The check could not run, such as a test server that did not answer.
  unknown;

  /// The worst of [verdicts], for the summary.
  static LeakVerdict worst(Iterable<LeakVerdict> verdicts) {
    if (verdicts.contains(pending)) return pending;
    for (final verdict in [leak, unsure, unknown]) {
      if (verdicts.contains(verdict)) return verdict;
    }
    return safe;
  }
}

/// Why an address counts as safe or not, for its chip.
enum AddressKind {
  /// The proxy's own exit, or its network.
  proxy,

  /// A public DNS service, such as Cloudflare's or Google's, which tells nothing of the user.
  publicDns,

  /// The network of the remote DNS server in the settings: the one the user chose answers.
  configuredDns,

  /// The user's own network: the same network as the address seen without the proxy.
  yours,

  /// In the user's country, by the mobile network, the SIM, the time zone, the region setting or
  /// the language, while the proxy is elsewhere.
  yourCountry,

  /// Neither the proxy's nor known to be the user's.
  other;

  LeakVerdict get verdict => switch (this) {
    proxy || publicDns || configuredDns => LeakVerdict.safe,
    yours || yourCountry => LeakVerdict.leak,
    other => LeakVerdict.unsure,
  };
}

class ClassifiedAddress {
  const ClassifiedAddress(this.geo, this.kind);
  final IpGeo geo;
  final AddressKind kind;
}

/// The DNS servers that resolved the test's names on the device's behalf.
class DnsLeakResult {
  const DnsLeakResult({required this.servers, this.configuredAddress, this.configured});
  final List<ClassifiedAddress> servers;

  /// The remote DNS of the settings, as given there; null where the test does not check it (proxy
  /// mode, whose lookups do not go through it, or the system's resolver).
  final String? configuredAddress;

  /// Where [configuredAddress] is; null when it could not be found.
  final IpGeo? configured;

  /// Whether the DNS server of the settings answered any of the test's names; null when that can
  /// not be told. When it did not, a fallback did: the core tries others when it fails.
  bool? get configuredAnswered =>
      configured == null || servers.isEmpty ? null : servers.any((s) => s.kind == AddressKind.configuredDns);

  LeakVerdict get verdict => servers.isEmpty
      ? LeakVerdict.unknown
      : LeakVerdict.worst([
          ...servers.map((s) => s.kind.verdict),
          // the user's choice is not what answers: they want to know
          if (configuredAnswered == false) LeakVerdict.unsure,
        ]);
}

/// The address WebRTC would hand to sites, per address family; null where UDP of that family does
/// not get out.
class WebRtcLeakResult {
  const WebRtcLeakResult({this.v4, this.v6});
  final ClassifiedAddress? v4;
  final ClassifiedAddress? v6;

  /// No UDP gets out at all: WebRTC has nothing to show, and calls in the browser may not work.
  bool get udpBlocked => v4 == null && v6 == null;

  LeakVerdict get verdict => LeakVerdict.worst([
    for (final probe in [v4, v6])
      if (probe != null) probe.kind.verdict,
  ]);
}

/// The address sites see over each IP version, as ipleak.net's IPv4-only and IPv6-only hosts see
/// it, and which version a client tries first.
class IpFamilyResult {
  const IpFamilyResult({this.v4, this.v6, this.preferred, this.fallback});

  /// Null when no IPv4 gets out through the proxy.
  final IpGeo? v4;

  /// Null when no IPv6 gets out: nothing to leak. Otherwise its kind against the IPv4 exit, the
  /// user's own address and their country: IPv6 that goes around a VPN carrying only IPv4 shows
  /// the user's own network.
  final ClassifiedAddress? v6;

  /// "IPv4" or "IPv6": the version a dual-stack client uses first, and the one it falls back to;
  /// null when it could not be told.
  final String? preferred;
  final String? fallback;

  LeakVerdict get verdict => v4 == null && v6 == null ? LeakVerdict.unknown : v6?.kind.verdict ?? LeakVerdict.safe;
}

/// What a torrent client announced to ipleak.net's tracker for the test's magnet link: the address
/// and port its peers see.
class TorrentPeer {
  const TorrentPeer(this.address, this.port);
  final ClassifiedAddress address;
  final int port;
}

/// What the routing settings send around the proxy, as the core gets them: the sites of the region,
/// and the user's own rules to direct. Nothing is measured: a site reached that way sees the user's
/// own address, and their internet provider sees which sites they are, however clean the other
/// checks are.
class RoutingRisk {
  const RoutingRisk({this.region, this.rules = const []});

  /// The region whose sites go direct; null when none does.
  final Region? region;

  /// The names of the user's own enabled rules that go direct, in the list's order.
  final List<String> rules;

  bool get any => region != null || rules.isNotEmpty;

  LeakVerdict get verdict => any ? LeakVerdict.unsure : LeakVerdict.safe;

  /// The risk of the region and the rule list the core gets, after the kill switch and the profile.
  /// Of the built-in rules only the region one counts: the local network rule reaches the user's own
  /// devices, not sites, and the system rule reaches only the system's own services.
  static RoutingRisk of({required String region, required Iterable<Rule> rules}) {
    final known = Region.values.asNameMap()[region] ?? Region.other;
    final regionless = region.isEmpty || region == Region.other.name;
    final direct = [
      for (final rule in rules)
        if (rule.enabled &&
            (rule.outbound == Outbound.direct || rule.outbound == Outbound.direct_with_fragment) &&
            _applies(rule, regionless: regionless))
          rule,
    ];
    return RoutingRisk(
      // the region rule does nothing while the region is Other: the core drops its rule sets
      region: known != Region.other && direct.any((r) => BuiltinRule.of(r) == BuiltinRule.bypassRegion)
          ? known
          : null,
      rules: [
        for (final rule in direct)
          if (BuiltinRule.of(rule) == null) rule.name,
      ],
    );
  }

  /// Whether the core keeps [rule] (hiddify-core's appRouteRules.add): a rule set of the region is
  /// dropped while there is no region, a rule whose only destination was such a rule set goes with
  /// it, and so does a rule with no condition at all. A rule the core drops sends nothing direct.
  static bool _applies(Rule rule, {required bool regionless}) {
    final ruleSets = rule.ruleSets.where((url) => url.trim().isNotEmpty && !(regionless && url.contains('{region}')));
    final destination =
        rule.domains.isNotEmpty ||
        rule.domainSuffixes.isNotEmpty ||
        rule.domainKeywords.isNotEmpty ||
        rule.domainRegexes.isNotEmpty ||
        rule.ipCidrs.isNotEmpty;
    if (rule.ruleSets.isNotEmpty && ruleSets.isEmpty && !destination) return false;
    return destination ||
        ruleSets.isNotEmpty ||
        rule.sourceIpCidrs.isNotEmpty ||
        rule.portRanges.isNotEmpty ||
        rule.sourcePortRanges.isNotEmpty ||
        rule.processNames.isNotEmpty ||
        rule.processPaths.isNotEmpty ||
        rule.packageNames.isNotEmpty ||
        rule.network != Network.all ||
        rule.protocols.isNotEmpty;
  }
}

/// One run of the leak test.
class LeakTestReport {
  const LeakTestReport({
    this.exit = const [],
    this.real,
    this.dns,
    this.dnsError = false,
    this.webRtc,
    this.families,
    this.region = const RegionHints([]),
    this.proxyMode = false,
    this.routing = const RoutingRisk(),
  });

  /// The addresses sites see the device come from, through the proxy.
  final List<IpGeo> exit;

  /// The address seen without the proxy; known in proxy mode only, where the app can go around it.
  final IpGeo? real;

  final DnsLeakResult? dns;

  /// The DNS test server could not be reached.
  final bool dnsError;
  final WebRtcLeakResult? webRtc;

  /// The exit over IPv4 and over IPv6; null until known.
  final IpFamilyResult? families;

  /// The countries the user is likely in or from.
  final RegionHints region;

  /// The proxy or system proxy mode, which covers only apps pointed at it: UDP and the DNS of other
  /// apps go around it.
  final bool proxyMode;

  /// What the routing settings send around the proxy, as they were when the run started.
  final RoutingRisk routing;

  /// The IANA time zone to set on the device for it to match the exit, as Europe/Berlin; null when it
  /// already does, and where that can not be told: no lookup knew the exit's zone, the exits are in
  /// different places (IPv4 and IPv6, or IPv6 going around the proxy), or the device's own zone is not
  /// known by an IANA name (Windows' names cover many zones) and its country does not tell either.
  String? get suggestedTimeZone {
    final device = region.timeZone;
    if (device == null) return null;
    String current(String zone) => zoneCurrentNames[zone] ?? zone;
    final zones = {for (final e in exit) if (e.timeZone.isNotEmpty) current(e.timeZone)};
    final countries = {for (final e in exit) if (e.countryCode.isNotEmpty) e.countryCode};
    if (zones.length != 1 || countries.length > 1) return null;
    final zone = zones.single;
    if (device.contains('/') || device == 'UTC' || zoneCountries.containsKey(device)) {
      return current(device) == zone ? null : zone;
    }
    final (deviceCountry, zoneCountry) = (windowsZoneCountries[device], zoneCountries[zone]);
    return deviceCountry == null || zoneCountry == null || deviceCountry == zoneCountry ? null : zone;
  }

  LeakVerdict get dnsVerdict => dnsError ? LeakVerdict.unknown : dns?.verdict ?? LeakVerdict.pending;
  LeakVerdict get webRtcVerdict => webRtc?.verdict ?? LeakVerdict.pending;
  LeakVerdict get ipv6Verdict => families?.verdict ?? LeakVerdict.pending;

  LeakTestReport copyWith({
    List<IpGeo>? exit,
    IpGeo? real,
    DnsLeakResult? dns,
    bool? dnsError,
    WebRtcLeakResult? webRtc,
    IpFamilyResult? families,
    RegionHints? region,
  }) => LeakTestReport(
    exit: exit ?? this.exit,
    real: real ?? this.real,
    dns: dns ?? this.dns,
    dnsError: dnsError ?? this.dnsError,
    webRtc: webRtc ?? this.webRtc,
    families: families ?? this.families,
    region: region ?? this.region,
    proxyMode: proxyMode,
    routing: routing,
  );
}
