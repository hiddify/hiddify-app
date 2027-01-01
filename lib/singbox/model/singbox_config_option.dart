import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/model/optional_range.dart';
import 'package:hiddify/core/utils/json_converters.dart';
import 'package:hiddify/features/log/model/log_level.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

part 'singbox_config_option.freezed.dart';
part 'singbox_config_option.g.dart';

@freezed
abstract class SingboxConfigOption with _$SingboxConfigOption {
  const SingboxConfigOption._();

  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxConfigOption({
    required String region,
    @Default(DefaultProxy.lowest) DefaultProxy defaultProxy,
    // required bool blockAds,
    @Default(true) bool useSystemTlsEngine,
    @Default(CertificateStore.chrome) CertificateStore certificateStore,
    required bool executeConfigAsIs,
    required LogLevel logLevel,

    /// The end of [logLevel], when it is for a while (a trace session from Report a problem): the
    /// core goes back to [logLevelAfter] then by itself, also when the app is not running.
    DateTime? logLevelUntil,
    LogLevel? logLevelAfter,
    required bool resolveDestination,

    /// Rejects the QUIC bound for the proxy (`block-quic`), so apps fall back to TCP at once. The
    /// user's switch (ConfigOptions.blockQuic); a subscription's `block-quic: false` header only turns
    /// it off for its servers (ConfigOptionRepository.keepOwnBlockQuic). Null leaves the core's default.
    bool? blockQuic,

    /// What to do with the TUN connections no app owns (`unowned-tun`, Android).
    @Default(UnownedTun.off) UnownedTun unownedTun,

    /// Where the traffic no routing rule matches goes (`default-outbound`): the proxy, direct, or blocked.
    @Default(DefaultOutbound.proxy) DefaultOutbound defaultOutbound,

    /// Blocks a rule whose proxy filter can not be applied, instead of the main proxy (`strict-proxy-filter`).
    @Default(false) bool strictProxyFilter,

    /// Uses every network of the device at once: the core spreads the connections to the proxies over
    /// Wi-Fi, mobile data and Ethernet. `network-bonding` is the core's name for it.
    // ignore: invalid_annotation_target
    @JsonKey(name: 'network-bonding') @Default(false) bool combineNetworks,
    required IPv6Mode ipv6Mode,
    required String remoteDnsAddress,

    /// Only [remoteDnsAddress] answers, with no fallback server (`remote-dns-only`).
    @Default(false) bool remoteDnsOnly,
    required DomainStrategy remoteDnsDomainStrategy,
    required String directDnsAddress,
    required DomainStrategy directDnsDomainStrategy,
    required int mixedPort,
    required int tproxyPort,
    required int directPort,
    required int redirectPort,
    required bool enableMixedPort,
    required bool enableTproxyPort,
    required bool enableDirectPort,
    required bool enableRedirectPort,
    required TunImplementation tunImplementation,
    required int mtu,
    required bool strictRoute,

    /// Linux: whether the TUN may use nftables routing (sing-box `auto_redirect`) where the core can.
    /// Off, it routes by ip rules only, which honour the routes other VPNs add. Router mode always
    /// uses it (the core decides).
    @Default(true) bool autoRedirect,

    /// The IPs and CIDR ranges the TUN leaves out of its routes, the user's turned on ones
    /// (`ConfigOptions.tunExcludeRanges`): the system sends them as if the VPN were off. The core
    /// ignores them behind the kill switch, and on a Linux TUN without auto redirect, where the
    /// system's own routes already come first.
    @Default(<String>[]) List<String> routeExcludeAddress,
    required String connectionTestUrl,

    /// Subscription `ipinfo-url` override — custom ipapi-compatible geolocation endpoint.
    String? ipinfoUrl,

    /// The profile's `keep-top`: how many of its proxies the core keeps running, the fastest; -1
    /// for all of them.
    @Default(-1) int keepTop,

    /// The most proxies that run when only the working ones do (`keep-top-max`); 0 for no limit.
    @Default(0) int keepTopMax,

    /// Whether keep top may pick before every proxy is tested (`keep-top-quick`).
    @Default(false) bool keepTopQuick,

    /// Whether keep top ends its pick once `keepTop` proxies answer (`keep-top-first-found`).
    @Default(false) bool keepTopFirstFound,

    /// The countries keep top keeps proxies of (`keep-top-countries`); empty for any.
    @Default(<String>[]) List<String> keepTopCountries,

    /// Whether keep top keeps only proxies whose server is in the country of their exit
    /// (`keep-top-same-country`).
    @Default(false) bool keepTopSameCountry,

    /// The protocols and transports of the proxies that run (`keep-top-protocols`,
    /// `keep-top-transports`); empty for any.
    @Default(<String>[]) List<String> keepTopProtocols,
    @Default(<String>[]) List<String> keepTopTransports,

    /// The security of the proxies that run (`keep-top-security`); empty for any.
    @Default(<String>[]) List<String> keepTopSecurity,

    /// The ports of the servers of the proxies that run (`keep-top-ports`); empty for any.
    @Default(<int>[]) List<int> keepTopPorts,

    /// The ping limit keep top keeps proxies within, in milliseconds (`keep-top-max-ping`); 0 for none.
    @Default(0) int keepTopMaxPing,

    /// The profile's proxies keep top keeps loaded whatever their ping (`keep-top-pinned`).
    @Default(<String>[]) List<String> keepTopPinned,

    /// The profile's proxies the user chose to run, and only them (`keep-tags`).
    @Default(<String>[]) List<String> keepTags,

    /// The profile's filter (`keep-names`, `drop-names`, `keep-protocols`, `drop-protocols`,
    /// `keep-countries`, `drop-countries`, `drop-insecure`, `drop-duplicates`): which of its
    /// proxies run (hiddify-core config.FilteredProxies).
    @Default(<String>[]) List<String> keepNames,
    @Default(<String>[]) List<String> dropNames,
    @Default(<String>[]) List<String> keepProtocols,
    @Default(<String>[]) List<String> dropProtocols,
    @Default(<String>[]) List<String> keepCountries,
    @Default(<String>[]) List<String> dropCountries,
    @Default(false) bool dropInsecure,
    @Default(false) bool dropDuplicates,
    @IntervalInSecondsConverter() required Duration urlTestInterval,

    /// Auto select by real speed test (`transfer-check`): off by default, and off with both sizes 0.
    @Default(SingboxTransferCheckOption()) SingboxTransferCheckOption transferCheck,
    required bool enableClashApi,
    required int clashApiPort,

    /// Whether the core looks for the program of each connection (`find-process`), which the
    /// connections page shows.
    @Default(false) bool findProcess,

    /// Whether every Psiphon outbound, the chain hop or the profile's own, waits longer for the
    /// server of its last tunnel (`psiphon-keep-server`), so the exit IP stays the same after a
    /// reconnect while that server answers; a reconnect is slower when it does not.
    @Default(false) bool psiphonKeepServer,
    required bool enableTun,

    /// Router mode (`router-mode`): the TUN, for the whole network this Linux device routes.
    @Default(false) bool routerMode,

    /// The kill switch (`kill-switch`): on a computer the VPN service keeps a firewall rule that
    /// blocks everything outside the tunnel while [killSwitchFirewall] is on too (hiddify-core
    /// v2/killswitch), letting the local network through while [killSwitchAllowLan] is on.
    @Default(false) bool killSwitch,
    @Default(true) bool killSwitchAllowLan,
    @Default(true) bool killSwitchFirewall,
    // required bool enableTunService,
    required bool setSystemProxy,
    // required bool bypassLan,
    required bool allowConnectionFromLan,
    required String lanSharingPassword,
    required int lanSharingPort,
    /// Only these addresses (an IP or a CIDR range) of the local network may use the shared ports
    /// (`lan-sharing-allowed-ips`); every one when empty.
    @Default(<String>[]) List<String> lanSharingAllowedIps,

    /// The Wi-Fi networks (SSIDs) the VPN is shared on (`lan-sharing-trusted-wifi`); on any other network
    /// the shared ports refuse every connection. Every network when empty.
    @Default(<String>[]) List<String> lanSharingTrustedWifi,

    /// With [lanSharingTrustedWifi] set, whether a wired network (no Wi-Fi) is trusted too.
    @Default(true) bool lanSharingTrustWired,
    required bool localProxyAuth,
    required bool localProxyInVpn,

    /// The app's own port into the core in VPN mode, always asking for [appProxySecret] (see
    /// appProxyProvider): Android leaves the app outside its VPN. 0: none.
    @Default(0) int appProxyPort,
    @Default('') String appProxySecret,
    required bool enableFakeDns,
    // required bool enableDnsRouting,
    required bool independentDnsCache,
    required Map<String, dynamic> routeRule,
    // required SingboxMuxOption mux,
    required SingboxTlsTricks tlsTricks,
    required ChainStatus chainStatus,
    required SingboxExtraSecurityOption extraSecurity,
    required SingboxUnblockerOption unblocker,
    @Default(SingboxPanelOption()) SingboxPanelOption panel,
  }) = _SingboxConfigOption;

  /// The mode of the chain hop the core runs: the unblocker's or the extra security's, by
  /// [chainStatus]; null while the chain is off. Both modes are always sent, but the core builds
  /// only the hop [chainStatus] names, so only its consent is needed.
  ChainMode? get chainModeInUse => switch (chainStatus) {
    ChainStatus.off => null,
    ChainStatus.extraSecurity => ChainMode.fromKey(extraSecurity.mode),
    ChainStatus.unblocker => ChainMode.fromKey(unblocker.mode),
  };

  String format() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toJson());
  }

  factory SingboxConfigOption.fromJson(Map<String, dynamic> json) => _$SingboxConfigOptionFromJson(json);
}

@freezed
abstract class SingboxExtraSecurityOption with _$SingboxExtraSecurityOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxExtraSecurityOption({
    // the core's key (ChainMode.coreKey): a WARP hop's names its tunnel
    required String mode,
    required SingboxExtraSecurityWarpOption warp,
    required SingboxExtraSecurityPsiphonOption psiphon,
    required SingboxExtraSecurityProfileOption profile,
  }) = _SingboxExtraSecurityOption;

  factory SingboxExtraSecurityOption.fromJson(Map<String, dynamic> json) => _$SingboxExtraSecurityOptionFromJson(json);
}

@freezed
abstract class SingboxUnblockerOption with _$SingboxUnblockerOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxUnblockerOption({
    // the core's key (ChainMode.coreKey): a WARP hop's names its tunnel
    required String mode,
    required SingboxUnblockerWarpOption warp,
    required SingboxUnblockerPsiphonOption psiphon,
    required SingboxUnblockerProfileOption profile,
  }) = _SingboxUnblockerOption;

  factory SingboxUnblockerOption.fromJson(Map<String, dynamic> json) => _$SingboxUnblockerOptionFromJson(json);
}

/// The endpoint scan of a WARP hop. Zero and empty keep the scanner's own defaults.
@freezed
abstract class SingboxWarpScannerOption with _$SingboxWarpScannerOption {
  const SingboxWarpScannerOption._();

  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxWarpScannerOption({
    // tries the noise presets until one gets through, and remembers it for the network
    @Default(true) bool searchNoise,
    // milliseconds
    @Default(0) int maxRtt,
    @Default(0) int timeout,
    @Default(0) int count,
    @Default(0) int concurrency,
    // empty: the tunnel's own ports and Cloudflare's ranges
    @Default(<int>[]) List<int> ports,
    @Default(<String>[]) List<String> cidrs,
    // Cloudflare data centers by airport code: the only ones to use (empty: all), and those never used
    @Default(<String>[]) List<String> colos,
    @Default(<String>[]) List<String> excludeColos,
  }) = _SingboxWarpScannerOption;

  /// Null when it changes nothing, so the core keeps its own defaults.
  SingboxWarpScannerOption? get orNull => this == const SingboxWarpScannerOption() ? null : this;

  factory SingboxWarpScannerOption.fromJson(Map<String, dynamic> json) => _$SingboxWarpScannerOptionFromJson(json);
}

/// The MASQUE tunnel of a WARP hop (the masque and auto tunnels).
@freezed
abstract class SingboxWarpMasqueOption with _$SingboxWarpMasqueOption {
  const SingboxWarpMasqueOption._();

  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxWarpMasqueOption({
    // auto (HTTP/3, falling back to HTTP/2), h3 or h2; a hop behind a detour runs h2 anyway
    @Default('auto') String vhttp,
    @Default('') String serverName,
    @Default(false) bool useIpv6,
    // seconds
    @Default(0) int udpTimeout,
    @Default(0) int udpKeepalive,
    @Default(0) int udpInitialPacketSize,
    @Default(0) int reconnectDelay,
    // for a network that blocks QUIC with a connection ID; Cloudflare ends some connections without one
    @Default(false) bool disableConnectionId,
    @Default(false) bool tlsInsecure,
    @Default(false) bool tlsFragment,
    // milliseconds
    @Default(0) int tlsFragmentFallbackDelay,
    @Default(false) bool tlsRecordFragment,
    @Default(false) bool echEnabled,
    @Default('') String echConfig,
    @Default('') String echQueryServerName,
  }) = _SingboxWarpMasqueOption;

  /// Null when it changes nothing, so the core keeps its own defaults.
  SingboxWarpMasqueOption? get orNull => this == const SingboxWarpMasqueOption() ? null : this;

  factory SingboxWarpMasqueOption.fromJson(Map<String, dynamic> json) => _$SingboxWarpMasqueOptionFromJson(json);
}

/// The AmneziaWG tunnel of a WARP hop (the awg and auto tunnels). All zero keeps the core's preset.
@freezed
abstract class SingboxWarpAwgOption with _$SingboxWarpAwgOption {
  const SingboxWarpAwgOption._();

  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxWarpAwgOption({
    @Default(0) int jc,
    @Default(0) int jmin,
    @Default(0) int jmax,
    @Default(0) int s1,
    @Default(0) int s2,
    @Default(0) int s3,
    @Default(0) int s4,
    @Default('') String h1,
    @Default('') String h2,
    @Default('') String h3,
    @Default('') String h4,
    @Default('') String i1,
    @Default('') String i2,
    @Default('') String i3,
    @Default('') String i4,
    @Default('') String i5,
  }) = _SingboxWarpAwgOption;

  /// Null when it changes nothing, so the core keeps its own preset.
  SingboxWarpAwgOption? get orNull => this == const SingboxWarpAwgOption() ? null : this;

  factory SingboxWarpAwgOption.fromJson(Map<String, dynamic> json) => _$SingboxWarpAwgOptionFromJson(json);
}

@freezed
abstract class SingboxExtraSecurityWarpOption with _$SingboxExtraSecurityWarpOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxExtraSecurityWarpOption({
    required String licenseKey,
    // extra security dials through the user's pick, so it never scans (see WarpEndpointSource.of)
    @Default(WarpEndpointSource.profile) WarpEndpointSource endpoint,
    @Default('') String cleanIp,
    @Default(0) int cleanPort,
    // 0: the tunnel's own, smaller inside another proxy
    @Default(0) int mtu,
    SingboxWarpMasqueOption? masque,
    SingboxWarpAwgOption? awg,
  }) = _SingboxExtraSecurityWarpOption;

  factory SingboxExtraSecurityWarpOption.fromJson(Map<String, dynamic> json) =>
      _$SingboxExtraSecurityWarpOptionFromJson(json);
}

@freezed
abstract class SingboxUnblockerWarpOption with _$SingboxUnblockerWarpOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxUnblockerWarpOption({
    required String licenseKey,
    @Default(WarpEndpointSource.scan) WarpEndpointSource endpoint,
    required String cleanIp,
    required int cleanPort,
    // 0: the tunnel's own
    @Default(0) int mtu,
    SingboxWarpScannerOption? scanner,
    SingboxWarpMasqueOption? masque,
    SingboxWarpAwgOption? awg,
    @OptionalRangeJsonConverter() required OptionalRange noise,
    @OptionalRangeJsonConverter() required OptionalRange noiseSize,
    @OptionalRangeJsonConverter() required OptionalRange noiseDelay,
    required String noiseMode,
  }) = _SingboxUnblockerWarpOption;

  factory SingboxUnblockerWarpOption.fromJson(Map<String, dynamic> json) => _$SingboxUnblockerWarpOptionFromJson(json);
}

@freezed
abstract class SingboxExtraSecurityPsiphonOption with _$SingboxExtraSecurityPsiphonOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxExtraSecurityPsiphonOption({
    required PsiphonRegion region,
    required PsiphonProtocolMode protocolMode,
    required String oslRootUrl,
  }) =
      _SingboxExtraSecurityPsiphonOption;

  factory SingboxExtraSecurityPsiphonOption.fromJson(Map<String, dynamic> json) =>
      _$SingboxExtraSecurityPsiphonOptionFromJson(json);
}

@freezed
abstract class SingboxUnblockerPsiphonOption with _$SingboxUnblockerPsiphonOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxUnblockerPsiphonOption({
    required PsiphonRegion region,
    required PsiphonProtocolMode protocolMode,
    required String conduitPairingId,
    required String oslRootUrl,
    required bool beastMode,
  }) =
      _SingboxUnblockerPsiphonOption;

  factory SingboxUnblockerPsiphonOption.fromJson(Map<String, dynamic> json) =>
      _$SingboxUnblockerPsiphonOptionFromJson(json);
}

@freezed
abstract class SingboxExtraSecurityProfileOption with _$SingboxExtraSecurityProfileOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxExtraSecurityProfileOption({
    required String? id,
    // the profile's config, put in only as the options are sent to the core: a privileged engine
    // (desktop service, macOS extension) cannot read the app's configs folder
    @JsonKey(includeIfNull: false) String? content,
    // which of the profile's proxies the hop runs (ProfileEntity.hopFilter), put in with the config
    @JsonKey(includeIfNull: false) Map<String, dynamic>? filter,
  }) = _SingboxExtraSecurityProfileOption;

  factory SingboxExtraSecurityProfileOption.fromJson(Map<String, dynamic> json) =>
      _$SingboxExtraSecurityProfileOptionFromJson(json);
}

@freezed
abstract class SingboxUnblockerProfileOption with _$SingboxUnblockerProfileOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxUnblockerProfileOption({
    required String? id,
    // see [SingboxExtraSecurityProfileOption.content]
    @JsonKey(includeIfNull: false) String? content,
    // see [SingboxExtraSecurityProfileOption.filter]
    @JsonKey(includeIfNull: false) Map<String, dynamic>? filter,
  }) = _SingboxUnblockerProfileOption;

  factory SingboxUnblockerProfileOption.fromJson(Map<String, dynamic> json) =>
      _$SingboxUnblockerProfileOptionFromJson(json);
}

// @freezed
// class SingboxMuxOption with _$SingboxMuxOption {
//   @JsonSerializable(fieldRename: FieldRename.kebab)
//   const factory SingboxMuxOption({
//     required bool enable,
//     required bool padding,
//     required int maxStreams,
//     required MuxProtocol protocol,
//   }) = _SingboxMuxOption;

//   factory SingboxMuxOption.fromJson(Map<String, dynamic> json) => _$SingboxMuxOptionFromJson(json);
// }

/// The core's `transfer-check`: after each test of the servers, the fastest few of each automatic
/// group must carry an upload of [uploadBytes] and a download of [downloadBytes] (0: that direction
/// is not tested); one that fails is picked only when nothing else works.
@freezed
abstract class SingboxTransferCheckOption with _$SingboxTransferCheckOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxTransferCheckOption({
    @Default(false) bool enable,
    @Default(0) int uploadBytes,
    @Default(0) int downloadBytes,
  }) = _SingboxTransferCheckOption;

  factory SingboxTransferCheckOption.fromJson(Map<String, dynamic> json) =>
      _$SingboxTransferCheckOptionFromJson(json);
}

@freezed
abstract class SingboxTlsTricks with _$SingboxTlsTricks {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxTlsTricks({
    required bool enableFragment,
    // "tlshello": only the ClientHello is fragmented; "sni": only up to its server name; "1-3": the first to the third packet
    @Default("tlshello") String fragmentPackets,
    @OptionalRangeJsonConverter() required OptionalRange fragmentSize,
    @OptionalRangeJsonConverter() required OptionalRange fragmentSleep,
    required bool mixedSniCase,
    required bool enablePadding,
    @OptionalRangeJsonConverter() required OptionalRange paddingSize,
    // an allowed SNI sent in a fake ClientHello before the real one (hiddify-core tls-tricks.spoof-sni);
    // the core uses it only where it can send it: raw packets (administrator/root), fake-ttl on Linux
    // and Android, or embed on every system
    @Default("") String spoofSni,
    @Default("wrong-sequence") String spoofMethod,
    // the TTL of the fake with fake-ttl; 0 is the core's default
    @Default(0) int spoofTtl,
  }) = _SingboxTlsTricks;

  factory SingboxTlsTricks.fromJson(Map<String, dynamic> json) => _$SingboxTlsTricksFromJson(json);
}

/// Who the connection is shared with, beside the shared password, and the servers they use (`panel`),
/// while it is shared (`allow-connection-from-lan`). The users are kept by the core and sent with the
/// settings (hiddify-core v2/panel). A port of 0 is a server that is off.
@freezed
abstract class SingboxPanelOption with _$SingboxPanelOption {
  @JsonSerializable(fieldRename: FieldRename.kebab)
  const factory SingboxPanelOption({
    /// Leaves the sharing port (SOCKS and HTTP) closed.
    @Default(false) bool noProxy,
    @JsonKey(name: 'hysteria2-port') @Default(0) int hysteria2Port,
    @Default(0) int vlessPort,
    @Default(0) int shadowsocksPort,
    @Default(false) bool ikev2,

    /// Lets the users come from the internet too, at the address [host].
    @Default(false) bool internet,
    @Default('') String host,

    /// The port of the share pages.
    @Default(0) int pagePort,

    /// What the links are made of, from the app's core: the VPN's may be another one, and has to serve the same.
    @Default('') String keys,
    @Default(<SingboxPanelUser>[]) List<SingboxPanelUser> users,
  }) = _SingboxPanelOption;

  factory SingboxPanelOption.fromJson(Map<String, dynamic> json) => _$SingboxPanelOptionFromJson(json);
}

@freezed
abstract class SingboxPanelUser with _$SingboxPanelUser {
  const factory SingboxPanelUser({required String id, required String name, required String password}) =
      _SingboxPanelUser;

  factory SingboxPanelUser.fromJson(Map<String, dynamic> json) => _$SingboxPanelUserFromJson(json);
}
