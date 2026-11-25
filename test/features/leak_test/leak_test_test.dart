import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/leak_test/data/leak_test_service.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/data/stun_client.dart';
import 'package:hiddify/features/leak_test/data/zone_countries.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';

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
}
