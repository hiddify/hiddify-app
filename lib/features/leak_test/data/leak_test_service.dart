import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hiddify/core/http_client/dio_http_client.dart';
import 'package:hiddify/features/leak_test/data/socks_udp.dart';
import 'package:hiddify/features/leak_test/data/stun_client.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/utils/custom_loggers.dart';

/// Runs the leak test's measurements, the ones ipleak.net runs in a browser. Nothing goes to
/// Hiddify: the exit over IPv4 and IPv6, which version comes first, the DNS servers and the torrent
/// client's address are asked of ipleak.net; the DNS test asks bash.ws too, addresses are looked up
/// at ip.sb, and the WebRTC test asks Google's and Cloudflare's STUN servers, as a browser would.
class LeakTestService with InfraLogger {
  LeakTestService(this._http, {StunClient stun = const StunClient()}) : _stun = stun;

  final DioHttpClient _http;
  final StunClient _stun;

  /// Networks of public DNS services: a resolver there tells nothing of the user, whichever country
  /// its anycast address answers from. Cloudflare, Google, Quad9 (and PCH, which runs it), OpenDNS.
  static const publicDnsAsns = {13335, 15169, 19281, 42, 36692};

  static const _dnsNames = 6;
  static const _stepTimeout = Duration(seconds: 12);

  /// The address sites see; through the local proxy in proxy mode, or the VPN.
  Future<IpGeo?> exitAddress(CancelToken cancel) => _geo('https://api.ip.sb/geoip', cancel);

  /// The address sites see over IPv4 alone or IPv6 alone ([v6]), with its place and network, as
  /// ipleak.net's single-version hosts see it; null where that version does not get out.
  Future<IpGeo?> exitAddressOf({required bool v6, required CancelToken cancel}) async {
    try {
      final response = await _http
          .get<String>(
            'https://ipv${v6 ? 6 : 4}.ipleak.net/json/',
            proxyOnly: true,
            cancelToken: cancel,
            responseType: ResponseType.plain,
          )
          .timeout(_stepTimeout);
      return IpGeo.fromIpLeak(jsonDecode(response.data ?? '') as Map<String, dynamic>);
    } catch (e) {
      if (!cancel.isCancelled) loggy.debug('leak test: no IPv${v6 ? 6 : 4} exit', e);
      return null;
    }
  }

  /// The IP version a client tries first where both get out, and the one it falls back to, as
  /// ipleak.net's dual-stack host and then its fallback host of the other version see them.
  Future<({String? preferred, String? fallback})> ipVersions(CancelToken cancel) async {
    final preferred = await _ipLayer('https://ipleak.net/iplayer/', cancel);
    if (preferred == null) return (preferred: null, fallback: null);
    final fallback = await _ipLayer('https://fallback-${preferred.toLowerCase()}.ipleak.net/iplayer/', cancel);
    return (preferred: preferred, fallback: fallback);
  }

  Future<String?> _ipLayer(String url, CancelToken cancel) async {
    try {
      final response = await _http
          .get<String>(url, proxyOnly: true, cancelToken: cancel, responseType: ResponseType.plain)
          .timeout(_stepTimeout);
      return parseIpLayer(response.data ?? '');
    } catch (e) {
      if (!cancel.isCancelled) loggy.debug('leak test: no answer from $url', e);
      return null;
    }
  }

  /// "IPv4" or "IPv6" from ipleak.net's {"iplayer":"IPv6"}; null for anything else.
  @visibleForTesting
  static String? parseIpLayer(String body) {
    try {
      final layer = (jsonDecode(body) as Map<String, dynamic>)['iplayer'];
      return const {'IPv4', 'IPv6'}.contains(layer) ? layer as String : null;
    } catch (_) {
      return null;
    }
  }

  /// The address seen around the local proxy: in proxy mode, and on Android, which leaves the app
  /// out of its VPN; elsewhere the VPN carries the app's own requests too.
  Future<IpGeo?> realAddress(CancelToken cancel) => _geo('https://api.ip.sb/geoip', cancel, direct: true);

  Future<IpGeo?> lookup(String ip, CancelToken cancel) => _geo('https://api.ip.sb/geoip/$ip', cancel);

  /// The DNS servers that resolve names for this device, and the addresses the test server saw
  /// the device come from.
  ///
  /// Each name is new, so no cache has it: whoever resolves it shows at bash.ws. The names are
  /// looked up by the system, as other apps do (VPN mode only: in proxy mode the system's lookups
  /// go around the proxy, as do every app's that is not pointed at it), and fetched over HTTP, so
  /// a VPN that answers lookups with fake addresses has the proxy resolve them.
  ///
  /// With [socks] (Android, which leaves the app out of its VPN), the lookups go through the local
  /// proxy's UDP relay instead: the core takes every DNS query it sees to its own DNS, whatever
  /// address it was sent to, as it takes the other apps' through the VPN. Without them, only the
  /// proxy server's own resolver showed, never the DNS server of the settings.
  Future<({List<IpGeo> servers, List<IpGeo> seen})> dnsServers(
    CancelToken cancel, {
    required bool lookups,
    LocalSocks? socks,
  }) async {
    final id =
        (await _http
                .get<String>(
                  'https://bash.ws/id',
                  proxyOnly: true,
                  cancelToken: cancel,
                  responseType: ResponseType.plain,
                )
                .timeout(_stepTimeout))
            .data
            ?.trim();
    if (id == null || !RegExp(r'^[0-9a-f]{8,}$').hasMatch(id)) throw FormatException('bash.ws id: $id');

    final salt = Random.secure().nextInt(1 << 20).toRadixString(36);
    await Future.wait([
      for (var i = 0; i < _dnsNames; i++) ...[
        if (socks != null)
          _lookupVia(socks, '$salt$i.$id.bash.ws')
        else if (lookups)
          InternetAddress.lookup(
            '$salt$i.$id.bash.ws',
          ).timeout(const Duration(seconds: 5)).then((_) {}, onError: (_) {}),
        _http
            .get<String>('http://h$salt$i.$id.bash.ws/', proxyOnly: true, cancelToken: cancel)
            .timeout(const Duration(seconds: 8))
            .then((_) {}, onError: (_) {}),
      ],
    ]);
    if (cancel.isCancelled) throw StateError('cancelled');

    final response = await _http
        .get<String>(
          'https://bash.ws/dnsleak/test/$id?json',
          proxyOnly: true,
          cancelToken: cancel,
          responseType: ResponseType.plain,
        )
        .timeout(_stepTimeout);
    final entries = (jsonDecode(response.data ?? '[]') as List).cast<Map<String, dynamic>>();
    IpGeo geo(Map<String, dynamic> e) => IpGeo(
      ip: e['ip'] as String,
      countryCode: (e['country'] as String? ?? '').toLowerCase(),
      asn: int.tryParse(RegExp(r'^AS(\d+)').firstMatch(e['asn'] as String? ?? '')?.group(1) ?? '') ?? 0,
      org: e['org'] as String? ?? '',
    );
    return (
      servers: entries.where((e) => e['type'] == 'dns').map(geo).toList(),
      seen: entries.where((e) => e['type'] == 'ip').map(geo).toList(),
    );
  }

  /// The DNS servers that resolved ipleak.net's test names, as ipleak.net's own DNS test finds
  /// them: names under a session of 40 hex digits, each looked up the way [dnsServers] looks up
  /// its names, then fetched through the proxy; every answer lists the resolvers the session saw.
  /// Empty when none showed; throws when no answer came.
  Future<List<String>> ipLeakDnsServers(CancelToken cancel, {required bool lookups, LocalSocks? socks}) async {
    final session = randomHex(40);
    final names = [for (var i = 1; i <= _dnsNames; i++) '$session-$i.ipleak.net'];
    await Future.wait([
      for (final name in names)
        if (socks != null)
          _lookupVia(socks, name)
        else if (lookups)
          InternetAddress.lookup(name).timeout(const Duration(seconds: 5)).then((_) {}, onError: (_) {}),
    ]);
    if (cancel.isCancelled) throw StateError('cancelled');
    final answers = await Future.wait([
      for (final name in names)
        _http
            .get<String>(
              'https://$name/dnsdetection/',
              proxyOnly: true,
              cancelToken: cancel,
              responseType: ResponseType.plain,
            )
            .timeout(_stepTimeout)
            .then<List<String>?>((r) => parseIpLeakDns(r.data ?? ''), onError: (_) => null),
    ]);
    if (answers.every((a) => a == null)) throw StateError('ipleak.net DNS test: no answer');
    return {for (final answer in answers) ...?answer}.toList();
  }

  /// The resolvers of an ipleak.net DNS detection answer, {"session":…,"ip":{"1.2.3.4":2}}; null
  /// when it is not one.
  @visibleForTesting
  static List<String>? parseIpLeakDns(String body) {
    try {
      final ips = (jsonDecode(body) as Map<String, dynamic>)['ip'];
      if (ips is! Map) return null;
      return ips.keys.whereType<String>().where((ip) => InternetAddress.tryParse(ip) != null).toList();
    } catch (_) {
      return null;
    }
  }

  /// A magnet link to a file that does not exist, whose only tracker is ipleak.net's: a torrent
  /// client that opens it announces itself there, with the address its peers would see.
  static String torrentMagnet(String hash) =>
      'magnet:?xt=urn:btih:$hash&tr=https://ipleak.net/announce.php%3Fh%3D$hash&dn=ipleak.net+torrent+detection';

  /// The addresses and ports torrent clients announced for [hash], through the proxy.
  Future<List<({String ip, int port})>> torrentPeers(String hash, CancelToken cancel) async {
    final response = await _http
        .get<String>(
          'https://ipleak.net/?thash=$hash&details=0',
          proxyOnly: true,
          cancelToken: cancel,
          responseType: ResponseType.plain,
        )
        .timeout(_stepTimeout);
    return parseTorrentPeers(response.data ?? '');
  }

  /// The announces on ipleak.net's torrent detection page, each one as
  /// `href='/2a09:bac1::2b'>2a09:bac1::2b</a>, Port: <b>51413</b>`, once per address and port.
  @visibleForTesting
  static List<({String ip, int port})> parseTorrentPeers(String html) {
    final found = <({String ip, int port})>{};
    for (final match in RegExp(
      r"""href=['"]/([0-9A-Fa-f:.]+)['"]>[^<]*</a>\s*,\s*Port:\s*<b>(\d+)</b>""",
    ).allMatches(html)) {
      final ip = match.group(1)!;
      if (InternetAddress.tryParse(ip) == null) continue;
      found.add((ip: ip, port: int.parse(match.group(2)!)));
    }
    return found.toList();
  }

  /// [length] random hex digits.
  static String randomHex(int length) {
    final random = Random.secure();
    return List.generate(length, (_) => random.nextInt(16).toRadixString(16)).join();
  }

  /// Looks [name] up through the core's DNS, by a query to a public resolver sent through [socks].
  Future<void> _lookupVia(LocalSocks socks, String name) {
    final id = Random.secure().nextInt(1 << 16);
    return socksUdpExchange(
      socks,
      InternetAddress('1.1.1.1'),
      53,
      dnsQuery(name, id),
      (reply) => isDnsReply(reply, id) ? true : null,
    );
  }

  /// A DNS query (RFC 1035) for the A record of [name], recursion desired.
  @visibleForTesting
  static Uint8List dnsQuery(String name, int id) {
    final out = BytesBuilder()..add([id >> 8 & 0xff, id & 0xff, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0]);
    for (final label in name.split('.').where((l) => l.isNotEmpty)) {
      final bytes = ascii.encode(label);
      out
        ..addByte(bytes.length)
        ..add(bytes);
    }
    out.add([0, 0, 1, 0, 1]);
    return out.toBytes();
  }

  /// [reply] answers the query [id].
  @visibleForTesting
  static bool isDnsReply(Uint8List reply, int id) =>
      reply.length >= 12 && (reply[0] << 8 | reply[1]) == id && reply[2] & 0x80 != 0;

  /// The host of a DNS server as the settings give it ("https://dns.example/dns-query",
  /// "tls://1.1.1.1", "8.8.8.8"), or null for the system's resolver and anything that names none.
  static String? dnsHost(String address) {
    final trimmed = address.trim();
    if (trimmed.isEmpty || trimmed == 'local' || trimmed == 'fakeip') return null;
    final uri = Uri.tryParse(trimmed.contains('://') ? trimmed : 'udp://$trimmed');
    if (uri == null || uri.host.isEmpty || uri.scheme == 'dhcp' || uri.scheme == 'rcode') return null;
    return uri.host;
  }

  /// Where the DNS server at [address] is, its network above all, to tell its answers from the
  /// others'. A server given by name is looked up at Google's DoH, through the proxy.
  Future<IpGeo?> dnsServer(String address, CancelToken cancel) async {
    final host = dnsHost(address);
    if (host == null) return null;
    var ip = InternetAddress.tryParse(host);
    if (ip == null) {
      try {
        final response = await _http
            .get<String>(
              'https://dns.google/resolve?name=${Uri.encodeQueryComponent(host)}&type=A',
              proxyOnly: true,
              cancelToken: cancel,
              responseType: ResponseType.plain,
            )
            .timeout(_stepTimeout);
        final answers = (jsonDecode(response.data ?? '{}') as Map<String, dynamic>)['Answer'] as List? ?? const [];
        ip = answers
            .whereType<Map<String, dynamic>>()
            .where((a) => a['type'] == 1)
            .map((a) => InternetAddress.tryParse(a['data'] as String? ?? ''))
            .nonNulls
            .firstOrNull;
      } catch (e) {
        if (!cancel.isCancelled) loggy.debug('leak test: could not look up the DNS server', e);
      }
    }
    if (ip == null || ip.isLoopback || ip.isLinkLocal || _isPrivate(ip)) return null;
    return IpGeo(ip: ip.address).withGeo(await lookup(ip.address, cancel));
  }

  static bool _isPrivate(InternetAddress ip) {
    final b = ip.rawAddress;
    if (ip.type == InternetAddressType.IPv4) {
      return b[0] == 10 || (b[0] == 172 && b[1] >= 16 && b[1] < 32) || (b[0] == 192 && b[1] == 168);
    }
    return b[0] & 0xfe == 0xfc;
  }

  /// The address WebRTC would show, or null where UDP of the family does not get out; through the
  /// local proxy with [socks].
  Future<InternetAddress?> stun(InternetAddressType family, {LocalSocks? socks}) =>
      _stun.publicAddress(family, socks: socks);

  /// The local proxy, while it listens: the only way the app's own traffic goes through the core
  /// where the app is left out of the VPN.
  Future<LocalSocks?> localProxy() async =>
      await _http.isPortOpen('127.0.0.1', _http.port, timeout: const Duration(seconds: 1))
      ? LocalSocks(port: _http.port, secret: _http.secret)
      : null;

  /// Where [address] stands: the proxy's, the user's own, or neither.
  static AddressKind classify(
    IpGeo address, {
    required List<IpGeo> exit,
    IpGeo? real,
    Set<String> homeCountries = const {},
    bool resolver = false,
    IpGeo? configuredDns,
  }) {
    if (real != null && real.sameNetwork(address)) return AddressKind.yours;
    // the DNS server of the settings, answering through the proxy
    if (resolver && configuredDns != null && configuredDns.sameNetwork(address)) return AddressKind.configuredDns;
    if (exit.any((e) => e.sameNetwork(address))) return AddressKind.proxy;
    if (resolver && publicDnsAsns.contains(address.asn)) return AddressKind.publicDns;
    final exitCountries = exit.map((e) => e.countryCode).where((c) => c.isNotEmpty).toSet();
    // the country the user is in, unless the proxy is there too and says nothing by it
    if (homeCountries.contains(address.countryCode) && !exitCountries.contains(address.countryCode)) {
      return AddressKind.yourCountry;
    }
    // the proxy server's own resolver, at its host or in its country
    if (resolver && exitCountries.contains(address.countryCode)) return AddressKind.proxy;
    return AddressKind.other;
  }

  Future<IpGeo?> _geo(String url, CancelToken cancel, {bool direct = false}) async {
    try {
      final response = await _http
          .get<String>(
            url,
            proxyOnly: !direct,
            directOnly: direct,
            cancelToken: cancel,
            responseType: ResponseType.plain,
          )
          .timeout(_stepTimeout);
      final json = jsonDecode(response.data ?? '') as Map<String, dynamic>;
      final ip = json['ip'] as String?;
      if (ip == null) return null;
      return IpGeo(
        ip: ip,
        countryCode: (json['country_code'] as String? ?? '').toLowerCase(),
        asn: (json['asn'] as num?)?.toInt() ?? 0,
        org: json['asn_organization'] as String? ?? json['organization'] as String? ?? '',
      );
    } catch (e) {
      if (!cancel.isCancelled) loggy.debug('leak test: lookup failed', e);
      return null;
    }
  }
}
