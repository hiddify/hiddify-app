import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/features/leak_test/data/leak_test_service.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// A run of the leak test, or none yet.
class LeakTestState {
  const LeakTestState({this.report, this.running = false, this.needsLocalProxy = false});

  /// Android leaves the app out of its VPN, so the test goes through the local proxy, which is
  /// closed in VPN mode unless the user keeps it open.
  final bool needsLocalProxy;

  /// Filled in as the measurements come back; null before the first run.
  final LeakTestReport? report;
  final bool running;

  /// How many of the three measurements are done, for the progress.
  int get done => report == null
      ? 0
      : [
          report!.exit.isNotEmpty,
          report!.dnsVerdict != LeakVerdict.pending,
          report!.webRtcVerdict != LeakVerdict.pending,
        ].where((d) => d).length;

  LeakVerdict get verdict => switch (report) {
    _ when needsLocalProxy => LeakVerdict.unknown,
    null => LeakVerdict.pending,
    final r => LeakVerdict.worst([r.dnsVerdict, r.webRtcVerdict]),
  };
}

final leakTestServiceProvider = Provider.autoDispose((ref) => LeakTestService(ref.watch(httpClientProvider)));

final leakTestNotifierProvider = NotifierProvider.autoDispose<LeakTestNotifier, LeakTestState>(LeakTestNotifier.new);

class LeakTestNotifier extends AutoDisposeNotifier<LeakTestState> with AppLogger {
  CancelToken? _cancel;

  @override
  LeakTestState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const LeakTestState();
  }

  /// Keeps the local proxy open in VPN mode, which the core applies as it reloads, then tests once
  /// the port listens.
  Future<void> openLocalProxy() async {
    await ref.read(ConfigOptions.localProxyInVpn.notifier).update(true);
    state = const LeakTestState(running: true);
    final service = ref.read(leakTestServiceProvider);
    for (var i = 0; i < 40; i++) {
      if (await service.localProxy() != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    await run();
  }

  /// Stops a run and forgets its result, as the connection goes down.
  void reset() {
    _cancel?.cancel();
    _cancel = null;
    state = const LeakTestState();
  }

  Future<void> run() async {
    _cancel?.cancel();
    final cancel = _cancel = CancelToken();
    final service = ref.read(leakTestServiceProvider);
    final region = ref.read(ConfigOptions.region);
    final mode = ref.read(ConfigOptions.serviceMode);
    final proxyMode = mode == ServiceMode.proxy || mode == ServiceMode.systemProxy;
    // Android leaves the app's own traffic out of the VPN: what it sends directly is the user's own
    // network, and only the local proxy takes it through the core
    final outsideVpn = Platform.isAndroid && !proxyMode;
    final socks = outsideVpn ? await service.localProxy() : null;
    if (cancel.isCancelled) return;
    if (outsideVpn && socks == null) {
      state = const LeakTestState(needsLocalProxy: true);
      return;
    }
    final hints = await const RegionHintsReader().read(region);
    if (cancel.isCancelled) return;
    var report = LeakTestReport(region: hints, proxyMode: proxyMode);
    state = LeakTestState(report: report, running: true);
    void publish(LeakTestReport next) {
      if (cancel.isCancelled) return;
      report = next;
      state = LeakTestState(report: next, running: true);
    }

    loggy.info('leak test started, proxy mode: $proxyMode');
    final exitFuture = service.exitAddress(cancel);
    final realFuture = proxyMode || outsideVpn ? service.realAddress(cancel) : Future<IpGeo?>.value();
    // the remote DNS the core uses, the profile's own when it has one; in proxy mode the lookups do
    // not go through it
    final dnsAddress = proxyMode ? null : _remoteDns();
    final configuredFuture = dnsAddress == null ? Future<IpGeo?>.value() : service.dnsServer(dnsAddress, cancel);
    final dnsFuture = service
        .dnsServers(cancel, lookups: !proxyMode && !outsideVpn, socks: socks)
        .then<({List<IpGeo> servers, List<IpGeo> seen})?>((r) => r)
        .catchError((Object e) {
          if (!cancel.isCancelled) loggy.warning('leak test: dns test failed', e);
          return null;
        });
    final v4Future = service.stun(InternetAddressType.IPv4, socks: socks);
    final v6Future = service.stun(InternetAddressType.IPv6, socks: socks);

    // the address sites see comes first, for the page to show who it is talking to
    final exit = await exitFuture;
    if (exit != null) publish(report.copyWith(exit: [exit]));
    final real = await realFuture;

    List<IpGeo> exits(List<IpGeo> more) => [
      ...report.exit,
      ...more.where((m) => !report.exit.any((e) => e.ip == m.ip)),
    ];

    final dns = await dnsFuture;
    final configured = await configuredFuture;
    if (cancel.isCancelled) return;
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

    final (v4, v6) = (await classifyStun(v4Future), await classifyStun(v6Future));
    if (cancel.isCancelled) return;
    publish(
      report.copyWith(
        webRtc: WebRtcLeakResult(v4: v4, v6: v6),
      ),
    );
    loggy.info('leak test done: dns ${report.dnsVerdict.name}, webrtc ${report.webRtcVerdict.name}');
    state = LeakTestState(report: report);
  }

  /// The remote DNS of the settings, with the active profile's on top, as the core gets it.
  String? _remoteDns() {
    final profile = ref.read(activeProfileProvider).valueOrNull;
    return ref
        .read(configOptionRepositoryProvider)
        .fullOptionsOverrided(profile?.profileOverride())
        .map((options) => options.remoteDnsAddress)
        .getOrElse((_) => ref.read(ConfigOptions.remoteDnsAddress));
  }
}
