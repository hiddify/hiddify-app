import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/http_client/dio_http_client.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/leak_test/data/leak_test_service.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/data/socks_udp.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/app_proxy.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// A run of the leak test, or none yet.
class LeakTestState {
  const LeakTestState({this.report, this.running = false, this.noTestPort = false});

  /// Android leaves the app out of its VPN, so the test goes through the app's own port of the
  /// connection (appProxyProvider), and that port did not open.
  final bool noTestPort;

  /// Filled in as the measurements come back; null before the first run.
  final LeakTestReport? report;
  final bool running;

  /// How many measurements there are, and how many of them are done, for the progress.
  static const total = 4;
  int get done => report == null
      ? 0
      : [
          report!.exit.isNotEmpty,
          report!.ipv6Verdict != LeakVerdict.pending,
          report!.dnsVerdict != LeakVerdict.pending,
          report!.webRtcVerdict != LeakVerdict.pending,
        ].where((d) => d).length;

  LeakVerdict get verdict => switch (report) {
    _ when noTestPort => LeakVerdict.unknown,
    null => LeakVerdict.pending,
    final r => LeakVerdict.worst([measured, r.routing.verdict]),
  };

  /// The verdict of the measurements alone, without what the routing settings send around the
  /// proxy.
  LeakVerdict get measured => switch (report) {
    _ when noTestPort => LeakVerdict.unknown,
    null => LeakVerdict.pending,
    final r => LeakVerdict.worst([r.ipv6Verdict, r.dnsVerdict, r.webRtcVerdict]),
  };
}

final leakTestServiceProvider = Provider.autoDispose<LeakTestService>((ref) => LeakTestService(ref.watch(httpClientProvider)));

/// The leak test's requests on Android in VPN mode, which leaves the app outside the VPN: through
/// the app's own port of the connection (appProxyProvider), with its secret; null elsewhere.
final appPortLeakTestServiceProvider = Provider.autoDispose<LeakTestService?>((ref) {
  if (!PlatformUtils.isAndroid) return null;
  final appProxy = ref.watch(appProxyProvider);
  final client = DioHttpClient(
    timeout: const Duration(seconds: 15),
    userAgent: ref.watch(appInfoProvider).requireValue.userAgent,
    debug: kDebugMode,
  )..setProxyPort(appProxy.port);
  client.secret = appProxy.secret;
  return LeakTestService(client);
});

/// Whether the app's own traffic goes around the connection: in VPN mode Android leaves the app out
/// of its VPN, so what the app sends directly is the user's own network.
final leakTestOutsideVpnProvider = Provider.autoDispose<bool>((ref) {
  // the mode the connection runs in: with the kill switch, a proxy mode runs as the VPN
  final mode = ref.watch(ConfigOptions.serviceMode).effective(killSwitch: ref.watch(ConfigOptions.killSwitch));
  return PlatformUtils.isAndroid && mode != ServiceMode.proxy && mode != ServiceMode.systemProxy;
});

/// The leak test's requests through the connection, in every mode: each of its checks asks with this.
final connectionLeakTestServiceProvider = Provider.autoDispose<LeakTestService>((ref) {
  // typed: `??` would infer the second as nullable from the first
  final LeakTestService service =
      (ref.watch(leakTestOutsideVpnProvider) ? ref.watch(appPortLeakTestServiceProvider) : null) ??
      ref.watch(leakTestServiceProvider);
  return service;
});

final leakTestNotifierProvider = NotifierProvider.autoDispose<LeakTestNotifier, LeakTestState>(LeakTestNotifier.new);

class LeakTestNotifier extends Notifier<LeakTestState> with AppLogger {
  CancelToken? _cancel;

  @override
  LeakTestState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const LeakTestState();
  }

  /// Stops a run and forgets its result, as the connection goes down.
  void reset() {
    _cancel?.cancel();
    _cancel = null;
    state = const LeakTestState();
  }

  /// The app's own port of the connection, once it listens. A connection made before the app sent
  /// that port (an older app, or one started from the quick settings tile with older options) gets
  /// it as the current options are applied again.
  Future<LocalSocks?> _testPort(LeakTestService service, CancelToken cancel) async {
    var socks = await service.localProxy();
    if (socks != null || cancel.isCancelled) return socks;
    // reconnect without a profile disconnects
    final profile = await ref.read(activeProfileProvider.future);
    if (profile == null || cancel.isCancelled) return null;
    loggy.info('leak test: the app port is closed, applying the options again');
    state = const LeakTestState(running: true);
    await ref.read(connectionNotifierProvider.notifier).reconnect(profile);
    for (var i = 0; i < 40 && socks == null && !cancel.isCancelled; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      socks = await service.localProxy();
    }
    return socks;
  }

  /// Reads the device's time zone again, as the user may have changed it in the system's settings, and
  /// puts it in the finished report; nothing is measured again.
  Future<void> refreshTimeZone() async {
    final report = state.report;
    if (report == null || state.running) return;
    final hints = await readHints();
    // a run that started meanwhile reads it itself
    if (!ref.mounted || !identical(state.report, report) || hints.timeZone == report.region.timeZone) return;
    state = LeakTestState(report: report.copyWith(region: hints));
  }

  @visibleForTesting
  Future<RegionHints> readHints() => const RegionHintsReader().read(ref.read(ConfigOptions.region));

  Future<void> run() async {
    _cancel?.cancel();
    final cancel = _cancel = CancelToken();
    // the mode the connection runs in: with the kill switch, a proxy mode runs as the VPN
    final mode = ref.read(ConfigOptions.serviceMode).effective(killSwitch: ref.read(ConfigOptions.killSwitch));
    final proxyMode = mode == ServiceMode.proxy || mode == ServiceMode.systemProxy;
    final outsideVpn = ref.read(leakTestOutsideVpnProvider);
    final service = ref.read(connectionLeakTestServiceProvider);
    final socks = outsideVpn ? await _testPort(service, cancel) : null;
    if (cancel.isCancelled) return;
    if (outsideVpn && socks == null) {
      loggy.warning('leak test: the app port did not open');
      state = const LeakTestState(noTestPort: true);
      return;
    }
    final hints = await readHints();
    if (cancel.isCancelled) return;
    final options = _options();
    var report = LeakTestReport(
      region: hints,
      proxyMode: proxyMode,
      routing: options == null
          ? const RoutingRisk()
          : RoutingRisk.of(
              region: options.region,
              rules: (RouteRule.create()..mergeFromProto3Json(options.routeRule, ignoreUnknownFields: true)).rules,
            ),
    );
    state = LeakTestState(report: report, running: true);
    void publish(LeakTestReport next) {
      if (cancel.isCancelled) return;
      report = next;
      state = LeakTestState(report: next, running: true);
    }

    loggy.info('leak test started, proxy mode: $proxyMode');
    // the exit over each IP version, as ipleak.net sees it; ip.sb where neither answers
    final v4Exit = service.exitAddressOf(v6: false, cancel: cancel);
    final v6Exit = service.exitAddressOf(v6: true, cancel: cancel);
    final versionsFuture = service.ipVersions(cancel);
    final exitFuture = Future.wait([v4Exit, v6Exit]).then((found) async {
      final both = found.nonNulls.toList();
      if (both.isNotEmpty) return both;
      return [?await service.exitAddress(cancel)];
    });
    final realFuture = proxyMode || outsideVpn ? service.realAddress(cancel) : Future<IpGeo?>.value();
    // the remote DNS the core uses, the profile's own when it has one; in proxy mode the lookups do
    // not go through it
    final dnsAddress = proxyMode ? null : options?.remoteDnsAddress ?? ref.read(ConfigOptions.remoteDnsAddress);
    final configuredFuture = dnsAddress == null ? Future<IpGeo?>.value() : service.dnsServer(dnsAddress, cancel);
    final dnsFuture = service
        .dnsServers(cancel, lookups: !proxyMode && !outsideVpn, socks: socks)
        .then<({List<IpGeo> servers, List<IpGeo> seen})?>((r) => r)
        .catchError((Object e) {
          if (!cancel.isCancelled) loggy.warning('leak test: dns test failed', e);
          return null;
        });
    // ipleak.net's DNS test, beside bash.ws's: either alone tells which servers answer
    final ipLeakDnsFuture = service
        .ipLeakDnsServers(cancel, lookups: !proxyMode && !outsideVpn, socks: socks)
        .then<List<String>?>((r) => r)
        .catchError((Object e) {
          if (!cancel.isCancelled) loggy.warning('leak test: ipleak.net dns test failed', e);
          return null;
        });
    final v4Future = service.stun(InternetAddressType.IPv4, socks: socks);
    final v6Future = service.stun(InternetAddressType.IPv6, socks: socks);

    // the address sites see comes first, for the page to show who it is talking to
    final exit = await exitFuture;
    if (exit.isNotEmpty) publish(report.copyWith(exit: exit));
    final real = await realFuture;

    // IPv6 that goes around a VPN carrying IPv4 shows the user's own network
    final (v4, v6) = (await v4Exit, await v6Exit);
    final versions = await versionsFuture;
    if (cancel.isCancelled) return;
    publish(
      report.copyWith(
        real: real,
        families: IpFamilyResult(
          v4: v4,
          v6: v6 == null
              ? null
              : ClassifiedAddress(
                  v6,
                  LeakTestService.classify(
                    v6,
                    exit: [if (v4 != null) v4 else ...report.exit.where((e) => !e.isV6)],
                    real: real,
                    homeCountries: report.region.countries,
                  ),
                ),
          preferred: versions.preferred,
          fallback: versions.fallback,
        ),
      ),
    );

    List<IpGeo> exits(List<IpGeo> more) => [
      ...report.exit,
      ...more.where((m) => !report.exit.any((e) => e.ip == m.ip)),
    ];

    final bashDns = await dnsFuture;
    final ipLeakDns = await ipLeakDnsFuture;
    final configured = await configuredFuture;
    if (cancel.isCancelled) return;
    // the resolvers only ipleak.net saw, looked up as bash.ws's come
    final known = {...?bashDns?.servers.map((s) => s.ip)};
    final more = await Future.wait([
      for (final ip in (ipLeakDns ?? const <String>[]).where((ip) => !known.contains(ip)).take(16))
        service.lookup(ip, cancel).then((geo) => IpGeo(ip: ip).withGeo(geo)),
    ]);
    if (cancel.isCancelled) return;
    final dns = bashDns == null && ipLeakDns == null
        ? null
        : (servers: [...?bashDns?.servers, ...more], seen: bashDns?.seen ?? const <IpGeo>[]);
    if (dns == null) {
      publish(report.copyWith(dnsError: true, real: real));
    } else {
      final all = exits(dns.seen.where((s) => real == null || !real.sameNetwork(s)).toList());
      publish(
        report.copyWith(
          exit: all,
          real: real,
          dns: DnsLeakResult(
            configuredAddress: LeakTestService.dnsHost(dnsAddress ?? '') == null ? null : dnsAddress,
            configured: configured,
            servers: [
              for (final s in dns.servers)
                ClassifiedAddress(
                  s,
                  LeakTestService.classify(
                    s,
                    exit: all,
                    real: real,
                    homeCountries: report.region.countries,
                    resolver: true,
                    configuredDns: configured,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    Future<ClassifiedAddress?> classifyStun(Future<InternetAddress?> found) async {
      final address = await found;
      if (address == null) return null;
      final known = [...report.exit, if (real != null) real].where((e) => e.ip == address.address).firstOrNull;
      final geo = known ?? IpGeo(ip: address.address).withGeo(await service.lookup(address.address, cancel));
      return ClassifiedAddress(
        geo,
        LeakTestService.classify(geo, exit: report.exit, real: real, homeCountries: report.region.countries),
      );
    }

    final (rtc4, rtc6) = (await classifyStun(v4Future), await classifyStun(v6Future));
    if (cancel.isCancelled) return;
    publish(
      report.copyWith(
        webRtc: WebRtcLeakResult(v4: rtc4, v6: rtc6),
      ),
    );
    loggy.info(
      'leak test done: ipv6 ${report.ipv6Verdict.name}, dns ${report.dnsVerdict.name}, '
      'webrtc ${report.webRtcVerdict.name}',
    );
    state = LeakTestState(report: report);
  }

  /// The options of the settings, with the active profile's on top and the kill switch applied, as
  /// the core gets them; null when they cannot be built.
  SingboxConfigOption? _options() {
    final profile = ref.read(activeProfileProvider).value;
    return ref
        .read(configOptionRepositoryProvider)
        .fullOptionsOverrided(profile?.profileOverride())
        .toNullable();
  }
}

/// The torrent check, which the user starts: their torrent client opens a magnet link and announces
/// itself to ipleak.net's tracker; the page asks every 10 seconds what it announced.
class TorrentLeakState {
  const TorrentLeakState({this.hash, this.peers = const [], this.error = false});

  /// The magnet link's hash; null until started.
  final String? hash;
  final List<TorrentPeer> peers;

  /// The last poll got no answer.
  final bool error;

  String? get magnet => hash == null ? null : LeakTestService.torrentMagnet(hash!);

  /// Pending until a client announced: then it counts with the other checks.
  LeakVerdict get verdict =>
      peers.isEmpty ? LeakVerdict.pending : LeakVerdict.worst(peers.map((p) => p.address.kind.verdict));
}

final torrentLeakNotifierProvider = NotifierProvider.autoDispose<TorrentLeakNotifier, TorrentLeakState>(
  TorrentLeakNotifier.new,
);

class TorrentLeakNotifier extends Notifier<TorrentLeakState> with AppLogger {
  static const pollEvery = Duration(seconds: 10);

  Timer? _timer;
  CancelToken? _cancel;
  final _geo = <String, IpGeo>{};

  @override
  TorrentLeakState build() {
    ref.onDispose(stop);
    return const TorrentLeakState();
  }

  /// Makes a magnet link of its own and starts asking for its announces.
  void start() {
    stop();
    state = TorrentLeakState(hash: LeakTestService.randomHex(40));
    _timer = Timer.periodic(pollEvery, (_) => poll());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _cancel?.cancel();
    _cancel = null;
  }

  Future<void> poll() async {
    final hash = state.hash;
    if (hash == null || _cancel != null) return;
    final cancel = _cancel = CancelToken();
    final service = ref.read(connectionLeakTestServiceProvider);
    try {
      final found = await service.torrentPeers(hash, cancel);
      final report = ref.read(leakTestNotifierProvider).report;
      final peers = <TorrentPeer>[];
      for (final peer in found) {
        final geo = _geo[peer.ip] ??= IpGeo(ip: peer.ip).withGeo(await service.lookup(peer.ip, cancel));
        if (cancel.isCancelled) return;
        peers.add(
          TorrentPeer(
            ClassifiedAddress(
              geo,
              LeakTestService.classify(
                geo,
                exit: report?.exit ?? const [],
                real: report?.real,
                homeCountries: report?.region.countries ?? const {},
              ),
            ),
            peer.port,
          ),
        );
      }
      if (state.hash == hash) state = TorrentLeakState(hash: hash, peers: peers);
    } catch (e) {
      if (cancel.isCancelled) return;
      loggy.debug('torrent check: no answer', e);
      if (state.hash == hash) state = TorrentLeakState(hash: hash, peers: state.peers, error: true);
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }
}
