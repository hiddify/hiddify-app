import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

part 'proxy_entity.freezed.dart';

@freezed
abstract class ProxyGroupEntity with _$ProxyGroupEntity {
  const ProxyGroupEntity._();

  const factory ProxyGroupEntity({
    required String tag,
    required String type,
    required String selected,
    @Default([]) List<ProxyItemEntity> items,
  }) = _ProxyGroupEntity;

  String get name => _sanitizedTag(tag);
}

@freezed
abstract class ProxyItemEntity with _$ProxyItemEntity {
  const ProxyItemEntity._();

  const factory ProxyItemEntity({
    required String tag,
    required String type,
    required int urlTestDelay,
    String? selectedTag,
  }) = _ProxyItemEntity;

  String get name => _sanitizedTag(tag);
  String? get selectedName => selectedTag == null ? null : _sanitizedTag(selectedTag!);
  bool get isVisible => !tag.contains("§hide§");
}

String _sanitizedTag(String tag) => tag.replaceFirst(RegExp(r"\§[^]*"), "").trimRight();
// bool get isVisible => !tag.contains("§hide§");

// Names the core gives its own groups (hiddify-core v2/config).
const lowestGroupTag = 'lowest';
const balanceGroupTag = 'balance';

/// Whether [tag] is the group the core made for a routing rule's proxy filter, or one of its auto
/// groups: the core marks them after their name, "<filter> §rule-1§" (hiddify-core route_rules.go).
/// Its shown name is the filter, and its auto groups show as lowest and balance.
bool isRuleGroupTag(String tag) => tag.contains('§rule-');

/// Whether [tag] is the group of a chain hop that takes its proxies from another profile (hiddify-core
/// chain_profile.go): "🔒 Extra Security · Profile §hide§" or "🔓 Unblocker · Profile §hide§". The
/// user picks in it as in a rule's group: one of its proxies, or its auto group.
bool isChainProfileGroupTag(String tag) => chainProfileGroupHop(tag) != null;

/// The hop whose group [tag] is, as in [isChainProfileGroupTag]; null for any other group.
ChainType? chainProfileGroupHop(String tag) => switch (groupTagName(tag)) {
  '🔒 Extra Security · Profile' => ChainType.extraSecurity,
  '🔓 Unblocker · Profile' => ChainType.unblocker,
  _ => null,
};

/// The hop of a proxy that a chain hop took from another profile, and the proxy's own tag in that
/// profile: the core names it after its tag there, with the hop after a §, "name § 🔓 Unblocker ·
/// Profile" (hiddify-core chain.go ChainProfileMemberTag). Null for any other tag, the main
/// profile's proxies among them.
({ChainType hop, String tag})? chainProfileMemberOf(String tag) {
  const hidden = ' §hide§';
  final name = tag.endsWith(hidden) ? tag.substring(0, tag.length - hidden.length) : tag;
  for (final (hop, suffix) in const [
    (ChainType.unblocker, ' § 🔓 Unblocker · Profile'),
    (ChainType.extraSecurity, ' § 🔒 Extra Security · Profile'),
  ]) {
    if (name.endsWith(suffix) && name.length > suffix.length) {
      return (hop: hop, tag: name.substring(0, name.length - suffix.length));
    }
  }
  return null;
}

/// The name the app shows for a group: the core's own groups are tags in the config, shown by
/// their name in the app's language: lowest as the fastest goal of auto select, balance, which
/// follows the goal chosen there, as auto. A profile's own group keeps its name.
String groupDisplayName(String name, TranslationsEn t) => switch (name) {
  lowestGroupTag => t.pages.settings.autoSelect.lowest,
  balanceGroupTag => t.pages.settings.autoSelect.balanceGroup,
  _ => name,
};

/// The strategies the core names in place of a server for a balancer that spreads connections
/// over several (hiddify-core proxy_info.go).
const _spreadingStrategies = {'pool', 'round-robin', 'consistent-hashing', 'sticky-sessions'};

/// Where one step of the connection (the server, or the chain hop) stands.
enum StepStatus {
  /// The step it dials through has not connected yet.
  waiting,
  connecting,

  /// The hop is still connecting after [ActiveProxyCardData.hopSlowAfter].
  slow,
  connected,
  failed,
}

/// What the home proxy card shows, taken from one message of the core's main list.
class ActiveProxyCardData {
  const ActiveProxyCardData({
    required this.server,
    required this.group,
    required this.hop,
    required this.chain,
    required this.hopMode,
    required this.serverStatus,
    required this.hopStatus,
    required this.mainGroup,
    required this.offerLowest,
  });

  /// How long the hop may connect before it counts as slow, then as failed. Psiphon gives up a
  /// round of tries after 60 s, then starts another.
  static const hopSlowAfter = Duration(seconds: 15);
  static const hopFailAfter = Duration(seconds: 60);

  /// Null while the main group has no selection.
  static ActiveProxyCardData? from(OutboundGroupList list, {required ChainStatus chain, required ChainMode hopMode}) {
    // The main group lists only the user's pick.
    final main = list.items.firstOrNull;
    final picked = main?.items.firstOrNull;
    if (main == null || picked == null) return null;
    // When the pick is a group, its own entry in the list holds the server it chose.
    final chosen = list.items.where((g) => g.tag == picked.tag).firstOrNull?.items.firstOrNull;
    final server = chosen ?? picked;
    final hop = !chain.isOff() && list.hasChainHop() ? list.chainHop : null;

    var serverStatus = _serverStatusOf(server);
    var hopStatus = chain.isOff() ? null : _hopStatusOf(hop);
    // A step dials through the one before it: extra security through the server, the server
    // through the unblocker. Until that one connects, the step's own results mean nothing.
    if (chain.isExtraSecurity() && serverStatus != StepStatus.connected) hopStatus = StepStatus.waiting;
    if (chain.isUnblocker() && hopStatus != StepStatus.connected) serverStatus = StepStatus.waiting;

    final lowest = list.items.where((g) => g.tag == lowestGroupTag).firstOrNull?.items.firstOrNull;
    return ActiveProxyCardData(
      server: server,
      group: picked.isGroup ? picked.name : null,
      hop: hop,
      chain: chain,
      hopMode: hopMode,
      serverStatus: serverStatus,
      hopStatus: hopStatus,
      mainGroup: main.tag,
      offerLowest:
          serverStatus == StepStatus.failed &&
          !picked.isGroup &&
          main.selectable &&
          lowest != null &&
          ConnectionConst.isValidDelay(lowest.urlTestDelay),
    );
  }

  static StepStatus _serverStatusOf(OutboundInfo server) => switch (server.urlTestDelay) {
    final delay when ConnectionConst.isValidDelay(delay) => StepStatus.connected,
    0 => StepStatus.connecting, // not tested yet
    _ => StepStatus.failed, // the test timed out
  };

  static StepStatus _hopStatusOf(OutboundInfo? hop) => switch (hop) {
    OutboundInfo(status: Status.FAILED) => StepStatus.failed,
    OutboundInfo(status: Status.READY, :final urlTestDelay) when ConnectionConst.isValidDelay(urlTestDelay) =>
      StepStatus.connected,
    // not listed yet, connecting, or not tested since it got ready
    _ => StepStatus.connecting,
  };

  /// This card once the hop has been connecting for [waited]: slow, then failed.
  ActiveProxyCardData hopWaited(Duration waited) => hopStatus != StepStatus.connecting || waited < hopSlowAfter
      ? this
      : ActiveProxyCardData(
          server: server,
          group: group,
          hop: hop,
          chain: chain,
          hopMode: hopMode,
          serverStatus: serverStatus,
          hopStatus: waited < hopFailAfter ? StepStatus.slow : StepStatus.failed,
          mainGroup: mainGroup,
          offerLowest: offerLowest,
        );

  /// The server that carries the traffic: the config the user picked, or the one its group chose.
  final OutboundInfo server;

  /// The group that chose the server ("lowest", "balance", …); null when the user picked it.
  final String? group;

  /// The chain hop as the core reports it: IP, ping and status. Null when the chain is off, or
  /// before the core lists it.
  final OutboundInfo? hop;

  final ChainStatus chain;

  /// The hop's mode, from the chain settings.
  final ChainMode hopMode;

  final StepStatus serverStatus;

  /// Null when the chain is off.
  final StepStatus? hopStatus;

  /// The main group's tag: "switch to lowest" changes its selection.
  final String mainGroup;

  /// The proxy the user picked failed while lowest's choice answers, so one tap moves the main group
  /// to lowest. A picked group, such as balance, is never offered the switch.
  final bool offerLowest;
}

extension OutboundInfoCard on OutboundInfo {
  /// Psiphon is up, but its server did not open the connection to this proxy's server (hiddify-sing-box
  /// protocol/psiphon/h_refused.go): its rules forbid the address, or that server did not answer it (#3215).
  bool get refusedByPsiphon =>
      error.contains('psiphon is connected, but its server could not or would not connect to this destination');

  /// The name, without the core's hidden suffix.
  String get name => _sanitizedTag(tag);

  /// The name, and the user's own proxy it dials through ("A → B"). The app's own hidden ones,
  /// such as the chain hop, are left out.
  String get nameWithDetour =>
      detour.isEmpty || detour.contains('§hide§') ? tagDisplay : '$tagDisplay → ${_sanitizedTag(detour)}';

  /// The name a list shows: [nameWithDetour], and a group of the core's own by its name in the
  /// app's language ([groupDisplayName]).
  String displayName(TranslationsEn t) => isGroup ? groupDisplayName(tagDisplay, t) : nameWithDetour;

  /// What a group uses now: the server it chose, or for a balancer that spreads connections,
  /// which the core says by its strategy ("pool"), several servers, in the app's language.
  String groupNowDisplay(TranslationsEn t) {
    final now = groupSelectedTagDisplay.trim();
    return _spreadingStrategies.contains(now) ? t.pages.settings.autoSelect.spreadNow : now;
  }

  /// An IP looked up in this run. The core sends the last run's IP, marked, until a lookup
  /// replaces it; it may have changed since, so it does not count.
  bool get hasIp => ipinfo.ip.isNotEmpty && !ipinfo.fromCache;

  /// What a proxies-page row shows: at rest when keep top left it so, else the core's [status]
  /// first, then for a ready proxy its ping.
  ProxyRowState get rowState => resting ? ProxyRowState.resting : _runningState;

  ProxyRowState get _runningState => switch (status) {
    Status.CONNECTING => ProxyRowState.connecting,
    Status.REGISTERING => ProxyRowState.registering,
    Status.SEARCHING => ProxyRowState.searching,
    Status.RECONNECTING => ProxyRowState.reconnecting,
    Status.FAILED => ProxyRowState.failed,
    _ => switch (urlTestDelay) {
      final delay when ConnectionConst.isValidDelay(delay) => ProxyRowState.ready,
      0 => ProxyRowState.untested,
      _ => ProxyRowState.pingFailed,
    },
  };

  /// [type] without the status mark the core adds while the proxy is not ready
  /// ("WARP ⏳ Connecting..."); the row shows the status its own way.
  String get typeWithoutStatus => status == Status.READY ? type : type.replaceFirst(_statusMark, '');

  /// A config the core could not read: it folds the reason into the type ("Invalid: bad uuid";
  /// hiddify-sing-box adapter/h_display.go).
  bool get isInvalid => _invalidType.hasMatch(typeWithoutStatus);
}

final _invalidType = RegExp(r'^Invalid:?\s+\S');

/// The endpoint the WARP scanner chose, as the core appends it to the display type
/// (" · 🔍 162.159.192.1:2408", " · 🔍 [2606:4700:…]:443"; hiddify-sing-box hiddify/warpscan/status.go).
final _scannerEndpoint = RegExp(r'^(.*?) · 🔍 (\[[0-9a-fA-F:]+\]:\d+|\d+\.\d+\.\d+\.\d+:\d+)(.*)$');

/// [type] split round the WARP scanner's endpoint: what comes before it, the endpoint, and what
/// follows it, such as the status mark. Null when the type has no endpoint.
({String before, String endpoint, String after})? splitScannerEndpoint(String type) {
  final m = _scannerEndpoint.firstMatch(type);
  return m == null ? null : (before: m[1]!, endpoint: m[2]!, after: m[3]!);
}

/// The core's status mark: a space, one of its emoji, then the word (hiddify-sing-box adapter/h_status.go).
final _statusMark = RegExp(r'\s+(⏳|⌛|🔍|❌|🔑)\s.*$');

/// A proxies-page row's state. [untested] waits for its first ping; [pingFailed] is ready but its
/// ping got no answer; [failed] is the core's FAILED, the proxy gave up; [resting] is one keep top
/// left at rest: not loaded and not tested until it is selected, tested or kept loaded.
enum ProxyRowState { ready, untested, pingFailed, connecting, registering, searching, reconnecting, failed, resting }

/// What the flag of a proxy shows: where its server is (the address it connects to), where it
/// exits (the address the internet sees), or both. A relay or a tunnel through a CDN has two
/// countries, and its name usually names the server's (#2837).
enum ProxyFlag {
  /// The exit's country, the flag the internet sees, with the server's in a bubble over it when
  /// they differ: "out in Germany, in through Iran". The default.
  bubble,

  /// The server's country and the exit's, the flag split along its diagonal when they differ.
  both,
  server,
  exit;

  String present(TranslationsEn t) => switch (this) {
    ProxyFlag.bubble => t.pages.proxies.flag.bubble,
    ProxyFlag.both => t.pages.proxies.flag.both,
    ProxyFlag.server => t.pages.proxies.flag.server,
    ProxyFlag.exit => t.pages.proxies.flag.exit,
  };
}

/// How a flag with two countries draws the server's: in a bubble over the exit's flag, or as the
/// top half of a flag split along its diagonal.
enum ProxyFlagLook { bubble, split }

/// The countries a proxy's flag shows: [main] alone, or [main], the exit, with [server] drawn as
/// [look] says: in a bubble over it, or in the top corner of a flag split along the diagonal.
typedef ProxyFlagCountries = ({IpInfo main, IpInfo? server, ProxyFlagLook look});

extension OutboundInfoFlag on OutboundInfo {
  /// Where its server is, once the core has looked it up; [ipinfo] is where it exits. A group
  /// carries its chosen member's. Null for a proxy without a single server, or one not looked up yet.
  IpInfo? get serverInfo => hasServerIpinfo() && serverIpinfo.countryCode.isNotEmpty ? serverIpinfo : null;

  /// What its flag shows for [mode]. Both countries only when they differ: the same country on
  /// both sides is one flag. When the server is not known yet the exit stands for both.
  ProxyFlagCountries flagCountries(ProxyFlag mode) {
    final server = serverInfo;
    final look = mode == ProxyFlag.both ? ProxyFlagLook.split : ProxyFlagLook.bubble;
    return switch (mode) {
      ProxyFlag.exit => (main: ipinfo, server: null, look: look),
      ProxyFlag.server when server != null => (main: server, server: null, look: look),
      ProxyFlag.server => (main: ipinfo, server: null, look: look),
      ProxyFlag.both || ProxyFlag.bubble
          when server != null &&
              ipinfo.countryCode.isNotEmpty &&
              server.countryCode.toUpperCase() != ipinfo.countryCode.toUpperCase() =>
        (main: ipinfo, server: server, look: look),
      ProxyFlag.both || ProxyFlag.bubble => (
        main: ipinfo.countryCode.isEmpty && server != null ? server : ipinfo,
        server: null,
        look: look,
      ),
    };
  }
}

/// The name a group's tag shows, without the core's marks after it ("§rule-1§", "§hide§").
String groupTagName(String tag) => _sanitizedTag(tag);
