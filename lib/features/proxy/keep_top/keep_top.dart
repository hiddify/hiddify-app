import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_hop_filters.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'keep_top.g.dart';

// Keep top: of a profile with many proxies, the core runs only the fastest few, picked by their
// first pings, and stops the others (hiddify-core v2/hcore/keep_top.go). How many is the profile's
// `keep-top`: the user's choice in its user override, else the subscription's `keep-top` header,
// else [keepTopDefault]; -1 runs them all. The user changes it, with the rest of the filter,
// in one dialog (KeepTopDialog).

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

/// The securities the filter offers, as the core names them (hiddify-core config.ProxySecurity).
const offeredSecurities = ['reality', 'tls'];

/// The proxies of a profile's config, as the core counts them for keep top (UserProxyTags).
int countProxies(String config) => profileProxies(config).length;

/// A proxy of a profile: its tag, its sing-box type (`vless`, `shadowsocks`, ...), its transport
/// ([proxyTransport]) and its security ([proxySecurity]), each null for a protocol with none to choose, and
/// the port of its server ([proxyPort]), null without a single one.
typedef ProfileProxy = ({String tag, String type, String? transport, String? security, int? port});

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

/// The port of the server of the proxy [out] of a config, as the core tells it for `keep-top-ports`
/// (hiddify-core config.ProxyPort); null for one with no single port: port hopping, a WireGuard of several
/// peers, or a protocol that finds its server itself (WARP, Psiphon).
int? proxyPort(Map<dynamic, dynamic> out) {
  int? valid(Object? port) => port is int && port > 0 ? port : null;
  final type = out['type'];
  if (const {'hysteria', 'hysteria2'}.contains(type)) {
    final hopping = out['server_ports'];
    if (hopping is String && hopping.isNotEmpty || hopping is List && hopping.isNotEmpty) return null;
  }
  final peer = switch (out['peers']) {
    [final Map<dynamic, dynamic> only] => only,
    _ => null,
  };
  if (const {'wireguard', 'awg'}.contains(type)) return valid(peer?['port']);
  if (type == 'wireguard_legacy' && (out['server'] ?? '') == '' && peer != null) return valid(peer['server_port']);
  return valid(out['server_port']);
}

/// The transport of the proxy [out] of a config, as the core names it in `keep-top-transports`
/// (hiddify-core config.ProxyTransport): `tcp`, `ws`, `grpc`, `xhttp`, ...; null for a protocol
/// that has no transport of its own to choose (Shadowsocks, Hysteria2, WireGuard, ...).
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

/// The protocols, transports, securities and server ports a profile's proxies are of, with how many proxies
/// each has, the most first.
typedef ProxyKinds = ({
  List<(String, int)> protocols,
  List<(String, int)> transports,
  List<(String, int)> securities,
  List<(int, int)> ports,
});

/// The kinds of [proxies], for [ProxyKinds].
ProxyKinds kindsOf(Iterable<ProfileProxy> proxies) {
  List<(T, int)> counted<T extends Comparable<dynamic>>(Iterable<T?> values) {
    final counts = <T, int>{};
    for (final value in values) {
      if (value != null && value != '') counts[value] = (counts[value] ?? 0) + 1;
    }
    return [for (final e in counts.entries) (e.key, e.value)]
      ..sort((a, b) => a.$2 != b.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  }

  // a config the core could not read is no protocol to choose; the list's "invalid" filter is for it
  bool readable(String type) => !const {'invalid', 'hinvalid'}.contains(type.toLowerCase());

  return (
    protocols: counted(proxies.map((p) => p.type).where(readable)),
    transports: counted(proxies.map((p) => p.transport)),
    securities: counted(proxies.map((p) => p.security)),
    ports: counted(proxies.map((p) => p.port)),
  );
}

/// Whether a proxy of [type], [transport], [security] and [port] is of the kinds kept, as the core tells it
/// (config.KindProxies): of one of [protocols], one of [transports], one of [securities] and one of [ports],
/// each any when empty, the names in lower case. One with no transport, security or port of its own (null) is
/// kept when its protocol is named, and not when only those are.
bool isOfKinds(
  String type,
  String? transport,
  String? security,
  int? port, {
  required Set<String> protocols,
  required Set<String> transports,
  required Set<String> securities,
  required Set<int> ports,
}) {
  final named = protocols.contains(type.toLowerCase());
  bool fits<T>(Set<T> kinds, T? kind) => kinds.isEmpty || (kind == null ? named : kinds.contains(kind));
  return (protocols.isEmpty || named) && fits(transports, transport) && fits(securities, security) && fits(ports, port);
}

/// What the kinds ticked in the filter dialog leave of a profile's proxies: [kept], how many run (all of
/// them when none is left, as in the core), and beside each choice how many it stands for with what is
/// ticked in the other sections: ticked, a protocol of [protocols], a transport of [transports], a security
/// of [securities] or a port of [ports] brings that many.
typedef KindCounts = ({
  int kept,
  Map<String, int> protocols,
  Map<String, int> transports,
  Map<String, int> securities,
  Map<int, int> ports,
});

/// The [KindCounts] of [proxies]. [protocols] run alone ([only]), or are left out.
KindCounts countKinds(
  Iterable<ProfileProxy> proxies, {
  required Set<String> protocols,
  required bool only,
  required Set<String> transports,
  required Set<String> securities,
  required Set<int> ports,
}) {
  final byProtocol = <String, int>{};
  final byTransport = <String, int>{};
  final bySecurity = <String, int>{};
  final byPort = <int, int>{};
  var (kept, notDropped) = (0, 0);
  for (final p in proxies) {
    final type = p.type.toLowerCase();
    bool fits({Set<String>? of, Set<String>? over, Set<String>? secured, Set<int>? on}) => isOfKinds(
      type,
      p.transport,
      p.security,
      p.port,
      protocols: of ?? (only ? protocols : const {}),
      transports: over ?? transports,
      securities: secured ?? securities,
      ports: on ?? ports,
    );
    // left out, a protocol is not named: what has no transport then goes with the transports ticked
    if (fits(of: only ? {type} : const {})) byProtocol[type] = (byProtocol[type] ?? 0) + 1;
    if (!only && protocols.contains(type)) continue;
    notDropped++;
    if (fits()) kept++;
    if (p.transport case final transport? when fits(over: const {})) {
      byTransport[transport] = (byTransport[transport] ?? 0) + 1;
    }
    if (p.security case final security? when fits(secured: const {})) {
      bySecurity[security] = (bySecurity[security] ?? 0) + 1;
    }
    if (p.port case final port? when fits(on: const {})) byPort[port] = (byPort[port] ?? 0) + 1;
  }
  if (kept == 0) kept = notDropped > 0 ? notDropped : proxies.length;
  return (kept: kept, protocols: byProtocol, transports: byTransport, securities: bySecurity, ports: byPort);
}

/// How many of [proxies] are of [protocols], of [transports], of [security] and on [ports] (each any when
/// empty), as the core keeps them (config.KindProxies): when none is, they all
/// run, and it is all of them.
int countOfKinds(
  Iterable<ProfileProxy> proxies,
  Iterable<String> protocols,
  Iterable<String> transports, [
  Iterable<String> security = const [],
  Iterable<int> ports = const [],
]) {
  final ps = {for (final p in protocols) p.toLowerCase()};
  final ts = {for (final t in transports) t.toLowerCase()};
  final ss = {for (final s in security) s.toLowerCase()};
  final on = ports.toSet();
  final all = proxies.length;
  if (ps.isEmpty && ts.isEmpty && ss.isEmpty && on.isEmpty) return all;
  final n = proxies
      .where(
        (p) => isOfKinds(p.type, p.transport, p.security, p.port, protocols: ps, transports: ts, securities: ss, ports: on),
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
      proxies.add((
        tag: tag,
        type: type,
        transport: proxyTransport(out),
        security: proxySecurity(out),
        port: proxyPort(out),
      ));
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

  /// The most proxies that run when only the working ones do ([keepTopAnswering]); 0 for no limit.
  int get keepTopMax => userOverride?.keepTopMax ?? 0;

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

  /// The ports of the servers of the proxies that run, and only them; none for any.
  List<int> get keepTopPorts => userOverride?.keepTopPorts ?? const [];

  /// The ping limit in milliseconds: keep top keeps only the proxies that answer within it, the
  /// slower ones rest; 0 for none.
  int get keepTopMaxPing => userOverride?.keepTopMaxPing ?? 0;

  /// Whether only the proxies whose server is in the country of their exit are kept.
  bool get keepTopSameCountry => userOverride?.keepTopSameCountry ?? false;

  /// Whether only proxies of some protocols, transports, security or ports run.
  bool get keepsKinds =>
      keepTopProtocols.isNotEmpty ||
      keepTopTransports.isNotEmpty ||
      keepTopSecurity.isNotEmpty ||
      keepTopPorts.isNotEmpty;

  /// Whether anything but the count says which of its proxies run: the user's picks, the ping limit,
  /// or a kind, region or name kept or left out.
  bool get filters =>
      keepTags.isNotEmpty ||
      keepsKinds ||
      keepTopMaxPing > 0 ||
      keepTopSameCountry ||
      (userOverride?.keepTopCountries ?? const []).isNotEmpty ||
      ProfileParser.filterOverride(userOverride).isNotEmpty;

  /// Whether the proxy list offers keep top for its [total] proxies: a big profile, or one whose
  /// keep top was chosen, by the user or the subscription, even "all", so it can be changed back.
  bool offersKeepTop(int total) =>
      total > bigProfileProxies ||
      userOverride?.keepTop != null ||
      keepTags.isNotEmpty ||
      keepsKinds ||
      keepTopMaxPing > 0 ||
      keepTopSameCountry ||
      keepTopHeader != null;

  /// Keep top leaves some of the profile's proxies at rest: a count, the answering ones, the
  /// ones of some countries, or with their server in the country of their exit, or the ones within
  /// the ping limit.
  bool get keepsTop =>
      keepTags.isEmpty &&
      (keepTop > 0 ||
          keepTop == keepTopAnswering ||
          keepTopMaxPing > 0 ||
          keepTopSameCountry ||
          (userOverride?.keepTopCountries?.isNotEmpty ?? false));
}

/// The filter behind the group the proxies page shows: of the profile whose proxies are in it. For the group of
/// a chain hop that takes them from another profile, that is the hop's own filter for that profile, and
/// `profile` has it in place of its own (ProfileEntity.asHop). Null while there is no profile.
@riverpod
({ProfileEntity profile, ChainType? hop})? shownFilter(Ref ref) {
  final shown = ref.watch(proxiesOverviewNotifierProvider.select((group) => group.value?.tag));
  final hop = shown == null ? null : chainProfileGroupHop(shown);
  final profile = hop == null
      ? ref.watch(activeProfileProvider).value
      : ref.watch(chainProfileNotifierProvider(hop)).value?.asHop;
  return profile == null ? null : (profile: profile, hop: hop);
}

/// Changes which proxies of a profile run: as the main profile, or, with a `hop`, in the chain hop that
/// takes its proxies from it. The two are apart: each has its own filter (UserOverride.hopFilter), and
/// the profile given with a `hop` is ProfileEntity.asHop, with the hop's.
@Riverpod(keepAlive: true)
class KeepTopNotifier extends _$KeepTopNotifier with AppLogger {
  @override
  void build() {}

  /// Every save, one after the other: a picker that puts back what it woke must not overwrite the
  /// choice saved right after it.
  Future<void> _last = Future.value();

  /// Runs [write] after those before it, then the connection with the profile it gives, if any. Only the write is
  /// waited for by the next one: a reconnect waits for a connection on its way, or for a dialog, and a choice made
  /// meanwhile was not saved until then. They are asked for in the order of the writes, and the newest wins
  /// (`ConnectionNotifier.reconnect`).
  Future<void> _inOrder(Future<ProfileEntity?> Function() write) async {
    Future<void>? applied;
    final done = _last.then((_) async {
      final profile = await write();
      if (profile == null) return;
      applied = ref.read(connectionNotifierProvider.notifier).reconnect(profile)..ignore();
    });
    _last = done.catchError((Object e, StackTrace st) => loggy.warning('could not apply keep top', e, st));
    await done;
    await applied;
  }

  /// Keeps the proxies of any region in [profile] again, at once.
  Future<void> anyRegion(ProfileEntity profile, {ChainType? hop}) =>
      _save(profile, (profile.userOverride ?? const UserOverride()).copyWith(keepTopCountries: null), hop);

  /// Whether the connection runs the proxies of the profile [id]: as the main one, or in [hop].
  Future<bool> _isRun(String id, ChainType? hop) async {
    if (hop == null) return (await ref.read(activeProfileProvider.future))?.id == id;
    return ref.read(activeChainProvider).runsProfile(hop) &&
        (await ref.read(chainProfileNotifierProvider(hop).future))?.id == id;
  }

  /// The countries of [profile]'s proxies, with how many each has: where a running proxy's IP
  /// is, else the flag in its name. The most proxies first, then in [preferredCountries]' order.
  Future<List<(String, int)>> countries(ProfileEntity profile, {ChainType? hop}) async {
    final proxies = await readProfileProxies(ref.read(profilePathResolverProvider).file(profile.id));
    // another profile's proxies say nothing of these
    final live = await _isRun(profile.id, hop)
        ? ref.read(proxiesOverviewNotifierProvider.notifier).running(hop)
        : const <String, OutboundInfo>{};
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

  /// Keeps the proxy [tag] of [profile] loaded whatever its ping ([keep]), or leaves it to keep
  /// top again, and applies it at once when the profile is connected: the core takes it without
  /// a restart.
  Future<void> setPinned(ProfileEntity profile, String tag, {required bool keep, ChainType? hop}) {
    final pinned = {...profile.keepTopPinned};
    if (!(keep ? pinned.add(tag) : pinned.remove(tag))) return Future.value();
    return _save(profile, (profile.userOverride ?? const UserOverride()).copyWith(keepTopPinned: pinned.toList()), hop);
  }

  Future<void> _save(ProfileEntity profile, UserOverride override, ChainType? hop) =>
      _inOrder(() => hop == null ? _write(profile, override) : _writeHop(profile.id, override, hop));

  /// Saves [override]; gives the profile with it when it is the one connected.
  Future<ProfileEntity?> _write(ProfileEntity profile, UserOverride override) async {
    final updated = profile.copyWith(userOverride: override);
    final saved = await ref.read(profileRepositoryProvider).requireValue.setUserOverride(profile.id, override).run();
    if (saved.isLeft()) {
      loggy.warning('could not save keep top for the profile: $saved');
      return null;
    }
    return await _isRun(profile.id, null) ? updated : null;
  }

  /// Saves [filter] as what [hop] runs of the profile [id], whose own filter stays; gives the profile
  /// connected when it goes through that hop.
  Future<ProfileEntity?> _writeHop(String id, UserOverride filter, ChainType hop) async {
    // as saved now: the profile the dialog was given has the hop's filter, not its own
    final profile = await _saved(id);
    if (profile == null) return null;
    final override = (profile.userOverride ?? const UserOverride()).copyWith(
      hopFilter: filter == const UserOverride() ? null : filter,
    );
    final saved = await ref.read(profileRepositoryProvider).requireValue.setUserOverride(id, override).run();
    if (saved.isLeft()) {
      loggy.warning('could not save the filter of the hop: $saved');
      return null;
    }
    // it read the profile once, and what it has is shown
    ChainType.values.map(chainProfileNotifierProvider.call).forEach(ref.invalidate);
    return _throughHop(id, hop);
  }

  /// The profile connected, when it goes through [hop] with the proxies of the profile [id].
  Future<ProfileEntity?> _throughHop(String id, ChainType hop) async {
    if (!await _isRun(id, hop)) return null;
    final active = await ref.read(activeProfileProvider.future);
    return active == null ? null : _saved(active.id);
  }

  /// Shows [KeepTopDialog] for [profile], saves its answer in one change, and applies it at once when
  /// the profile is connected. Nothing changes when the dialog is dismissed.
  Future<void> choose(ProfileEntity profile, {ChainType? hop}) async {
    final edited = await edit(profile, hop: hop);
    if (edited == null || edited == (profile.userOverride ?? const UserOverride())) return;
    await _save(profile, edited, hop);
  }

  /// Shows [KeepTopDialog] for [profile], connected or not, and gives its override with the answer,
  /// not saved; null when dismissed.
  Future<UserOverride?> edit(ProfileEntity profile, {ChainType? hop}) async => ref
      .read(dialogNotifierProvider.notifier)
      .showKeepTop(
        profile: profile,
        proxies: await readProfileProxies(ref.read(profilePathResolverProvider).file(profile.id)),
        regions: await countries(profile, hop: hop),
        currentPing: await _currentPing(profile, hop),
        hop: hop,
      );

  /// The ping of the proxy in use, in milliseconds; null when [profile] is not the one connected, or
  /// its proxy has not answered.
  Future<int?> _currentPing(ProfileEntity profile, ChainType? hop) async {
    if (!await _isRun(profile.id, hop)) return null;
    final main = ref.read(mainOutboundsNotifierProvider).value;
    final ping = hop == null
        ? main?.items.firstOrNull?.items.firstOrNull?.urlTestDelay
        : main?.chainHop.urlTestDelay;
    return ping != null && ConnectionConst.isValidDelay(ping) ? ping : null;
  }

  /// Runs all the proxies of the profile [id] for a while, so the paused ones can be pinged and tested
  /// while the user chooses; [restore] ends it. Only the connection has it: the profile keeps what is
  /// saved, also when the system ends the app meanwhile.
  Future<void> wakeAll(String id, {ChainType? hop}) => _inOrder(() async {
    if (hop != null) {
      ref.read(chainHopFiltersProvider).awake = id;
      return _throughHop(id, hop);
    }
    final profile = await _saved(id);
    if (profile == null || !await _isRun(id, null)) return null;
    final override = profile.userOverride ?? const UserOverride();
    return profile.copyWith(userOverride: override.copyWith(keepTop: -1, keepTags: null));
  });

  /// Runs what the profile [id] has saved again, after [wakeAll].
  Future<void> restore(String id, {ChainType? hop}) => _inOrder(() async {
    if (hop != null) {
      ref.read(chainHopFiltersProvider).awake = null;
      return _throughHop(id, hop);
    }
    final profile = await _saved(id);
    return profile != null && await _isRun(id, null) ? profile : null;
  });

  Future<ProfileEntity?> _saved(String id) async =>
      (await ref.read(profileRepositoryProvider).requireValue.getById(id).run()).getOrElse((_) => null);
}
