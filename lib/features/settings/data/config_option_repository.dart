import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/model/optional_range.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/utils/exception_handler.dart';
import 'package:hiddify/core/utils/json_converters.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/features/crash_report/notifier/trace_session_notifier.dart';
import 'package:hiddify/features/log/model/log_level.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/app_proxy.dart';
import 'package:hiddify/features/settings/model/config_option_failure.dart';
import 'package:hiddify/features/settings/model/tun_excluded_range.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class ConfigOptions {
  static final serviceMode = PreferencesNotifier.create<ServiceMode, String>(
    "service-mode",
    ServiceMode.defaultMode,
    // a mode this build does not offer (system proxy, saved before the Mac App Store build) is
    // the default again
    mapFrom: (value) => ServiceMode.choices.firstWhere((e) => e.key == value, orElse: () => ServiceMode.defaultMode),
    mapTo: (value) => value.key,
  );

  /// The auto mode ([DefaultProxy]); one choice for what used to be the default proxy and the
  /// balancer strategy (#2522). Lowest unless chosen; see [DefaultProxy.fromKey] for the old keys.
  static final defaultProxy = PreferencesNotifier.create<DefaultProxy, String>(
    "default-proxy",
    DefaultProxy.lowest,
    mapFrom: DefaultProxy.fromKey,
    mapTo: (value) => value.key,
  );

  static final region = PreferencesNotifier.create<Region, String>(
    "region",
    Region.other,
    mapFrom: Region.values.byName,
    mapTo: (value) => value.name,
  );
  /// A GitHub proxy for where GitHub is blocked: the core fetches the app's own files on GitHub (free
  /// profiles, app lists, releases) through it when neither GitHub nor jsDelivr answers. Rule sets
  /// download through the selected proxy and never use it. Empty: none.
  static final githubProxy = PreferencesNotifier.create<String, String>(
    "github-proxy",
    "",
    validator: isGithubProxy,
  );
  static final useSystemTlsEngine = PreferencesNotifier.create<bool, bool>("use-system-tls-engine", true);
  static final certificateStore = PreferencesNotifier.create<CertificateStore, String>(
    "certificate-store",
    CertificateStore.chrome,
    mapFrom: CertificateStore.fromKey,
    mapTo: (value) => value.key,
  );
  // static final blockAds = PreferencesNotifier.create<bool, bool>("block-ads", false);
  static final logLevel = PreferencesNotifier.create<LogLevel, String>(
    "log-level",
    LogLevel.warn,
    mapFrom: LogLevel.values.byName,
    mapTo: (value) => value.name,
  );

  static final resolveDestination = PreferencesNotifier.create<bool, bool>("resolve-destination", true);

  /// Whether QUIC bound for the proxy is rejected: on unless the user turns it off; a subscription
  /// can only turn it off for its own servers (#2735). Saved as "on" or "off"; the old "profile"
  /// (left to the subscription) reads as on.
  static final blockQuic = PreferencesNotifier.create<bool, String>(
    "block-quic",
    true,
    mapFrom: (value) => value != "off",
    mapTo: (value) => value ? "on" : "off",
  );


  /// Android: what to do with TUN connections no app owns, e.g. from an app left out of the VPN that
  /// binds its socket to the VPN network (#2927). Off by default.
  static final unownedTun = PreferencesNotifier.create<UnownedTun, String>(
    "unowned-tun",
    UnownedTun.off,
    mapFrom: UnownedTun.fromKey,
    mapTo: (value) => value.key,
  );

  /// Where the traffic no routing rule matches goes (#2979): the proxy (the default), or direct, so
  /// only the rules' traffic uses the proxy, e.g. a few apps by process name.
  static final defaultOutbound = PreferencesNotifier.create<DefaultOutbound, String>(
    "default-outbound",
    DefaultOutbound.proxy,
    mapFrom: DefaultOutbound.fromKey,
    mapTo: (value) => value.key,
  );

  /// Blocks the traffic of a rule whose proxy filter can not be applied (no proxy matches it, or extra security is
  /// on), where it goes through the main proxy otherwise. The user's alone: a subscription can not set it.
  static final strictProxyFilter = PreferencesNotifier.create<bool, bool>("strict-proxy-filter", false);

  /// Uses Wi-Fi, mobile data and Ethernet at once. Off by default: it spends mobile data while Wi-Fi
  /// is on. Android reads the key too (Settings.combineNetworks), to keep mobile data up.
  /// The key keeps its first name: it is in the users' settings, and the core reads it.
  static final combineNetworks = PreferencesNotifier.create<bool, bool>("network-bonding", false);

  static final ipv6Mode = PreferencesNotifier.create<IPv6Mode, String>(
    "ipv6-mode",
    IPv6Mode.ipv4Only,
    mapFrom: IPv6Mode.fromKey,
    mapTo: (value) => value.key,
  );

  static final remoteDnsAddress = PreferencesNotifier.create<String, String>(
    "remote-dns-address",
    "tcp://8.8.8.8",
    possibleValues: List.of([
      "local",
      // "udp://223.5.5.5",
      // "udp://1.1.1.1",
      // "udp://1.1.1.2",
      "tcp://8.8.8.8",
      "tcp://1.1.1.1",
      "https://1.1.1.1/dns-query",
      "https://dns.cloudflare.com/dns-query",
      "tcp://4.4.2.2",
    ]),
    validator: (value) => value.isNotBlank,
  );

  /// Only [remoteDnsAddress] answers the names of what goes through the proxy: the core adds no
  /// fallback server, and a profile's own remote DNS is not applied (#3058). Off by default, as names
  /// do not resolve while that server does not answer. On the DNS page and the kill switch page.
  static final remoteDnsOnly = PreferencesNotifier.create<bool, bool>("remote-dns-only", false);

  static final remoteDnsDomainStrategy = PreferencesNotifier.create<DomainStrategy, String>(
    "remote-dns-domain-strategy",
    DomainStrategy.auto,
    mapFrom: (value) => DomainStrategy.values.firstWhere((e) => e.key == value),
    mapTo: (value) => value.key,
  );

  static final directDnsAddress = PreferencesNotifier.create<String, String>(
    "direct-dns-address",
    "udp://1.1.1.1",
    possibleValues: List.of([
      "local",
      "https://223.5.5.5/dns-query",
      "udp://223.5.5.5",
      "udp://1.1.1.1",
      "udp://1.1.1.2",
      "tcp://1.1.1.1",
      "https://1.1.1.1/dns-query",
      "https://dns.cloudflare.com/dns-query",
      "4.4.2.2",
      "8.8.8.8",
    ]),
    // China: AliDNS over HTTPS, which the ISPs there cannot rewrite as they do plain DNS (#2791).
    // Watched: a region chosen in the routing settings changes the default at once, not at the
    // next start of the app.
    defaultValueFunction: (ref) => ref.watch(region) == Region.cn ? "https://223.5.5.5/dns-query" : "1.1.1.1",
    validator: (value) => value.isNotBlank,
  );

  static final directDnsDomainStrategy = PreferencesNotifier.create<DomainStrategy, String>(
    "direct-dns-domain-strategy",
    DomainStrategy.auto,
    mapFrom: (value) => DomainStrategy.values.firstWhere((e) => e.key == value),
    mapTo: (value) => value.key,
  );

  static final mixedPort = PreferencesNotifier.create<int, int>(
    "mixed-port",
    12334,
    validator: (value) => isPort(value.toString()),
  );
  static final tproxyPort = PreferencesNotifier.create<int, int>(
    "tproxy-port",
    12335,
    validator: (value) => isPort(value.toString()),
  );
  static final redirectPort = PreferencesNotifier.create<int, int>(
    "redirect-port",
    12336,
    validator: (value) => isPort(value.toString()),
  );
  static final directPort = PreferencesNotifier.create<int, int>(
    "direct-port",
    12337,
    validator: (value) => isPort(value.toString()),
  );

  static final enableMixedPort = PreferencesNotifier.create<bool, bool>("enable-mixed-port", true);
  // the transparent ports serve setups made by hand (a Linux gateway, pf rules): off until asked for
  static final enableTproxyPort = PreferencesNotifier.create<bool, bool>("enable-tproxy-port", false);
  static final enableRedirectPort = PreferencesNotifier.create<bool, bool>("enable-redirect-port", false);
  static final enableDirectPort = PreferencesNotifier.create<bool, bool>("enable-direct-port", false);

  static final tunImplementation = PreferencesNotifier.create<TunImplementation, String>(
    "tun-implementation",
    TunImplementation.sing15,
    mapFrom: TunImplementation.values.byName,
    mapTo: (value) => value.name,
  );

  static final mtu = PreferencesNotifier.create<int, int>("mtu", 9000);

  static final strictRoute = PreferencesNotifier.create<bool, bool>("strict-route", true);

  /// Linux: the TUN may use nftables routing (auto_redirect). Off for the plain ip-rule TUN, for a
  /// machine where another VPN's routes have to win (hiddify-app #2489).
  static final autoRedirect = PreferencesNotifier.create<bool, bool>("auto-redirect", true);

  /// The ranges the TUN leaves out of its routes, so the system sends them as if the VPN were off:
  /// another VPN's server, a mesh VPN beside this one (Tailscale's ranges are offered, off,
  /// hiddify-app #2791), a network of the user's. Each is an IP or a CIDR range, stored with
  /// [TunExcludedRange.offMark] before it while turned off; the turned on ones are the core's
  /// `route-exclude-address`, which it ignores behind the kill switch. Off by default: a proxy,
  /// site or DNS server in such a range (an ISP's resolver in 100.64.0.0/10, say) leaves the tunnel.
  static final tunExcludeRanges = PreferencesNotifier.create<List<String>, String>(
    "tun-exclude-ranges",
    [for (final range in TunExcludedRange.tailscale) TunExcludedRange(range, enabled: false).stored],
    mapFrom: decodeStringList,
    mapTo: jsonEncode,
    validator: (value) => value.every((stored) => TunExcludedRange.parse(stored) != null),
  );

  /// Kill switch and no leak: VPN mode with strict routes and no region bypass (unless the user
  /// turns on [killSwitchCustomRouting]), whatever the other settings and the profile say, and the
  /// home button stops the connection only when held (see [ConfigOptionRepository.withKillSwitch]).
  /// Not in [preferences]: an imported settings file never turns it on or off.
  static final killSwitch = PreferencesNotifier.create<bool, bool>("kill-switch", false);

  /// While the kill switch blocks the traffic (the core starting, or down without the user
  /// stopping it), the local network still gets through: printers, a NAS, the router.
  static final killSwitchAllowLan = PreferencesNotifier.create<bool, bool>("kill-switch-allow-lan", true);

  /// iOS: Apple's push notifications (APNs) go through the VPN too (hiddify-app #3011). iOS keeps
  /// them out of the tunnel unless its profile has both includeAllNetworks, the kill switch, and
  /// excludeAPNs off (VPNManager.swift), so this works only while the kill switch is on. Not in
  /// [preferences], like the kill switch.
  static final killSwitchApplePush = PreferencesNotifier.create<bool, bool>("kill-switch-apple-push", false);

  /// Desktop: the privileged core keeps a system firewall rule (WFP, pf, nftables) that blocks
  /// everything outside the tunnel while the kill switch is on, so a core that crashes or is still
  /// starting lets nothing out either.
  static final killSwitchFirewall = PreferencesNotifier.create<bool, bool>("kill-switch-firewall", true);

  /// Only holding the home button stops the VPN; a tap there, the tray, the notification, the tile
  /// and the widget do not.
  static final killSwitchHold = PreferencesNotifier.create<bool, bool>("kill-switch-hold", true);

  /// The user's routing applies under the kill switch as without it: the region and its bypass
  /// rule stay, so the sites they send direct see the user's own IP. Off by default, and turned on
  /// only after the user agrees to that (see [ConfigOptionRepository.withKillSwitch]). Not in
  /// [preferences], like the kill switch: an imported settings file never turns it on.
  static final killSwitchCustomRouting = PreferencesNotifier.create<bool, bool>("kill-switch-custom-routing", false);

  /// The kill switch has a row in the quick settings also while off; while on it always has one.
  static final killSwitchInQuickSettings = PreferencesNotifier.create<bool, bool>("kill-switch-quick", false);

  /// The leak test suggests the time zone of the exit, and runs again as the exit changes (hiddify-core
  /// #294). On the kill switch page, and it works with the kill switch off too. Off by default, and
  /// not in [preferences]: only the user turns it on, never an imported settings file.
  static final suggestExitTimeZone = PreferencesNotifier.create<bool, bool>("suggest-exit-time-zone", false);

  /// The kill switch is on and only a hold stops the VPN.
  static final killSwitchHoldToStop = Provider<bool>((ref) => ref.watch(killSwitch) && ref.watch(killSwitchHold));

  static final connectionTestUrl = PreferencesNotifier.create<String, String>(
    "connection-test-url",
    "http://captive.apple.com/hotspot-detect.html",
    possibleValues: List.of([
      "http://connectivitycheck.gstatic.com/generate_204",
      "http://www.gstatic.com/generate_204",
      "https://www.gstatic.com/generate_204",
      "https://redirector.googlevideo.com/generate_204",
      "http://cp.cloudflare.com",
      "http://kernel.org",
      "http://detectportal.firefox.com",
      "http://captive.apple.com/hotspot-detect.html",
      "https://1.1.1.1",
      "http://1.1.1.1",
    ]),
    validator: (value) => value.isNotBlank && isUrl(value),
  );

  /// How often the servers are tested when the user chose it, null when not; see [checkInterval].
  /// Null rather than a default value: choosing a value equal to that default must still change the
  /// state, or [checkInterval] would not see the choice (and a reset would not be seen either).
  static final urlTestInterval = PreferencesNotifier.create<Duration?, int?>(
    "url-test-interval",
    null,
    mapFrom: (seconds) => seconds == null ? null : const IntervalInSecondsConverter().fromJson(seconds),
    mapTo: (interval) => interval == null ? null : const IntervalInSecondsConverter().toJson(interval),
    validator: (interval) => interval == null || interval > Duration.zero,
  );

  /// How often the servers are tested: the user's choice, else the auto mode's default (a minute
  /// for gaming, see [DefaultProxy.defaultCheckInterval]).
  static final checkInterval = Provider<Duration>(
    (ref) => ref.watch(urlTestInterval) ?? ref.watch(defaultProxy).defaultCheckInterval,
  );

  /// Auto select by real speed test: after each test of the servers, the fastest few of each
  /// automatic group must carry an upload and a download of the sizes below through Cloudflare's
  /// speed test, and one that fails is picked only when nothing else works (hiddify-core
  /// `transfer-check`). Off by default: it uses a lot of internet bandwidth.
  static final realSpeedTest = PreferencesNotifier.create<bool, bool>("real-speed-test", false);

  /// The sizes the real speed test moves through each server checked, in bytes; 0 for no upload, or
  /// no download. Both 0 by default, which tests nothing until the user picks a size. Only one of
  /// [realSpeedTestSizes]: an imported options file cannot set a size the page does not offer.
  static final realSpeedTestUploadBytes = PreferencesNotifier.create<int, int>(
    "real-speed-test-upload-bytes",
    0,
    validator: (value) => realSpeedTestSizes.contains(value),
  );
  static final realSpeedTestDownloadBytes = PreferencesNotifier.create<int, int>(
    "real-speed-test-download-bytes",
    0,
    validator: (value) => realSpeedTestSizes.contains(value),
  );

  /// The sizes the user can pick for the real speed test: none, then 1 KiB to 128 KiB, doubling.
  static const realSpeedTestSizes = [0, 1 << 10, 2 << 10, 4 << 10, 8 << 10, 16 << 10, 32 << 10, 64 << 10, 128 << 10];

  /// How many megabytes an upload test sends through each proxy.
  static final uploadTestSize = PreferencesNotifier.create<int, int>("upload-test-size", 1);

  /// How many proxies a speed test of the list tests, the fastest by their ping; 0 for all of them.
  static final uploadTestLimit = PreferencesNotifier.create<int, int>("upload-test-limit", 20);

  /// How many proxies a speed test of the list measures at once. More end sooner, but share the
  /// device's link, so each shows a lower speed than it has.
  static final speedTestParallel = PreferencesNotifier.create<int, int>("speed-test-parallel", 1);

  /// Whether a speed test measures download or upload.
  static final speedTestDirection = PreferencesNotifier.create<SpeedTestDirection, String>(
    "speed-test-direction",
    SpeedTestDirection.upload,
    mapFrom: (value) =>
        SpeedTestDirection.values.firstWhere((e) => e.name == value, orElse: () => SpeedTestDirection.upload),
    mapTo: (value) => value.name,
  );

  static final enableClashApi = PreferencesNotifier.create<bool, bool>("enable-clash-api", true);

  /// Whether the core looks for the program of each connection (`find-process`), for the
  /// connections page. Off by default: it costs a lookup per connection. iOS cannot tell.
  static final findProcess = PreferencesNotifier.create<bool, bool>("find-process", false);

  static final clashApiPort = PreferencesNotifier.create<int, int>(
    "clash-api-port",
    16756,
    validator: (value) => isPort(value.toString()),
  );

  // static final bypassLan = PreferencesNotifier.create<bool, bool>("bypass-lan", false);

  static final allowConnectionFromLan = PreferencesNotifier.create<bool, bool>("allow-connection-from-lan", false);

  static final lanSharingPassword = PreferencesNotifier.create<String, String>("lan_sharing_password", "");

  /// Only these addresses (an IP or a CIDR range) of the local network may use the shared ports;
  /// every one when empty. Kept as JSON: an entry never holds the separator of a plain list.
  static final lanSharingAllowedIps = PreferencesNotifier.create<List<String>, String>(
    "lan-sharing-allowed-ips",
    const <String>[],
    mapFrom: decodeStringList,
    mapTo: jsonEncode,
    validator: (value) => value.every(isIpOrCidr),
  );

  /// The Wi-Fi networks (SSIDs) the VPN is shared on; on another network the shared ports refuse
  /// every connection, so sharing left on at home does not stay open on a public network.
  static final lanSharingTrustedWifi = PreferencesNotifier.create<List<String>, String>(
    "lan-sharing-trusted-wifi",
    const <String>[],
    mapFrom: decodeStringList,
    mapTo: jsonEncode,
  );

  /// With trusted Wi-Fi networks set, whether a wired network is trusted too.
  static final lanSharingTrustWired = PreferencesNotifier.create<bool, bool>("lan-sharing-trust-wired", true);

  /// The port the local network uses while the VPN is shared, apart from this device's own (the
  /// mixed port), always asking for the secret.
  static final lanSharingPort = PreferencesNotifier.create<int, int>(
    "lan-sharing-port",
    12338,
    validator: (value) => isPort(value.toString()),
  );

  /// The servers of the people the connection is shared with (features/panel), while it is shared. The
  /// plain one, SOCKS and HTTP, has the sharing port. Anyone on the network can read along, so it is off until the user
  /// turns it on, knowing that.
  static final panelSocks = PreferencesNotifier.create<bool, bool>("panel-socks", false);

  static final panelHysteria2 = PreferencesNotifier.create<bool, bool>("panel-hysteria2", true);
  static final panelHysteria2Port = _panelPort("panel-hysteria2-port", 12341);

  static final panelVless = PreferencesNotifier.create<bool, bool>("panel-vless", true);
  static final panelVlessPort = _panelPort("panel-vless-port", 12343);

  static final panelShadowsocks = PreferencesNotifier.create<bool, bool>("panel-shadowsocks", true);
  static final panelShadowsocksPort = _panelPort("panel-shadowsocks-port", 12344);

  /// The port of the share pages, which every link has in it.
  static final panelPagePort = _panelPort("panel-page-port", 12342);

  static final panelIkev2 = PreferencesNotifier.create<bool, bool>("panel-ikev2", false);

  /// Whether they may come from the internet too, at [panelHost].
  static final panelInternet = PreferencesNotifier.create<bool, bool>("panel-internet", false);
  static final panelHost = PreferencesNotifier.create<String, String>("panel-host", "");

  static StateNotifierProvider<PreferencesNotifier<int, int>, int> _panelPort(String key, int port) =>
      PreferencesNotifier.create<int, int>(key, port, validator: (value) => isPort(value.toString()));

  /// Whether the local port asks for the secret too; off by default, as browsers can not send a
  /// SOCKS5 password. Never as the system proxy, which can not pass one.
  static final localProxyAuth = PreferencesNotifier.create<bool, bool>("local-proxy-auth", false);

  /// Whether the local port stays open in VPN mode, where every app already goes through the VPN.
  static final localProxyInVpn = PreferencesNotifier.create<bool, bool>("local-proxy-in-vpn", false);

  /// Whether picking proxy mode no longer shows how apps are pointed at it; the home page's Manual
  /// tab still does.
  static final hideLocalProxyOnPick = PreferencesNotifier.create<bool, bool>("hide-local-proxy-on-pick", false);

  static final enableFakeDns = PreferencesNotifier.create<bool, bool>("enable-fake-dns", false);

  // static final enableDnsRouting = PreferencesNotifier.create<bool, bool>("enable-dns-routing", true);

  static final independentDnsCache = PreferencesNotifier.create<bool, bool>("independent-dns-cache", true);

  static final enableTlsFragment = PreferencesNotifier.create<bool, bool>("enable-tls-fragment", false);

  /// What the fragment cuts: the whole ClientHello, only its part up to the end of the server name (the rest goes in
  /// one write, and the pauses together are short: hiddify-core `fragment-max-delay`), or the first packets.
  static const fragmentPacketChoices = ["tlshello", "sni", "1-1", "1-2", "1-3", "1-4", "1-5"];

  static final fragmentPackets = PreferencesNotifier.create<String, String>(
    "fragment-packets",
    "tlshello",
    possibleValues: fragmentPacketChoices,
  );

  static final tlsFragmentSize = PreferencesNotifier.create<OptionalRange, String>(
    "tls-fragment-size",
    const OptionalRange(min: 10, max: 30),
    mapFrom: OptionalRange.parse,
    mapTo: const OptionalRangeJsonConverter().toJson,
  );

  static final tlsFragmentSleep = PreferencesNotifier.create<OptionalRange, String>(
    "tls-fragment-sleep",
    const OptionalRange(min: 2, max: 8),
    mapFrom: OptionalRange.parse,
    mapTo: const OptionalRangeJsonConverter().toJson,
  );

  static final enableTlsMixedSniCase = PreferencesNotifier.create<bool, bool>("enable-tls-mixed-sni-case", false);

  static final enableTlsPadding = PreferencesNotifier.create<bool, bool>("enable-tls-padding", false);

  static final tlsPaddingSize = PreferencesNotifier.create<OptionalRange, String>(
    "tls-padding-size",
    const OptionalRange(min: 1, max: 1500),
    mapFrom: OptionalRange.parse,
    mapTo: const OptionalRangeJsonConverter().toJson,
  );

  /// An allowed SNI the core sends in a fake ClientHello before the real one; empty is off. With
  /// the raw-packet methods the core sends it only with administrator/root rights; with fake-ttl it
  /// needs none, but only on Linux and Android; with embed it needs none on any system, iOS too.
  static final tlsSpoofSni = PreferencesNotifier.create<String, String>(
    "tls-spoof-sni",
    "",
    // typed or imported: the core puts the text in the fake ClientHello as it is
    validator: isSpoofSni,
    // offered in the input's list, as the DNS servers are; any other allowed domain can be typed
    possibleValues: const [
      "www.google.com",
      "www.microsoft.com",
      "www.apple.com",
      "www.speedtest.net",
      "www.cloudflare.com",
    ],
  );

  /// Whether [value] can be the SNI spoof: empty (off) or a domain name, not a URL, a host with a
  /// port or an IP address, which would make a fake ClientHello with a useless name or none.
  static bool isSpoofSni(String value) {
    final name = value.trim();
    return name.isEmpty || (isDomain(name) && !RegExp(r'\.\d+$').hasMatch(name));
  }

  /// The methods that send the fake with raw packets: they need administrator/root rights.
  static const tlsSpoofRawMethods = ["wrong-sequence", "wrong-checksum", "wrong-ack", "wrong-md5", "wrong-timestamp"];

  /// Sends the fake with a TTL too small to reach the server: no rights needed, Linux and Android only
  /// (hiddify-core#257).
  static const tlsSpoofFakeTtl = "fake-ttl";

  /// Puts the fake inside the real ClientHello: no rights needed on any system, and the only method iOS
  /// can send (#3212).
  static const tlsSpoofEmbed = "embed";

  static const tlsSpoofMethods = [...tlsSpoofRawMethods, tlsSpoofFakeTtl, tlsSpoofEmbed];

  /// The method a system can only use, whatever is stored (an older default, an imported settings file):
  /// null where there is a choice.
  static String? tlsSpoofOnlyMethod({required bool isAndroid, required bool isIOS}) => isAndroid
      ? tlsSpoofFakeTtl
      : isIOS
      ? tlsSpoofEmbed
      : null;

  static String? get _tlsSpoofOnlyMethodHere =>
      tlsSpoofOnlyMethod(isAndroid: PlatformUtils.isAndroid, isIOS: PlatformUtils.isIOS);

  /// Whether the core needs administrator/root rights to send the SNI spoof with [method].
  static bool tlsSpoofNeedsAdmin(String method) => tlsSpoofRawMethods.contains(method);

  static final tlsSpoofMethod = PreferencesNotifier.create<String, String>(
    "tls-spoof-method",
    // a phone cannot send raw packets
    _tlsSpoofOnlyMethodHere ?? "wrong-sequence",
    // an imported settings file may hold any text: the core's TLS client refuses an unknown method
    validator: (value) => tlsSpoofMethods.contains(value),
    possibleValues: tlsSpoofMethods,
  );

  /// The TTL of the fake with fake-ttl: it must not reach the server, so it is smaller than the hops to
  /// it. 0 is the core's default (8).
  static final tlsSpoofTtl = PreferencesNotifier.create<int, int>(
    "tls-spoof-ttl",
    0,
    validator: (value) => value >= 0 && value <= 255,
  );

  static final enableMux = PreferencesNotifier.create<bool, bool>("enable-mux", false);

  static final muxPadding = PreferencesNotifier.create<bool, bool>("mux-padding", false);

  static final muxMaxStreams = PreferencesNotifier.create<int, int>(
    "mux-max-streams",
    8,
    validator: (value) => value > 0,
  );

  static final muxProtocol = PreferencesNotifier.create<MuxProtocol, String>(
    "mux-protocol",
    MuxProtocol.h2mux,
    mapFrom: MuxProtocol.values.byName,
    mapTo: (value) => value.name,
  );

  static final chainStatus = PreferencesNotifier.create<ChainStatus, String>(
    "chain-status",
    ChainStatus.off,
    mapFrom: ChainStatus.fromStored,
    mapTo: (value) => value.name,
  );

  static final extraSecurityPsiphonRegion = PreferencesNotifier.create<PsiphonRegion, String>(
    "extra-security-psiphon-region",
    PsiphonRegion.auto,
    mapFrom: PsiphonRegion.parse,
    mapTo: (value) => value.name,
  );

  static final extraSecurityPsiphonProtocolMode = PreferencesNotifier.create<PsiphonProtocolMode, String>(
    "extra-security-psiphon-protocol-mode",
    PsiphonProtocolMode.auto,
    // in-proxy cannot run behind the user's proxy: the hop keeps every protocol then
    mapFrom: (value) => PsiphonProtocolMode.behindDetour.firstWhere((e) => e.name == value, orElse: () => PsiphonProtocolMode.auto),
    mapTo: (value) => value.name,
  );

  static final extraSecurityPsiphonOslRootUrl = PreferencesNotifier.create<String, String>(
    "extra-security-psiphon-osl-root-url",
    "",
  );

  static final unblockerPsiphonRegion = PreferencesNotifier.create<PsiphonRegion, String>(
    "unblocker-psiphon-region",
    PsiphonRegion.auto,
    mapFrom: PsiphonRegion.parse,
    mapTo: (value) => value.name,
  );

  static final unblockerPsiphonConduitPairingId = PreferencesNotifier.create<String, String>(
    "unblocker-psiphon-conduit-pairing-id",
    "",
  );

  static final unblockerPsiphonProtocolMode = PreferencesNotifier.create<PsiphonProtocolMode, String>(
    "unblocker-psiphon-protocol-mode",
    PsiphonProtocolMode.auto,
    mapFrom: (value) => PsiphonProtocolMode.values.firstWhere((e) => e.name == value, orElse: () => PsiphonProtocolMode.auto),
    mapTo: (value) => value.name,
  );

  static final unblockerPsiphonOslRootUrl = PreferencesNotifier.create<String, String>(
    "unblocker-psiphon-osl-root-url",
    "",
  );

  // every Psiphon (the chain hop or the profile's own) waits longer for the server of its last
  // tunnel, so the exit IP stays the same after a reconnect (core `psiphon-keep-server`)
  static final psiphonKeepServer = PreferencesNotifier.create<bool, bool>("psiphon-keep-server", false);

  // beast mode: the unblocker's Psiphon searches deeply from the start (aggressive, more workers)
  static final unblockerPsiphonBeastMode = PreferencesNotifier.create<bool, bool>(
    "unblocker-psiphon-beast-mode",
    false,
  );

  static final extraSecurityMode = PreferencesNotifier.create<ChainMode, String>(
    "extra-security-mode",
    ChainMode.warp,
    mapFrom: (value) => ChainMode.fromStored(value, ChainMode.warp),
    mapTo: (value) => value.name,
  );

  static final unblockerMode = PreferencesNotifier.create<ChainMode, String>(
    "unblocker-mode",
    ChainMode.psiphon,
    mapFrom: (value) => ChainMode.fromStored(value, ChainMode.psiphon),
    mapTo: (value) => value.name,
  );

  static final extraSecurityProfileId = PreferencesNotifier.create<String?, String?>(
    "extra-security-profile-id",
    null,
    mapFrom: (value) => value,
    mapTo: (value) => value,
  );
  static final unblockerProfileId = PreferencesNotifier.create<String?, String?>(
    "unblocker-profile-id",
    null,
    mapFrom: (value) => value,
    mapTo: (value) => value,
  );

  static final extraSecurityWarpLicenseKey = PreferencesNotifier.create<String, String>(
    "extra-security-warp-license-key",
    "",
  );

  static final extraSecurityWarpTunnel = PreferencesNotifier.create<WarpTunnel, String>(
    "extra-security-warp-tunnel",
    WarpTunnel.auto,
    mapFrom: (value) => WarpTunnel.values.asNameMap()[value] ?? WarpTunnel.auto,
    mapTo: (value) => value.name,
  );

  static final extraSecurityWarpMtu = PreferencesNotifier.create<int, int>("extra-security-warp-mtu", 0);

  static final unblockerWarpLicenseKey = PreferencesNotifier.create<String, String>("unblocker-warp-license-key", "");

  static final unblockerWarpTunnel = PreferencesNotifier.create<WarpTunnel, String>(
    "unblocker-warp-tunnel",
    WarpTunnel.auto,
    mapFrom: (value) => WarpTunnel.values.asNameMap()[value] ?? WarpTunnel.auto,
    mapTo: (value) => value.name,
  );

  // The unblocker's WARP is all auto by default: the scanner finds an endpoint that answers, and
  // with no noise set it also finds the noise that gets through, remembered per network. A value
  // set here is used as given. The clean IP and port are the custom endpoint's; an older clean IP
  // that also chose the source is moved to the source (PreferencesVersion3Migration).
  static final unblockerWarpEndpoint = _warpEndpoint("unblocker-warp-endpoint", WarpEndpointSource.scan);

  static final unblockerWarpCleanIp = PreferencesNotifier.create<String, String>("unblocker-warp-clean-ip", "");

  static final unblockerWarpMtu = PreferencesNotifier.create<int, int>("unblocker-warp-mtu", 0);

  static final unblockerWarpScanner = _warpBlock(
    "unblocker-warp-scanner",
    const SingboxWarpScannerOption(),
    SingboxWarpScannerOption.fromJson,
    (value) => value.toJson(),
  );

  static final unblockerWarpMasque = _warpBlock(
    "unblocker-warp-masque",
    const SingboxWarpMasqueOption(),
    SingboxWarpMasqueOption.fromJson,
    (value) => value.toJson(),
  );

  static final unblockerWarpAwg = _warpBlock(
    "unblocker-warp-awg",
    const SingboxWarpAwgOption(),
    SingboxWarpAwgOption.fromJson,
    (value) => value.toJson(),
  );

  static final unblockerWarpPort = PreferencesNotifier.create<int, int>(
    "unblocker-warp-port",
    0,
    validator: (value) => isPort(value.toString()),
  );

  static final unblockerWarpNoise = PreferencesNotifier.create<OptionalRange, String>(
    "unblocker-warp-noise",
    const OptionalRange(),
    mapFrom: (value) => OptionalRange.parse(value, allowEmpty: true),
    mapTo: const OptionalRangeJsonConverter().toJson,
  );

  static final unblockerWarpNoiseMode = PreferencesNotifier.create<String, String>("unblocker-warp-noise-mode", "");

  static final unblockerWarpNoiseDelay = PreferencesNotifier.create<OptionalRange, String>(
    "unblocker-warp-noise-delay",
    const OptionalRange(),
    mapFrom: (value) => OptionalRange.parse(value, allowEmpty: true),
    mapTo: const OptionalRangeJsonConverter().toJson,
  );
  static final unblockerWarpNoiseSize = PreferencesNotifier.create<OptionalRange, String>(
    "unblocker-warp-noise-size",
    const OptionalRange(),
    mapFrom: (value) => OptionalRange.parse(value, allowEmpty: true),
    mapTo: const OptionalRangeJsonConverter().toJson,
  );

  /// The WARP settings of each hop, so one panel edits either.
  // Extra security is a privacy layer behind the user's pick, not a way past filtering: the tunnel,
  // the licence and the MTU are all it offers. It takes the endpoint Cloudflare assigned (scanning
  // through a proxy only measures the proxy) and the core's MASQUE and AmneziaWG defaults.
  static final extraSecurityWarp = WarpHopPreferences(
    detour: true,
    tunnel: extraSecurityWarpTunnel,
    licenseKey: extraSecurityWarpLicenseKey,
    mtu: extraSecurityWarpMtu,
  );

  static final unblockerWarp = WarpHopPreferences(
    detour: false,
    tunnel: unblockerWarpTunnel,
    licenseKey: unblockerWarpLicenseKey,
    endpoint: unblockerWarpEndpoint,
    cleanIp: unblockerWarpCleanIp,
    cleanPort: unblockerWarpPort,
    mtu: unblockerWarpMtu,
    scanner: unblockerWarpScanner,
    masque: unblockerWarpMasque,
    awg: unblockerWarpAwg,
    noise: unblockerWarpNoise,
    noiseMode: unblockerWarpNoiseMode,
    noiseSize: unblockerWarpNoiseSize,
    noiseDelay: unblockerWarpNoiseDelay,
  );

  static final hasExperimentalFeatures = Provider.autoDispose<bool>((ref) {
    // final mode = ref.watch(serviceMode);
    // if (PlatformUtils.isDesktop && mode == ServiceMode.tun) {
    //   return true;
    // }
    // if (ref.watch(enableTlsFragment) || ref.watch(enableTlsMixedSniCase) || ref.watch(enableTlsPadding) || ref.watch(enableMux) || ref.watch(enableWarp) || ref.watch(bypassLan) || ref.watch(allowConnectionFromLan)) {
    //   return true;
    // }

    return false;
  });

  /// preferences to exclude from share and export
  static final privatePreferencesKeys = {
    "extra-security.warp.license-key",
    "unblocker.warp.license-key",
    "lan-sharing-password",
    "app-proxy-secret",
    "github-proxy",
    "lan-sharing-trusted-wifi",
    "lan-sharing-allowed-ips",
    "unblocker.psiphon.conduit-pairing-id",
    "panel.users",
    "panel.host",
    "panel.keys",
    "panel-host",
  };

  static final Map<String, StateNotifierProvider<PreferencesNotifier, dynamic>> preferences = {
    "region": region,
    "github-proxy": githubProxy,
    "default-proxy": defaultProxy,
    // "block-ads": blockAds,
    "use-system-tls-engine": useSystemTlsEngine,
    "certificate-store": certificateStore,
    "service-mode": serviceMode,
    "log-level": logLevel,
    "resolve-destination": resolveDestination,
    "block-quic": blockQuic,
    "unowned-tun": unownedTun,
    "default-outbound": defaultOutbound,
    "strict-proxy-filter": strictProxyFilter,
    "network-bonding": combineNetworks,
    "ipv6-mode": ipv6Mode,
    "remote-dns-address": remoteDnsAddress,
    "remote-dns-only": remoteDnsOnly,
    "remote-dns-domain-strategy": remoteDnsDomainStrategy,
    "direct-dns-address": directDnsAddress,
    "direct-dns-domain-strategy": directDnsDomainStrategy,
    "mixed-port": mixedPort,
    "tproxy-port": tproxyPort,
    "direct-port": directPort,
    "redirect-port": redirectPort,
    "enable-mixed-port": enableMixedPort,
    "enable-tproxy-port": enableTproxyPort,
    "enable-direct-port": enableDirectPort,
    "enable-redirect-port": enableRedirectPort,
    "tun-implementation": tunImplementation,
    "mtu": mtu,
    "strict-route": strictRoute,
    "auto-redirect": autoRedirect,
    "route-exclude-address": tunExcludeRanges,
    "connection-test-url": connectionTestUrl,
    "url-test-interval": urlTestInterval,
    "transfer-check.enable": realSpeedTest,
    "transfer-check.upload-bytes": realSpeedTestUploadBytes,
    "transfer-check.download-bytes": realSpeedTestDownloadBytes,
    "upload-test-size": uploadTestSize,
    "upload-test-limit": uploadTestLimit,
    "speed-test-parallel": speedTestParallel,
    "speed-test-direction": speedTestDirection,
    "clash-api-port": clashApiPort,
    "find-process": findProcess,
    "psiphon-keep-server": psiphonKeepServer,
    // "bypass-lan": bypassLan,
    "allow-connection-from-lan": allowConnectionFromLan,
    "lan-sharing-password": lanSharingPassword,
    "lan-sharing-port": lanSharingPort,
    "lan-sharing-allowed-ips": lanSharingAllowedIps,
    "lan-sharing-trusted-wifi": lanSharingTrustedWifi,
    "lan-sharing-trust-wired": lanSharingTrustWired,
    "panel-socks": panelSocks,
    "panel-hysteria2": panelHysteria2,
    "panel-hysteria2-port": panelHysteria2Port,
    "panel-vless": panelVless,
    "panel-vless-port": panelVlessPort,
    "panel-shadowsocks": panelShadowsocks,
    "panel-shadowsocks-port": panelShadowsocksPort,
    "panel-page-port": panelPagePort,
    "panel-ikev2": panelIkev2,
    "panel-internet": panelInternet,
    "panel-host": panelHost,
    "local-proxy-auth": localProxyAuth,
    "local-proxy-in-vpn": localProxyInVpn,
    "enable-fake-dns": enableFakeDns,
    // "enable-dns-routing": enableDnsRouting,

    // mux
    // "mux.enable": enableMux,
    // "mux.padding": muxPadding,
    // "mux.max-streams": muxMaxStreams,
    // "mux.protocol": muxProtocol,

    // tls-tricks
    "tls-tricks.enable-fragment": enableTlsFragment,
    "tls-tricks.fragment-packets": fragmentPackets,
    "tls-tricks.fragment-size": tlsFragmentSize,
    "tls-tricks.fragment-sleep": tlsFragmentSleep,
    "tls-tricks.mixed-sni-case": enableTlsMixedSniCase,
    "tls-tricks.enable-padding": enableTlsPadding,
    "tls-tricks.padding-size": tlsPaddingSize,
    "tls-tricks.spoof-sni": tlsSpoofSni,
    "tls-tricks.spoof-method": tlsSpoofMethod,
    "tls-tricks.spoof-ttl": tlsSpoofTtl,

    "chain-status": chainStatus,

    // EXTRA-SECURITY
    "extra-security.mode": extraSecurityMode,
    // warp
    "extra-security.warp.license-key": extraSecurityWarpLicenseKey,
    "extra-security.warp.tunnel": extraSecurityWarpTunnel,
    "extra-security.warp.mtu": extraSecurityWarpMtu,
    // psiphon
    "extra-security.psiphon.region": extraSecurityPsiphonRegion,
    "extra-security.psiphon.protocol-mode": extraSecurityPsiphonProtocolMode,
    "extra-security.psiphon.osl-root-url": extraSecurityPsiphonOslRootUrl,
    // profile
    "extra-security.profile.id": extraSecurityProfileId,

    // UNBLOCKER
    "unblocker.mode": unblockerMode,
    // warp
    "unblocker.warp.license-key": unblockerWarpLicenseKey,
    "unblocker.warp.tunnel": unblockerWarpTunnel,
    "unblocker.warp.endpoint": unblockerWarpEndpoint,
    "unblocker.warp.clean-ip": unblockerWarpCleanIp,
    "unblocker.warp.clean-port": unblockerWarpPort,
    "unblocker.warp.noise": unblockerWarpNoise,
    "unblocker.warp.noise-size": unblockerWarpNoiseSize,
    "unblocker.warp.noise-mode": unblockerWarpNoiseMode,
    "unblocker.warp.noise-delay": unblockerWarpNoiseDelay,
    "unblocker.warp.mtu": unblockerWarpMtu,
    "unblocker.warp.scanner": unblockerWarpScanner,
    "unblocker.warp.masque": unblockerWarpMasque,
    "unblocker.warp.awg": unblockerWarpAwg,
    // psiphon
    "unblocker.psiphon.region": unblockerPsiphonRegion,
    "unblocker.psiphon.conduit-pairing-id": unblockerPsiphonConduitPairingId,
    "unblocker.psiphon.protocol-mode": unblockerPsiphonProtocolMode,
    "unblocker.psiphon.osl-root-url": unblockerPsiphonOslRootUrl,
    "unblocker.psiphon.beast-mode": unblockerPsiphonBeastMode,
    // profile
    "unblocker.profile.id": unblockerProfileId,
  };

  /// The options as the user set them, before the kill switch changes any ([singboxConfigOptions]):
  /// what an options file is made from, or an import would make the kill switch's values the user's own.
  static final ownSingboxConfigOptions = Provider<SingboxConfigOption>(_singboxConfigOptions);

  static final singboxConfigOptions = Provider<SingboxConfigOption>((ref) {
    // final region = ref.watch(Preferences.region);
    // final rules = <SingboxRule>[];
    // final rules = switch (region) {
    //   Region.ir => [
    //       const SingboxRule(
    //         domains: "domain:.ir,geosite:ir",
    //         ip: "geoip:ir",
    //         outbound: RuleOutbound.bypass,
    //       ),
    //     ],
    //   Region.cn => [
    //       const SingboxRule(
    //         domains: "domain:.cn,geosite:cn",
    //         ip: "geoip:cn",
    //         outbound: RuleOutbound.bypass,
    //       ),
    //     ],
    //   Region.ru => [
    //       const SingboxRule(
    //         domains: "domain:.ru",
    //         ip: "geoip:ru",
    //         outbound: RuleOutbound.bypass,
    //       ),
    //     ],
    //   Region.af => [
    //       const SingboxRule(
    //         domains: "domain:.af,geosite:af",
    //         ip: "geoip:af",
    //         outbound: RuleOutbound.bypass,
    //       ),
    //     ],
    //   Region.id => [
    //       const SingboxRule(
    //         domains: "domain:.id,geosite:id",
    //         ip: "geoip:id",
    //         outbound: RuleOutbound.bypass,
    //       ),
    //     ],
    //   _ => <SingboxRule>[],
    // };

    final options = ref.watch(ownSingboxConfigOptions);
    // the kill switch is the VPN's: where there is none, it would only fail the connection
    return ref.watch(killSwitch) && PlatformUtils.hasVpn
        ? SingboxConfigOption.fromJson(
            ConfigOptionRepository.withKillSwitch(
              options.toJson(),
              customRouting: ref.watch(killSwitchCustomRouting),
              applePush: ref.watch(killSwitchApplePush),
            ),
          )
        : options;
  });

  static SingboxPanelOption _panel(Ref ref) {
    // asked of the core only while the connection is shared
    final users = ref.watch(allowConnectionFromLan)
        ? ref.watch(panelUsersNotifierProvider).value ?? const <SingboxPanelUser>[]
        : const <SingboxPanelUser>[];
    int port(StateNotifierProvider<PreferencesNotifier<bool, bool>, bool> on, StateNotifierProvider<PreferencesNotifier<int, int>, int> port) =>
        ref.watch(on) ? ref.watch(port) : 0;
    return SingboxPanelOption(
      noProxy: !ref.watch(panelSocks),
      hysteria2Port: port(panelHysteria2, panelHysteria2Port),
      vlessPort: port(panelVless, panelVlessPort),
      shadowsocksPort: port(panelShadowsocks, panelShadowsocksPort),
      ikev2: ref.watch(panelIkev2),
      internet: ref.watch(panelInternet),
      host: ref.watch(panelHost),
      pagePort: ref.watch(panelPagePort),
      keys: users.isEmpty ? '' : ref.read(panelUsersNotifierProvider.notifier).keys,
      users: users,
    );
  }

  static SingboxConfigOption _singboxConfigOptions(Ref ref) {
    final mode = ref.watch(serviceMode);
    final appProxy = PlatformUtils.isAndroid || ref.watch(defaultOutbound) == DefaultOutbound.block
        ? ref.watch(appProxyProvider)
        : null;
    final level = ref.watch(logLevel);
    // a trace session's end goes with trace only: the session starts before the level changes and
    // ends after it changes back, so each is one change of these options, one reconnect
    final traceUntil = level == LogLevel.trace ? ref.watch(traceSessionProvider) : null;
    final traceAfter = traceUntil == null ? null : ref.read(traceSessionProvider.notifier).levelBefore;
    final traceEnds = traceUntil != null && traceAfter != null && traceAfter != LogLevel.trace;
    // final reg = ref.watch(Preferences.region.notifier).raw();
    return SingboxConfigOption(
      region: ref.watch(region).name,
      defaultProxy: ref.watch(defaultProxy),
      // blockAds: ref.watch(blockAds),
      useSystemTlsEngine: ref.watch(useSystemTlsEngine),
      certificateStore: ref.watch(certificateStore),
      executeConfigAsIs: false,
      logLevel: level,
      logLevelUntil: traceEnds ? traceUntil.toUtc() : null,
      logLevelAfter: traceEnds ? traceAfter : null,
      resolveDestination: ref.watch(resolveDestination),
      blockQuic: ref.watch(blockQuic),
      unownedTun: ref.watch(unownedTun),
      defaultOutbound: ref.watch(defaultOutbound),
      strictProxyFilter: ref.watch(strictProxyFilter),
      combineNetworks: ref.watch(combineNetworks),
      ipv6Mode: ref.watch(ipv6Mode),
      remoteDnsAddress: ref.watch(remoteDnsAddress),
      remoteDnsOnly: ref.watch(remoteDnsOnly),
      remoteDnsDomainStrategy: ref.watch(remoteDnsDomainStrategy),
      directDnsAddress: ref.watch(directDnsAddress),
      directDnsDomainStrategy: ref.watch(directDnsDomainStrategy),
      mixedPort: ref.watch(mixedPort),
      tproxyPort: ref.watch(tproxyPort),
      directPort: ref.watch(directPort),
      redirectPort: ref.watch(redirectPort),
      enableMixedPort: ref.watch(enableMixedPort),
      enableTproxyPort: ref.watch(enableTproxyPort),
      enableDirectPort: ref.watch(enableDirectPort),
      enableRedirectPort: ref.watch(enableRedirectPort),
      tunImplementation: ref.watch(tunImplementation),
      mtu: ref.watch(mtu),
      strictRoute: ref.watch(strictRoute),
      autoRedirect: ref.watch(autoRedirect),
      routeExcludeAddress: TunExcludedRange.enabledOf(ref.watch(tunExcludeRanges)),
      connectionTestUrl: ref.watch(connectionTestUrl),
      urlTestInterval: ref.watch(checkInterval),
      transferCheck: SingboxTransferCheckOption(
        enable: ref.watch(realSpeedTest),
        uploadBytes: ref.watch(realSpeedTestUploadBytes),
        downloadBytes: ref.watch(realSpeedTestDownloadBytes),
      ),
      enableClashApi: ref.watch(enableClashApi),
      clashApiPort: ref.watch(clashApiPort),
      findProcess: !PlatformUtils.isIOS && ref.watch(findProcess),
      psiphonKeepServer: ref.watch(psiphonKeepServer),
      enableTun: mode == ServiceMode.tun || mode == ServiceMode.router,
      routerMode: mode == ServiceMode.router,
      killSwitch: ref.watch(killSwitch),
      killSwitchAllowLan: ref.watch(killSwitchAllowLan),
      killSwitchFirewall: ref.watch(killSwitchFirewall),
      // enableTunService: mode == false, //ServiceMode.tunService,
      setSystemProxy: mode == ServiceMode.systemProxy,
      // bypassLan: ref.watch(bypassLan),
      allowConnectionFromLan: ref.watch(allowConnectionFromLan),
      lanSharingPassword: ref.watch(lanSharingPassword),
      lanSharingPort: ref.watch(lanSharingPort),
      lanSharingAllowedIps: ref.watch(lanSharingAllowedIps),
      lanSharingTrustedWifi: ref.watch(lanSharingTrustedWifi),
      lanSharingTrustWired: ref.watch(lanSharingTrustWired),
      panel: _panel(ref),
      localProxyAuth: ref.watch(localProxyAuth),
      localProxyInVpn: ref.watch(localProxyInVpn),
      appProxyPort: appProxy?.port ?? 0,
      appProxySecret: appProxy?.secret ?? '',
      enableFakeDns: ref.watch(enableFakeDns),
      // enableDnsRouting: ref.watch(enableDnsRouting),
      independentDnsCache: ref.watch(independentDnsCache),
      // mux: SingboxMuxOption(
      //   enable: ref.watch(enableMux),
      //   padding: ref.watch(muxPadding),
      //   maxStreams: ref.watch(muxMaxStreams),
      //   protocol: ref.watch(muxProtocol),
      // ),
      tlsTricks: SingboxTlsTricks(
        enableFragment: ref.watch(enableTlsFragment),
        fragmentPackets: ref.watch(fragmentPackets),
        fragmentSize: ref.watch(tlsFragmentSize),
        fragmentSleep: ref.watch(tlsFragmentSleep),
        mixedSniCase: ref.watch(enableTlsMixedSniCase),
        enablePadding: ref.watch(enableTlsPadding),
        paddingSize: ref.watch(tlsPaddingSize),
        spoofSni: ref.watch(tlsSpoofSni).trim(),
        // the page shows a phone's only method too, when an older default left a raw one stored
        spoofMethod: _tlsSpoofOnlyMethodHere ?? ref.watch(tlsSpoofMethod),
        spoofTtl: ref.watch(tlsSpoofTtl),
      ),
      chainStatus: ref.watch(chainStatus),
      extraSecurity: SingboxExtraSecurityOption(
        mode: ref.watch(extraSecurityMode).coreKey(ref.watch(extraSecurityWarpTunnel)),
        warp: SingboxExtraSecurityWarpOption(
          licenseKey: ref.watch(extraSecurityWarpLicenseKey),
          mtu: ref.watch(extraSecurityWarpMtu),
        ),
        psiphon: SingboxExtraSecurityPsiphonOption(
          region: ref.watch(extraSecurityPsiphonRegion),
          protocolMode: ref.watch(extraSecurityPsiphonProtocolMode),
          oslRootUrl: ref.watch(extraSecurityPsiphonOslRootUrl),
        ),
        profile: SingboxExtraSecurityProfileOption(id: ref.watch(extraSecurityProfileId)),
      ),
      unblocker: SingboxUnblockerOption(
        mode: ref.watch(unblockerMode).coreKey(ref.watch(unblockerWarpTunnel)),
        warp: SingboxUnblockerWarpOption(
          licenseKey: ref.watch(unblockerWarpLicenseKey),
          endpoint: ref.watch(unblockerWarpEndpoint),
          cleanIp: ref.watch(unblockerWarpCleanIp),
          cleanPort: ref.watch(unblockerWarpPort),
          mtu: ref.watch(unblockerWarpMtu),
          scanner: ref.watch(unblockerWarpScanner).orNull,
          masque: ref.watch(unblockerWarpMasque).orNull,
          awg: ref.watch(unblockerWarpAwg).orNull,
          noise: ref.watch(unblockerWarpNoise),
          noiseMode: ref.watch(unblockerWarpNoiseMode),
          noiseSize: ref.watch(unblockerWarpNoiseSize),
          noiseDelay: ref.watch(unblockerWarpNoiseDelay),
        ),
        psiphon: SingboxUnblockerPsiphonOption(
          region: ref.watch(unblockerPsiphonRegion),
          protocolMode: ref.watch(unblockerPsiphonProtocolMode),
          conduitPairingId: ref.watch(unblockerPsiphonConduitPairingId),
          oslRootUrl: ref.watch(unblockerPsiphonOslRootUrl),
          beastMode: ref.watch(unblockerPsiphonBeastMode),
        ),
        profile: SingboxUnblockerProfileOption(id: ref.watch(unblockerProfileId)),
      ),
      routeRule: RouteRule(rules: ref.watch(rulesNotifierProvider)).toProto3Json()! as Map<String, dynamic>,
    );
  }
}

class ConfigOptionRepository with ExceptionHandler, InfraLogger {
  ConfigOptionRepository({
    required this.preferences,
    required SingboxConfigOption Function() getConfigOptions,
    bool Function() killSwitch = _off,
    bool Function() killSwitchCustomRouting = _off,
    bool Function() killSwitchApplePush = _off,
  }) : _getConfigOptions = getConfigOptions,
       _killSwitch = killSwitch,
       _killSwitchCustomRouting = killSwitchCustomRouting,
       _killSwitchApplePush = killSwitchApplePush;

  final SharedPreferences preferences;
  final SingboxConfigOption Function() _getConfigOptions;
  final bool Function() _killSwitch;
  final bool Function() _killSwitchCustomRouting;
  final bool Function() _killSwitchApplePush;

  static bool _off() => false;

  Either<ConfigOptionFailure, SingboxConfigOption> fullOptions() =>
      Either.tryCatch(() => _getConfigOptions(), ConfigOptionFailure.unexpected);

  /// The settings as the core gets them: the user's own, with the profile's override (its headers
  /// and the user's per-profile choices) on top, except what extra security rules out.
  Either<ConfigOptionFailure, SingboxConfigOption> fullOptionsOverrided(String? profileOverride) =>
      Either.tryCatch(() => _getConfigOptions(), ConfigOptionFailure.unexpected).flatMap(
        (options) => Either.tryCatch(() {
          final own = options.toJson();
          final merged = keepOwnRemoteDnsOnly(
            own,
            keepOwnDnsBehindExtraSecurity(
              own,
              ProfileParser.applyProfileOverride(options.toJson(), profileOverride),
            ),
          );
          // a profile does not undo the kill switch, nor turn it or its firewall on or off
          final kept = keepOwnBlockQuic(own, keepOwnKillSwitch(own, merged));
          return SingboxConfigOption.fromJson(
            _killSwitch() && PlatformUtils.hasVpn
                ? withKillSwitch(kept, customRouting: _killSwitchCustomRouting(), applePush: _killSwitchApplePush())
                : kept,
          );
        }, ConfigOptionFailure.unexpected),
      );

  /// The kill switch is the user's alone: a profile that sets it, its firewall or its local
  /// network exception gets the user's own values back. A profile could otherwise turn the
  /// firewall off under a user who relies on it, or on without the user's consent.
  @visibleForTesting
  static Map<String, dynamic> keepOwnKillSwitch(Map<String, dynamic> own, Map<String, dynamic> merged) => {
    ...merged,
    for (final key in const ['kill-switch', 'kill-switch-allow-lan', 'kill-switch-firewall']) key: own[key],
  };

  /// Block QUIC is the user's switch; a subscription's `block-quic: false` header turns it off for its
  /// servers, and nothing a subscription sends turns it on against the user.
  @visibleForTesting
  static Map<String, dynamic> keepOwnBlockQuic(Map<String, dynamic> own, Map<String, dynamic> merged) => {
    ...merged,
    'block-quic': own['block-quic'] != false && merged['block-quic'] != false,
  };

  /// The kill switch on [options]: VPN mode (router mode stays, it is a VPN for the network), routes
  /// that no app goes around, and, without [customRouting], no region bypass, by the core's region
  /// rules or the region rule of the routing list. Without these, a proxy-mode app, a route around
  /// the TUN or a site of the region shows the user's own network. With [customRouting] the user
  /// has agreed that the sites their routing sends direct see their IP, so the region stays; that
  /// traffic leaves from the core's own sockets, which the kill switch lets out. Without it, the
  /// traffic no rule matches takes the proxy also where the user chose direct (`default-outbound`),
  /// and connections with no owning app do not go around it (`unowned-tun`). With [applePush],
  /// Apple's push notifications take the proxy before any rule of the list ([_applePushRules]).
  @visibleForTesting
  static Map<String, dynamic> withKillSwitch(
    Map<String, dynamic> options, {
    bool customRouting = false,
    bool applePush = false,
  }) {
    final routing = options['route-rule'] is Map ? (options['route-rule'] as Map).cast<String, dynamic>() : null;
    // proto3 JSON leaves an empty list out
    var rules = routing?['rules'] as List?;
    if (!customRouting) {
      rules = rules?.where((rule) => rule is! Map || rule['name'] != BuiltinRule.bypassRegion.key).toList();
    }
    if (applePush) {
      // once, also when [options] already went through here
      final names = {for (final rule in _applePushRules) rule['name']};
      rules = [..._applePushRules, ...?rules?.where((rule) => rule is! Map || !names.contains(rule['name']))];
    }
    return {
      ...options,
      'enable-tun': true,
      'set-system-proxy': false,
      'strict-route': true,
      if (!customRouting) ...{
        'region': Region.other.name,
        if (options['default-outbound'] == DefaultOutbound.direct.key) 'default-outbound': DefaultOutbound.proxy.key,
        if (options['unowned-tun'] == UnownedTun.bypass.key) 'unowned-tun': UnownedTun.off.key,
      },
      if (rules != null) 'route-rule': {...?routing, 'rules': rules},
    };
  }

  /// Apple's push service sent through the proxy, ahead of the rules that send Apple's services
  /// direct: its names, and, for the connections without one, port 5223 on the ranges Apple gives
  /// for it (support.apple.com/102266). The rest of those ranges (App Store, iCloud) is untouched.
  static const _applePushRules = <Map<String, dynamic>>[
    {
      'name': 'builtin:applePushDomains',
      'enabled': true,
      'outbound': 'proxy',
      'domain_suffix': ['push.apple.com'],
    },
    {
      'name': 'builtin:applePushAddresses',
      'enabled': true,
      'outbound': 'proxy',
      'ip_cidr': ['17.0.0.0/8', '2620:149:a44::/48', '2403:300:a42::/48', '2403:300:a51::/48', '2a01:b740:a42::/48'],
      'port_range': ['5223'],
    },
  ];

  /// Behind extra security the remote DNS answers through the hop, which a profile's own resolver
  /// was never meant for. So whenever extra security is on when connecting, from the user's
  /// settings or from the profile itself, the profile's remote DNS is not applied and the user's
  /// own stays; the core adds DoH through the profile alone as the group's last resort.
  @visibleForTesting
  static Map<String, dynamic> keepOwnDnsBehindExtraSecurity(Map<String, dynamic> own, Map<String, dynamic> merged) {
    if (merged['chain-status'] != ChainStatus.extraSecurity.key) return merged;
    return {...merged, 'remote-dns-address': own['remote-dns-address']};
  }

  /// While the user lets only their own remote DNS answer, a profile does not put its own in its
  /// place; whether that is on is the user's alone.
  @visibleForTesting
  static Map<String, dynamic> keepOwnRemoteDnsOnly(Map<String, dynamic> own, Map<String, dynamic> merged) => {
    ...merged,
    'remote-dns-only': own['remote-dns-only'],
    if (own['remote-dns-only'] == true) 'remote-dns-address': own['remote-dns-address'],
  };
}

typedef _Preference<T, P> = StateNotifierProvider<PreferencesNotifier<T, P>, T>;

_Preference<WarpEndpointSource, String> _warpEndpoint(String key, WarpEndpointSource byDefault) =>
    PreferencesNotifier.create<WarpEndpointSource, String>(
      key,
      byDefault,
      mapFrom: (value) => WarpEndpointSource.values.asNameMap()[value] ?? byDefault,
      mapTo: (value) => value.name,
    );

/// A WARP block kept as its JSON, so each field the core reads is editable without a preference
/// of its own. A value that no longer reads (an older build's) is the default again, not an error.
_Preference<T, String> _warpBlock<T>(
  String key,
  T byDefault,
  T Function(Map<String, dynamic>) fromJson,
  Map<String, dynamic> Function(T) toJson,
) => PreferencesNotifier.create<T, String>(
  key,
  byDefault,
  mapFrom: (value) {
    if (value.isEmpty) return byDefault;
    try {
      return fromJson((jsonDecode(value) as Map).cast<String, dynamic>());
    } catch (_) {
      return byDefault;
    }
  },
  mapTo: (value) => jsonEncode(toJson(value)),
);

/// The WARP settings of one chain hop, for the panel that edits them. [detour]: the hop dials
/// through the user's pick (extra security), so it never scans. The scanner and noise belong to
/// the unblocker alone.
class WarpHopPreferences {
  const WarpHopPreferences({
    required this.detour,
    required this.tunnel,
    required this.licenseKey,
    required this.mtu,
    this.endpoint,
    this.cleanIp,
    this.cleanPort,
    this.masque,
    this.awg,
    this.scanner,
    this.noise,
    this.noiseMode,
    this.noiseSize,
    this.noiseDelay,
  });

  final bool detour;
  final _Preference<WarpTunnel, String> tunnel;
  final _Preference<String, String> licenseKey;
  final _Preference<int, int> mtu;
  // null: the hop does not offer it, and the core's default applies
  final _Preference<WarpEndpointSource, String>? endpoint;
  final _Preference<String, String>? cleanIp;
  final _Preference<int, int>? cleanPort;
  final _Preference<SingboxWarpMasqueOption, String>? masque;
  final _Preference<SingboxWarpAwgOption, String>? awg;
  final _Preference<SingboxWarpScannerOption, String>? scanner;
  final _Preference<OptionalRange, String>? noise;
  final _Preference<String, String>? noiseMode;
  final _Preference<OptionalRange, String>? noiseSize;
  final _Preference<OptionalRange, String>? noiseDelay;
}
