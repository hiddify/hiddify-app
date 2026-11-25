import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:hiddify/core/http_client/dio_http_client.dart';
import 'package:hiddify/features/leak_test/data/stun_client.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/utils/custom_loggers.dart';

/// Runs the leak test's measurements. Nothing goes to Hiddify: the DNS test asks bash.ws, the
/// addresses are looked up at ip.sb, and the WebRTC test asks Google's and Cloudflare's STUN
/// servers, as a browser would.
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
  Future<({List<IpGeo> servers, List<IpGeo> seen})> dnsServers(CancelToken cancel, {required bool lookups}) async {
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
        if (lookups)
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
  }) {
    if (real != null && real.sameNetwork(address)) return AddressKind.yours;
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
