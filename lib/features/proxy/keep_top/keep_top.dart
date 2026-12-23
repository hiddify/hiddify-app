import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_widgets.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'keep_top.g.dart';

// Keep top: of a profile with many proxies, the core runs only the fastest few, picked by their
// first pings, and stops the others (hiddify-core v2/hcore/keep_top.go). How many is the profile's
// `keep-top`: the user's choice in its user override, else the subscription's `keep-top` header,
// else [keepTopDefault]; -1 runs them all. The user changes it from the end of the proxy list.

/// A profile with more proxies than this is big: the keep top card shows even when all run.
const bigProfileProxies = 50;

/// How many proxies keep top keeps when neither the user nor the subscription says.
const keepTopDefault = ProfileParser.keepTopDefault;

/// The countries offered first to keep proxies of.
const preferredCountries = ['DE', 'GB', 'FR', 'US', 'CA', 'NL', 'TR'];

/// How many proxies must answer before "stop at the first working" ends a pick that keeps [keep]: the
/// core sends sing-box this many (hiddify-core config.keepTopFirstFoundCount), so the [keep] fastest of
/// them stay, not the first ones that answered. 5 waits for 20, 1 for 4, 30 for 60.
int firstFoundCount(int keep) => keep <= 0 ? 0 : max(2 * keep, min(20, 4 * keep));

/// The keep-top that keeps every proxy answering its first ping and pauses the others
/// (hiddify-core config.KeepTopAnswering).
const keepTopAnswering = -2;

/// The proxies of a profile's config, as the core counts them for keep top (UserProxyTags).
int countProxies(String config) => profileProxies(config).length;

/// A proxy of a profile: its tag, its sing-box type (`vless`, `shadowsocks`, ...), its transport
/// ([proxyTransport]) and its security ([proxySecurity]), each null for a protocol with none to choose.
typedef ProfileProxy = ({String tag, String type, String? transport, String? security});

/// The transport of the proxy [out] of a config, as the core names it in `keep-top-transports`
/// (hiddify-core config.ProxyTransport): `tcp`, `ws`, `grpc`, `xhttp`, ...; null for a protocol
/// that has no transport of its own to choose (Shadowsocks, Hysteria2, WireGuard, ...).
/// The security of the proxy [out] of a config, as the core names it in `keep-top-security`
/// (hiddify-core config.ProxySecurity): `reality`, `tls`, or `none` without TLS; null for a protocol
/// that has no security of its own to choose, as for [proxyTransport].
String? proxySecurity(Map<dynamic, dynamic> out) {
  if (!const {'vless', 'vmess', 'trojan'}.contains(out['type'])) return null;
  final tls = out['tls'];
  if (tls is! Map || tls['enabled'] != true) return 'none';
  final reality = tls['reality'];
  return reality is Map && reality['enabled'] == true ? 'reality' : 'tls';
}

String? proxyTransport(Map<dynamic, dynamic> out) {
  if (!const {'vless', 'vmess', 'trojan'}.contains(out['type'])) return null;
  final transport = out['transport'];
  final type = (transport is Map ? transport['type'] as String? : null)?.toLowerCase() ?? '';
  return switch (type) {
    '' || 'raw' => 'tcp',
    'kcp' => 'mkcp',
    _ => type,
  };
}

/// How a transport of [proxyTransport] is shown, as the proxy list shows it after the protocol.
String transportName(String transport) => switch (transport) {
  'tcp' => 'TCP',
  'ws' => 'WS',
  'grpc' => 'gRPC',
  'http' => 'HTTP',
  'httpupgrade' => 'HTTPUpgrade',
  'xhttp' => 'XHTTP',
  'quic' => 'QUIC',
  'mkcp' => 'mKCP',
  'xdrive' => 'XDrive',
  _ => transport.toUpperCase(),
};

/// The protocols and transports a profile's proxies are of, with how many proxies each has, the
/// most first.
typedef ProxyKinds = ({List<(String, int)> protocols, List<(String, int)> transports});

/// The kinds of [proxies], for [ProxyKinds].
ProxyKinds kindsOf(Iterable<ProfileProxy> proxies) {
  List<(String, int)> counted(Iterable<String?> values) {
    final counts = <String, int>{};
    for (final value in values) {
      if (value != null && value.isNotEmpty) counts[value] = (counts[value] ?? 0) + 1;
    }
    return [for (final e in counts.entries) (e.key, e.value)]
      ..sort((a, b) => a.$2 != b.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  }

  // a config the core could not read is no protocol to choose; the list's "invalid" filter is for it
  bool readable(String type) => !const {'invalid', 'hinvalid'}.contains(type.toLowerCase());

  return (
    protocols: counted(proxies.map((p) => p.type).where(readable)),
    transports: counted(proxies.map((p) => p.transport)),
  );
}

/// How many of [proxies] are of [protocols] (any when empty), of [transports] (any when empty) and of
/// [security] (any when empty), as the core keeps them (config.KindProxies): when none is, they all
/// run, and it is all of them.
int countOfKinds(
  Iterable<ProfileProxy> proxies,
  Iterable<String> protocols,
  Iterable<String> transports, [
  Iterable<String> security = const [],
]) {
  final ps = {for (final p in protocols) p.toLowerCase()};
  final ts = {for (final t in transports) t.toLowerCase()};
  final ss = {for (final s in security) s.toLowerCase()};
  final all = proxies.length;
  if (ps.isEmpty && ts.isEmpty && ss.isEmpty) return all;
  final n = proxies
      .where(
        (p) =>
            (ps.isEmpty || ps.contains(p.type.toLowerCase())) &&
            (ts.isEmpty || ts.contains(p.transport)) &&
            (ss.isEmpty || ss.contains(p.security)),
      )
      .length;
  return n == 0 ? all : n;
}

/// The proxies of a profile's config, as the core lists them (UserProxyTags), in the config's order.
List<ProfileProxy> profileProxies(String config) {
  final json = jsonDecode(config);
  if (json is! Map) return const [];
  final proxies = <ProfileProxy>[];
  for (final key in const ['outbounds', 'endpoints']) {
    for (final out in json[key] as List? ?? const []) {
      if (out is! Map) continue;
      final tag = out['tag'] as String? ?? '';
      final type = out['type'] as String? ?? '';
      if (!isUserProxy(tag, type)) continue;
      proxies.add((tag: tag, type: type, transport: proxyTransport(out), security: proxySecurity(out)));
    }
  }
  return proxies;
}

/// Whether an outbound or endpoint of a config is a proxy the user can choose, as the core tells them
/// (hiddify-core config.isUserProxy): not a group, a block or DNS outbound, or one the core adds itself.
bool isUserProxy(String tag, String type) =>
    !_notProxies.contains(type) && !_builtInTags.contains(tag) && !tag.contains('§hide§');

const _notProxies = {'block', 'selector', 'urltest', 'custom', 'dns'};
const _builtInTags = {'direct', 'bypass', 'block', 'select', 'lowest'};

/// How many proxies the profile has; 0 when its config can not be read.
@riverpod
Future<int> profileProxyCount(Ref ref, String profileId) async =>
    (await ref.watch(profileProxyListProvider(profileId).future)).length;

/// The proxies the profile has; none when its config can not be read.
@riverpod
Future<List<ProfileProxy>> profileProxyList(Ref ref, String profileId) =>
    readProfileProxies(ref.watch(profilePathResolverProvider).file(profileId));

/// How many proxies the config [file] has; 0 when it can not be read.
Future<int> readProxyCount(File file) async => (await readProfileProxies(file)).length;

/// The proxies the config [file] has; none when it can not be read.
Future<List<ProfileProxy>> readProfileProxies(File file) async {
  if (!file.existsSync()) return const [];
  final config = await file.readAsString();
  // a big subscription is megabytes of JSON
  return Isolate.run(() {
    try {
      return profileProxies(config);
    } on FormatException {
      return const <ProfileProxy>[];
    }
  });
}

/// How many of [proxies] (groups left out) the test has answered so far: [working] got a ping,
/// [failing] got none or the core gave up on them. The ones not tested yet are in neither.
({int working, int failing}) testedCounts(Iterable<OutboundInfo> proxies) {
  var working = 0;
  var failing = 0;
  for (final p in proxies) {
    if (p.isGroup) continue;
    if (ConnectionConst.isValidDelay(p.urlTestDelay)) {
      working++;
    } else if (p.status == Status.FAILED || p.urlTestDelay >= ConnectionConst.maxDelay) {
      failing++;
    }
  }
  return (working: working, failing: failing);
}

/// How many of [proxies] that keep top paused for being outside [regions] answered faster than
/// the fastest one running: by their ping, else the one cached from the last run. 0 without
/// [regions], or before any running one answered.
int fasterOutsideRegions(Iterable<OutboundInfo> proxies, Iterable<String> regions) {
  final wanted = {for (final code in regions) code.toUpperCase()};
  if (wanted.isEmpty) return 0;
  int? delayOf(OutboundInfo p) => ConnectionConst.isValidDelay(p.urlTestDelay)
      ? p.urlTestDelay
      : ConnectionConst.isValidDelay(p.sortDelay)
      ? p.sortDelay
      : null;
  String? regionOf(OutboundInfo p) {
    final looked = p.ipinfo.countryCode.toUpperCase();
    return looked.length == 2 ? looked : countryOf(p.tag);
  }

  int? fastest;
  for (final p in proxies) {
    if (p.resting || p.isGroup) continue;
    if (delayOf(p) case final delay? when fastest == null || delay < fastest) fastest = delay;
  }
  if (fastest == null) return 0;
  return proxies.where((p) {
    if (!p.resting) return false;
    final region = regionOf(p);
    final delay = delayOf(p);
    return region != null && !wanted.contains(region) && delay != null && delay < fastest!;
  }).length;
}

extension KeepTopProfile on ProfileEntity {
  /// How many of its proxies run, the fastest; -1 for all.
  int get keepTop => userOverride?.keepTop ?? keepTopHeader ?? keepTopDefault;

  int? get keepTopHeader => ProfileParser.keepTopHeader(populatedHeaders?['keep-top']?.toString());

  /// The proxies the user chose to run, and only them; none when the user chose none.
  List<String> get keepTags => userOverride?.keepTags ?? const [];

  /// The proxies the user asked to keep loaded, whatever their ping, beside the fastest.
  List<String> get keepTopPinned => userOverride?.keepTopPinned ?? const [];

  /// The protocols of the proxies that run, and only them; none for any.
  List<String> get keepTopProtocols => userOverride?.keepTopProtocols ?? const [];

  /// The transports of the proxies that run, and only them; none for any.
  List<String> get keepTopTransports => userOverride?.keepTopTransports ?? const [];

  /// The security (`reality`, `tls`, `none`) of the proxies that run, and only them; none for any.
  List<String> get keepTopSecurity => userOverride?.keepTopSecurity ?? const [];

  /// The ping limit in milliseconds: keep top keeps only the proxies that answer within it, the
  /// slower ones rest; 0 for none.
  int get keepTopMaxPing => userOverride?.keepTopMaxPing ?? 0;

  /// Whether only proxies of some protocols, transports or security run.
  bool get keepsKinds => keepTopProtocols.isNotEmpty || keepTopTransports.isNotEmpty || keepTopSecurity.isNotEmpty;

  /// Whether the proxy list offers keep top for its [total] proxies: a big profile, or one whose
  /// keep top was chosen, by the user or the subscription, even "all", so it can be changed back.
  bool offersKeepTop(int total) =>
      total > bigProfileProxies ||
      userOverride?.keepTop != null ||
      keepTags.isNotEmpty ||
      keepsKinds ||
      keepTopMaxPing > 0 ||
      keepTopHeader != null;

  /// Keep top leaves some of the profile's proxies at rest: a count, the answering ones, the
  /// ones of some countries, or the ones within the ping limit.
  bool get keepsTop =>
      keepTags.isEmpty &&
      (keepTop > 0 ||
          keepTop == keepTopAnswering ||
          keepTopMaxPing > 0 ||
          (userOverride?.keepTopCountries?.isNotEmpty ?? false));
}

@Riverpod(keepAlive: true)
class KeepTopNotifier extends _$KeepTopNotifier with AppLogger {
  @override
  void build() {}

  /// Saves [keepTop] as the user's choice for [profile] (-1 for all its proxies), in place of the
  /// proxies the user chose before, with whether a [quick] test picks them and whether the pick
  /// ends once [keepTop] answer ([firstFound]) (each unchanged when null), and applies it at once
  /// when the profile is connected.
  Future<void> set(ProfileEntity profile, int keepTop, {bool? quick, bool? firstFound, List<String>? countries}) {
    final override = profile.userOverride ?? const UserOverride();
    return _save(
      profile,
      override.copyWith(
        keepTop: keepTop,
        keepTags: null,
        keepTopQuick: quick ?? override.keepTopQuick,
        keepTopFirstFound: firstFound ?? override.keepTopFirstFound,
        keepTopCountries: countries ?? override.keepTopCountries,
      ),
    );
  }

  /// The countries of [profile]'s proxies, with how many each has: where a running proxy's IP
  /// is, else the flag in its name. The most proxies first, then in [preferredCountries]' order.
  Future<List<(String, int)>> countries(ProfileEntity profile) async {
    final proxies = await readProfileProxies(ref.read(profilePathResolverProvider).file(profile.id));
    final live = {
      // the main group: a routing rule's group, if the proxies page shows one, has only some proxies
      for (final e in ref.read(proxiesOverviewNotifierProvider.notifier).mainGroup?.items ?? const <OutboundInfo>[])
        e.tag: e,
    };
    final counts = <String, int>{};
    for (final proxy in proxies) {
      final looked = live[proxy.tag]?.ipinfo.countryCode.toUpperCase() ?? '';
      final code = looked.length == 2 ? looked : countryOf(proxy.tag);
      if (code != null) counts[code] = (counts[code] ?? 0) + 1;
    }
    int rank(String code) {
      final i = preferredCountries.indexOf(code);
      return i < 0 ? preferredCountries.length : i;
    }

    return [for (final e in counts.entries) (e.key, e.value)]..sort(
      (a, b) => a.$2 != b.$2
          ? b.$2.compareTo(a.$2)
          : (rank(a.$1) != rank(b.$1) ? rank(a.$1).compareTo(rank(b.$1)) : a.$1.compareTo(b.$1)),
    );
  }

  /// Saves the [protocols] and [transports] of [profile]'s proxies that run, and only them (any
  /// when empty), and applies them at once when the profile is connected.
  Future<void> setKinds(ProfileEntity profile, {required List<String> protocols, required List<String> transports}) =>
      _save(
        profile,
        (profile.userOverride ?? const UserOverride()).copyWith(
          keepTopProtocols: protocols,
          keepTopTransports: transports,
        ),
      );

  /// Saves the proxies filter of [profile]: the ping limit ([maxPing] milliseconds, 0 for none), the
  /// [protocols] and the [security] of the proxies that run (any when empty), and whether the insecure
  /// ones are dropped ([dropInsecure]), in one change, applied at once when the profile is connected:
  /// the core runs only those, and keep top rests the slower ones.
  Future<void> setFilter(
    ProfileEntity profile, {
    required int maxPing,
    required List<String> protocols,
    required List<String> security,
    required bool dropInsecure,
  }) => _save(
    profile,
    (profile.userOverride ?? const UserOverride()).copyWith(
      keepTopMaxPing: maxPing > 0 ? maxPing : null,
      keepTopProtocols: protocols,
      keepTopSecurity: security,
      dropInsecure: dropInsecure ? true : null,
    ),
  );

  /// The protocols and transports of [profile]'s proxies, with how many each has.
  Future<ProxyKinds> kinds(ProfileEntity profile) async =>
      kindsOf(await readProfileProxies(ref.read(profilePathResolverProvider).file(profile.id)));

  /// Keeps the proxy [tag] of [profile] loaded whatever its ping ([keep]), or leaves it to keep
  /// top again, and applies it at once when the profile is connected: the core takes it without
  /// a restart.
  Future<void> setPinned(ProfileEntity profile, String tag, {required bool keep}) {
    final pinned = {...profile.keepTopPinned};
    if (!(keep ? pinned.add(tag) : pinned.remove(tag))) return Future.value();
    return _save(profile, (profile.userOverride ?? const UserOverride()).copyWith(keepTopPinned: pinned.toList()));
  }

  /// Saves [tags] as the proxies of [profile] that run, and only them, and applies them at once
  /// when the profile is connected.
  Future<void> setTags(ProfileEntity profile, List<String> tags) =>
      _save(profile, (profile.userOverride ?? const UserOverride()).copyWith(keepTags: tags));

  Future<void> _save(ProfileEntity profile, UserOverride override) async {
    final updated = profile.copyWith(userOverride: override);
    final saved = await ref.read(profileRepositoryProvider).requireValue.setUserOverride(profile.id, override).run();
    if (saved.isLeft()) {
      loggy.warning('could not save keep top for the profile: $saved');
      return;
    }
    final active = await ref.read(activeProfileProvider.future);
    if (active?.id == profile.id) await ref.read(connectionNotifierProvider.notifier).reconnect(updated);
  }

  /// Asks how many of [profile]'s [count] proxies run, the fastest, or which ones, and applies the
  /// answer; one already running stays chosen. Nothing changes when the dialog is dismissed.
  Future<void> choose(ProfileEntity profile, int count) async {
    final current = profile.keepTop;
    final choice = await ref
        .read(dialogNotifierProvider.notifier)
        .showKeepTop(
          count: count,
          keep: current == keepTopAnswering || (current > 0 && current < count) ? current : keepTopDefault,
          quick: profile.userOverride?.keepTopQuick ?? true,
          firstFound: profile.userOverride?.keepTopFirstFound ?? false,
          countries: profile.userOverride?.keepTopCountries ?? const [],
          available: await countries(profile),
        );
    if (choice == null) return;
    if (choice.keep == KeepTopDialog.pickByHand) {
      await pick(profile);
    } else {
      await set(
        profile,
        choice.keep,
        quick: choice.quick,
        firstFound: choice.firstFound,
        countries: choice.countries,
      );
    }
  }

  /// Asks which of [profile]'s proxies run, and applies them; false when dismissed.
  Future<bool> pick(ProfileEntity profile) async {
    final proxies = await readProfileProxies(ref.read(profilePathResolverProvider).file(profile.id));
    if (proxies.isEmpty) return false;
    final chosen = await ref.read(dialogNotifierProvider.notifier).showKeepTags(profile: profile, proxies: proxies);
    if (chosen == null || chosen.isEmpty) return false;
    await setTags(profile, chosen);
    return true;
  }

  /// Runs all of [profile]'s proxies for a while, so the paused ones can be pinged and tested
  /// while the user chooses; [restore] puts the user's choice back.
  Future<void> wakeAll(ProfileEntity profile) =>
      _save(profile, (profile.userOverride ?? const UserOverride()).copyWith(keepTop: -1, keepTags: null));

  /// Puts back the choice [profile] had, after [wakeAll].
  Future<void> restore(ProfileEntity profile) => _save(profile, profile.userOverride ?? const UserOverride());
}
