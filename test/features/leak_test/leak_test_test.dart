import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/leak_test/data/leak_test_service.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/data/stun_client.dart';
import 'package:hiddify/features/leak_test/data/zone_countries.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/features/leak_test/notifier/leak_test_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

Uint8List _response({required Uint8List transaction, required List<int> attribute, int type = 0x0101}) {
  final header = BytesBuilder()
    ..add([type >> 8, type & 0xff, attribute.length >> 8, attribute.length & 0xff])
    ..add([0x21, 0x12, 0xA4, 0x42])
    ..add(transaction)
    ..add(attribute);
  return header.toBytes();
}

void main() {
  final transaction = Uint8List.fromList(List.generate(12, (i) => i + 1));

  group('STUN binding response', () {
    test('reads an XOR-MAPPED-ADDRESS of IPv4', () {
      // 203.0.113.7:54321 xor the magic cookie
      const port = 54321 ^ 0x2112;
      final ip = [203 ^ 0x21, 0 ^ 0x12, 113 ^ 0xA4, 7 ^ 0x42];
      final data = _response(
        transaction: transaction,
        attribute: [0x00, 0x20, 0x00, 0x08, 0x00, 0x01, port >> 8, port & 0xff, ...ip],
      );
      expect(StunClient.parseBindingResponse(data, transaction), InternetAddress('203.0.113.7'));
    });

    test('reads an XOR-MAPPED-ADDRESS of IPv6', () {
      final address = InternetAddress('2001:db8::42').rawAddress;
      final key = [0x21, 0x12, 0xA4, 0x42, ...transaction];
      final data = _response(
        transaction: transaction,
        attribute: [
          0x00, 0x20, 0x00, 0x14, 0x00, 0x02, 0x00, 0x00, //
          for (var i = 0; i < 16; i++) address[i] ^ key[i],
        ],
      );
      expect(StunClient.parseBindingResponse(data, transaction), InternetAddress('2001:db8::42'));
    });

    test('falls back to MAPPED-ADDRESS', () {
      final data = _response(
        transaction: transaction,
        attribute: [0x00, 0x01, 0x00, 0x08, 0x00, 0x01, 0x12, 0x34, 198, 51, 100, 9],
      );
      expect(StunClient.parseBindingResponse(data, transaction), InternetAddress('198.51.100.9'));
    });

    test('ignores another transaction and error responses', () {
      final attribute = [0x00, 0x01, 0x00, 0x08, 0x00, 0x01, 0x12, 0x34, 198, 51, 100, 9];
      final other = Uint8List.fromList(List.filled(12, 9));
      expect(StunClient.parseBindingResponse(_response(transaction: other, attribute: attribute), transaction), isNull);
      expect(
        StunClient.parseBindingResponse(
          _response(transaction: transaction, attribute: attribute, type: 0x0111),
          transaction,
        ),
        isNull,
      );
      expect(StunClient.parseBindingResponse(Uint8List(8), transaction), isNull);
    });
  });

  group('classify', () {
    const exit = [IpGeo(ip: '203.0.113.7', countryCode: 'de', asn: 24940, org: 'Hetzner')];
    const real = IpGeo(ip: '198.51.100.9', countryCode: 'ir', asn: 58224, org: 'TCI');

    test('the proxy and its network are safe', () {
      expect(LeakTestService.classify(exit.first, exit: exit), AddressKind.proxy);
      expect(
        LeakTestService.classify(
          const IpGeo(ip: '203.0.113.8', countryCode: 'fi', asn: 24940),
          exit: exit,
        ),
        AddressKind.proxy,
      );
    });

    test("the address seen around the proxy is the user's", () {
      expect(
        LeakTestService.classify(
          const IpGeo(ip: '198.51.100.20', asn: 58224),
          exit: exit,
          real: real,
        ),
        AddressKind.yours,
      );
    });

    test('a public DNS service tells nothing, but only as a resolver', () {
      const google = IpGeo(ip: '172.253.0.1', countryCode: 'us', asn: 15169);
      expect(LeakTestService.classify(google, exit: exit, resolver: true), AddressKind.publicDns);
      expect(LeakTestService.classify(google, exit: exit), AddressKind.other);
    });

    test("the user's country leaks, unless the proxy is there too", () {
      const home = IpGeo(ip: '5.200.0.1', countryCode: 'ir', asn: 12880);
      expect(
        LeakTestService.classify(home, exit: exit, homeCountries: {'ir', 'de'}, resolver: true),
        AddressKind.yourCountry,
      );
      const iranExit = [IpGeo(ip: '2.144.0.1', countryCode: 'ir', asn: 44244)];
      expect(LeakTestService.classify(home, exit: iranExit, homeCountries: {'ir'}, resolver: true), AddressKind.proxy);
    });

    test('anything else is for the user to judge', () {
      const elsewhere = IpGeo(ip: '192.0.2.1', countryCode: 'nl', asn: 1136);
      expect(LeakTestService.classify(elsewhere, exit: exit, resolver: true), AddressKind.other);
    });
  });

  group('the DNS server of the settings', () {
    const exit = [IpGeo(ip: '203.0.113.7', countryCode: 'de', asn: 24940, org: 'Hetzner')];
    const mine = IpGeo(ip: '94.140.14.14', countryCode: 'cy', asn: 212772, org: 'AdGuard');
    const google = IpGeo(ip: '172.253.0.1', countryCode: 'us', asn: 15169);
    ClassifiedAddress resolver(IpGeo geo) =>
        ClassifiedAddress(geo, LeakTestService.classify(geo, exit: exit, resolver: true, configuredDns: mine));

    test("its network answering is the user's choice, and safe", () {
      final result = DnsLeakResult(
        servers: [resolver(const IpGeo(ip: '94.140.15.1', asn: 212772))],
        configuredAddress: 'https://dns.adguard-dns.com/dns-query',
        configured: mine,
      );
      expect(result.servers.single.kind, AddressKind.configuredDns);
      expect(result.configuredAnswered, true);
      expect(result.verdict, LeakVerdict.safe);
    });

    test('a fallback answering in its place is for the user to know (hiddify-app#2682)', () {
      final result = DnsLeakResult(
        servers: [resolver(google)],
        configuredAddress: 'https://dns.adguard-dns.com/dns-query',
        configured: mine,
      );
      expect(result.servers.single.kind, AddressKind.publicDns);
      expect(result.configuredAnswered, false);
      expect(result.verdict, LeakVerdict.unsure);
    });

    test('not checked when it can not be found', () {
      final result = DnsLeakResult(servers: [resolver(google)], configuredAddress: 'https://dns.example/dns-query');
      expect(result.configuredAnswered, isNull);
      expect(result.verdict, LeakVerdict.safe);
    });

    test('its host, from every way the settings give it', () {
      expect(LeakTestService.dnsHost('https://dns.example/dns-query'), 'dns.example');
      expect(LeakTestService.dnsHost('tls://1.1.1.1'), '1.1.1.1');
      expect(LeakTestService.dnsHost('8.8.8.8'), '8.8.8.8');
      expect(LeakTestService.dnsHost('tcp://[2606:4700::1111]:53'), '2606:4700::1111');
      expect(LeakTestService.dnsHost('local'), isNull);
      expect(LeakTestService.dnsHost(''), isNull);
    });

    test('the query the lookups send through the local proxy', () {
      final query = LeakTestService.dnsQuery('a1.b.bash.ws', 0x1234);
      expect(query.sublist(0, 12), [0x12, 0x34, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0]);
      expect(query.sublist(12), [2, 97, 49, 1, 98, 4, 98, 97, 115, 104, 2, 119, 115, 0, 0, 1, 0, 1]);
      final reply = Uint8List.fromList([0x12, 0x34, 0x81, 0x80, ...List.filled(8, 0)]);
      expect(LeakTestService.isDnsReply(reply, 0x1234), true);
      expect(LeakTestService.isDnsReply(reply, 0x1235), false);
      expect(LeakTestService.isDnsReply(query, 0x1234), false, reason: 'a query is no reply');
    });
  });

  test('the worst verdict wins, and a running check holds the summary', () {
    expect(LeakVerdict.worst([LeakVerdict.safe, LeakVerdict.unsure]), LeakVerdict.unsure);
    expect(LeakVerdict.worst([LeakVerdict.unknown, LeakVerdict.leak]), LeakVerdict.leak);
    expect(LeakVerdict.worst([LeakVerdict.leak, LeakVerdict.pending]), LeakVerdict.pending);
    expect(const WebRtcLeakResult().verdict, LeakVerdict.safe);
    expect(const DnsLeakResult(servers: []).verdict, LeakVerdict.unknown);
  });

  group('region hints', () {
    test('the language counts only where nothing else names a country', () {
      const alone = RegionHints([RegionHint(RegionSource.language, 'us')]);
      expect(alone.countries, {'us'});
      const withOthers = RegionHints([
        RegionHint(RegionSource.network, 'ir'),
        RegionHint(RegionSource.timeZone, 'ir'),
        RegionHint(RegionSource.language, 'us'),
      ]);
      expect(withOthers.countries, {'ir'});
      expect(withOthers.primary, 'ir');
      expect(withOthers.sourcesOf('ir'), [RegionSource.network, RegionSource.timeZone]);
    });

    test('the most agreed country leads, the network first on a tie', () {
      const abroad = RegionHints([
        RegionHint(RegionSource.network, 'de'),
        RegionHint(RegionSource.sim, 'ir'),
        RegionHint(RegionSource.setting, 'ir'),
      ]);
      expect(abroad.primary, 'ir');
      expect(abroad.countries, {'de', 'ir'});
      const tie = RegionHints([RegionHint(RegionSource.network, 'de'), RegionHint(RegionSource.sim, 'ir')]);
      expect(tie.primary, 'de');
      expect(const RegionHints([]).primary, isNull);
    });

    test('time zones name their country, in IANA and Windows names', () {
      expect(zoneCountries['Asia/Tehran'], 'ir');
      expect(zoneCountries['Asia/Calcutta'], 'in'); // an old name
      expect(windowsZoneCountries['Iran Standard Time'], 'ir');
      expect(windowsZoneCountries['China Standard Time'], 'cn');
      // shared by many countries: no guess
      expect(windowsZoneCountries['W. Europe Standard Time'], isNull);
    });
  });

  group('ipleak.net', () {
    test('its JSON gives the address with its place and network', () {
      final geo = IpGeo.fromIpLeak({
        'as_number': 13335,
        'isp_name': 'Cloudflare, Inc.',
        'as_network': '104.28.0.0/16',
        'country_code': 'DE',
        'registered_country_code': 'US',
        'region_name': 'Hesse',
        'city_name': 'Frankfurt am Main',
        'postal_code': null,
        'time_zone': 'Europe/Berlin',
        'ip': '104.28.197.13',
      })!;
      expect(geo.ip, '104.28.197.13');
      expect(geo.countryCode, 'de');
      expect(geo.registeredCountry, 'us');
      expect(geo.asn, 13335);
      expect(geo.org, 'Cloudflare, Inc.');
      expect(geo.network, '104.28.0.0/16');
      expect(geo.city, 'Frankfurt am Main');
      expect(geo.region, 'Hesse');
      expect(geo.timeZone, 'Europe/Berlin');
      expect(IpGeo.fromIpLeak({'country_code': 'DE'}), isNull);
    });

    test('the details carry over a lookup', () {
      const looked = IpGeo(ip: 'x', countryCode: 'de', asn: 1, city: 'Berlin', network: '1.0.0.0/8', timeZone: 'Z');
      final geo = const IpGeo(ip: '1.2.3.4').withGeo(looked);
      expect((geo.ip, geo.city, geo.network, geo.timeZone), ('1.2.3.4', 'Berlin', '1.0.0.0/8', 'Z'));
    });

    test('the IP version tried first', () {
      expect(LeakTestService.parseIpLayer('{"iplayer":"IPv6"}'), 'IPv6');
      expect(LeakTestService.parseIpLayer('{"iplayer":"IPv4"}'), 'IPv4');
      expect(LeakTestService.parseIpLayer('{"iplayer":"x"}'), isNull);
      expect(LeakTestService.parseIpLayer('<html>'), isNull);
    });

    test('the resolvers of its DNS test', () {
      expect(LeakTestService.parseIpLeakDns('{"session":"d9b4","ip":{"172.71.168.42":1,"2a06:98c0::1":3,"junk":1}}'), [
        '172.71.168.42',
        '2a06:98c0::1',
      ]);
      expect(LeakTestService.parseIpLeakDns('{"session":"d9b4","ip":{}}'), isEmpty);
      expect(LeakTestService.parseIpLeakDns('not json'), isNull);
    });

    test('the announces of its torrent detection page', () {
      final html = [
        "<div class='docs_center'>Add <a class='link_button' href='magnet:?xt=urn:btih:cfb7'>this Magnet Link</a>",
        "</div><table class='properties details width70p'><tbody>",
        "<tr><td>Sat, 05 Dec 2026 08:58:57 +0000</td><td class='nowrap'>IP: <a class='digital' rel='nofollow' ",
        "href='/2a09:bac1:1e40:8::3a0:2b'>2a09:bac1:1e40:8::3a0:2b</a>, Port: <b>51413</b></td></tr>",
        "<tr><td>Sat, 05 Dec 2026 08:59:07 +0000</td><td class='nowrap'>IP: <a class='digital' rel='nofollow' ",
        "href='/203.0.113.7'>203.0.113.7</a>, Port: <b>6881</b></td></tr>",
        "<tr><td>again</td><td class='nowrap'>IP: <a class='digital' rel='nofollow' ",
        "href='/203.0.113.7'>203.0.113.7</a>, Port: <b>6881</b></td></tr></tbody></table>",
      ].join();
      expect(LeakTestService.parseTorrentPeers(html), [
        (ip: '2a09:bac1:1e40:8::3a0:2b', port: 51413),
        (ip: '203.0.113.7', port: 6881),
      ]);
      expect(LeakTestService.parseTorrentPeers('No data just now from the above magnet url.'), isEmpty);
    });

    test('the magnet link names only its tracker', () {
      final hash = LeakTestService.randomHex(40);
      expect(hash, matches(RegExp(r'^[0-9a-f]{40}$')));
      expect(
        LeakTestService.torrentMagnet(hash),
        'magnet:?xt=urn:btih:$hash&tr=https://ipleak.net/announce.php%3Fh%3D$hash&dn=ipleak.net+torrent+detection',
      );
    });
  });

  group('the suggested time zone', () {
    String? suggest(String? device, List<IpGeo> exit) =>
        LeakTestReport(exit: exit, region: RegionHints(const [], timeZone: device)).suggestedTimeZone;
    IpGeo at(String zone, String country, {String ip = '1.1.1.1'}) =>
        IpGeo(ip: ip, countryCode: country, timeZone: zone);
    final berlin = at('Europe/Berlin', 'de');

    test("is the exit's where the device's differs, in the same country too", () {
      expect(suggest('Asia/Tehran', [berlin]), 'Europe/Berlin');
      expect(suggest('America/New_York', [at('America/Los_Angeles', 'us')]), 'America/Los_Angeles');
      expect(suggest('UTC', [berlin]), 'Europe/Berlin');
      expect(suggest('Europe/Oslo', [berlin]), 'Europe/Berlin');
    });

    test('is none where they match, by an old name too', () {
      expect(suggest('Europe/Berlin', [berlin]), isNull);
      expect(suggest('Asia/Calcutta', [at('Asia/Kolkata', 'in')]), isNull);
      expect(suggest('Asia/Kolkata', [at('Asia/Calcutta', 'in')]), isNull);
    });

    test('is none where it can not be told', () {
      expect(suggest(null, [berlin]), isNull);
      expect(suggest('Asia/Tehran', []), isNull);
      expect(suggest('Asia/Tehran', [at('', 'de')]), isNull);
      // IPv4 and IPv6 leave from different places
      expect(suggest('Asia/Tehran', [berlin, at('Europe/London', 'gb', ip: '2a00::1')]), isNull);
      expect(suggest('Asia/Tehran', [berlin, at('', 'gb', ip: '2a00::1')]), isNull);
    });

    test("compares countries for Windows' names", () {
      expect(suggest('Iran Standard Time', [berlin]), 'Europe/Berlin');
      expect(suggest('Iran Standard Time', [at('Asia/Tehran', 'ir')]), isNull);
      // used by many countries: it may be the exit's own
      expect(suggest('W. Europe Standard Time', [berlin]), isNull);
    });
  });

  test("ip.sb's JSON gives the time zone where it knows the place", () {
    final geo = IpGeo.fromIpSb({
      'ip': '192.0.2.1',
      'country_code': 'DE',
      'asn': 64500,
      'asn_organization': '',
      'organization': 'Example',
      'timezone': 'Europe/Berlin',
    })!;
    expect((geo.countryCode, geo.asn, geo.org, geo.timeZone), ('de', 64500, 'Example', 'Europe/Berlin'));
    expect(IpGeo.fromIpSb({'ip': '192.0.2.1'})!.timeZone, isEmpty);
    expect(IpGeo.fromIpSb({}), isNull);
  });

  group('IPv6 exit', () {
    const v4 = IpGeo(ip: '203.0.113.7', countryCode: 'de', asn: 24940);
    const home = {'ir'};

    IpFamilyResult families(IpGeo? v6, {IpGeo? real}) => IpFamilyResult(
      v4: v4,
      v6: v6 == null
          ? null
          : ClassifiedAddress(v6, LeakTestService.classify(v6, exit: [v4], real: real, homeCountries: home)),
    );

    test('no IPv6 out is nothing to leak', () {
      expect(families(null).verdict, LeakVerdict.safe);
    });

    test("IPv6 from the proxy's network is safe", () {
      expect(families(const IpGeo(ip: '2a01:4f8::1', countryCode: 'de', asn: 24940)).verdict, LeakVerdict.safe);
    });

    test('IPv6 around the proxy leaks the user', () {
      const real = IpGeo(ip: '198.51.100.9', countryCode: 'ir', asn: 58224);
      expect(
        families(
          const IpGeo(ip: '2a01:5ec0::9', countryCode: 'ir', asn: 58224),
          real: real,
        ).v6!.kind,
        AddressKind.yours,
      );
      expect(families(const IpGeo(ip: '2a01:5ec0::9', countryCode: 'ir', asn: 1)).verdict, LeakVerdict.leak);
      expect(families(const IpGeo(ip: '2001:db8::9', countryCode: 'nl', asn: 1)).verdict, LeakVerdict.unsure);
    });

    test('neither version answering is unknown', () {
      expect(const IpFamilyResult().verdict, LeakVerdict.unknown);
    });
  });

  group('routing risk', () {
    Rule rule(String name, Outbound outbound, {bool enabled = true}) =>
        Rule(name: name, outbound: outbound, enabled: enabled, domainSuffixes: ['$name.example']);
    Rule builtin(BuiltinRule builtin, {bool enabled = true}) => builtin.rule..enabled = enabled;

    test('nothing goes direct but the local network: no risk', () {
      final risk = RoutingRisk.of(
        region: 'other',
        rules: [builtin(BuiltinRule.bypassLan), rule('proxied', Outbound.proxy), rule('ads', Outbound.block)],
      );
      expect(risk.any, false);
      expect(risk.verdict, LeakVerdict.safe);
    });

    test('the region rule on, with a region, sends its sites direct', () {
      final risk = RoutingRisk.of(
        region: 'ir',
        rules: [builtin(BuiltinRule.bypassLan), builtin(BuiltinRule.bypassRegion)],
      );
      expect(risk.region, Region.ir);
      expect(risk.rules, isEmpty);
      expect(risk.verdict, LeakVerdict.unsure);
    });

    test('the region rule switched off, or the region Other, sends nothing direct', () {
      expect(RoutingRisk.of(region: 'ir', rules: [builtin(BuiltinRule.bypassRegion, enabled: false)]).any, false);
      // the kill switch sets the region to Other and drops the rule
      expect(RoutingRisk.of(region: 'other', rules: [builtin(BuiltinRule.bypassRegion)]).any, false);
      expect(RoutingRisk.of(region: 'ir', rules: []).any, false);
    });

    test("the user's own enabled direct rules count, in order; disabled ones and the system rule do not", () {
      final risk = RoutingRisk.of(
        region: 'cn',
        rules: [
          rule('bank', Outbound.direct),
          rule('off', Outbound.direct, enabled: false),
          builtin(BuiltinRule.systemDirect),
          rule('fragmented', Outbound.direct_with_fragment),
        ],
      );
      expect(risk.region, isNull);
      expect(risk.rules, ['bank', 'fragmented']);
      expect(risk.verdict, LeakVerdict.unsure);
    });

    test('a direct rule the core drops sends nothing direct', () {
      // a copy of the region rule: its rule sets are the region's, which the core drops without one
      Rule copy() => BuiltinRule.bypassRegion.rule
        ..name = 'copy'
        ..enabled = true;
      expect(RoutingRisk.of(region: 'other', rules: [copy()]).any, false);
      expect(RoutingRisk.of(region: 'ir', rules: [copy()]).rules, ['copy']);
      // a destination of its own keeps the rule
      expect(RoutingRisk.of(region: 'other', rules: [copy()..domains.add('bank.example')]).rules, ['copy']);
      // no condition at all
      final empty = Rule(name: 'empty', outbound: Outbound.direct, enabled: true);
      expect(RoutingRisk.of(region: 'ir', rules: [empty]).any, false);
      expect(
        RoutingRisk.of(
          region: 'ir',
          rules: [Rule(name: 'app', outbound: Outbound.direct, enabled: true, packageNames: ['org.example'])],
        ).rules,
        ['app'],
      );
    });

    test('a clean run with a routing risk is unsure, and its measurements stay safe', () {
      const report = LeakTestReport(
        dns: DnsLeakResult(servers: [ClassifiedAddress(IpGeo(ip: '1.1.1.1'), AddressKind.publicDns)]),
        webRtc: WebRtcLeakResult(),
        families: IpFamilyResult(v4: IpGeo(ip: '203.0.113.1')),
        routing: RoutingRisk(region: Region.ir),
      );
      const state = LeakTestState(report: report);
      expect(state.measured, LeakVerdict.safe);
      expect(state.verdict, LeakVerdict.unsure);
    });
  });
}
