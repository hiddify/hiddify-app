import 'dart:io';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

@JsonEnum(valueField: 'key')
enum ServiceMode {
  proxy("proxy"),
  systemProxy("system-proxy"),
  tun("vpn"),

  /// Linux only: the TUN for the whole network this device routes (a router or gateway), see
  /// hiddify-core docs/router-mode.md.
  router("router")
  // tunService("vpn-service")
  ;

  const ServiceMode(this.key);

  final String key;

  /// The Mac App Store build: its VPN is the Network Extension, and its sandbox can not set the
  /// system proxy.
  static bool get _macAppStore => PlatformUtils.isMacOS && Release.read() == Release.appStore;

  /// VPN everywhere there is one: on desktop it asks for administrator permission once when
  /// connecting, and the user can switch to the system proxy from that prompt instead. A proxy where
  /// there is none: in a browser (the core runs on its server) and in the iOS Simulator.
  static ServiceMode get defaultMode => PlatformUtils.hasVpn ? tun : proxy;

  /// Linux sets the system proxy through GNOME's gsettings or KDE's kwriteconfig (hiddify-sing-box
  /// common/settings/proxy_linux.go). A desktop with neither, such as unkernel's Debian or a bare
  /// window manager, has no system proxy to set: the mode failed every connect with "initialize
  /// system proxy: unsupported desktop environment", so it is not offered there.
  static final bool _linuxCanSetSystemProxy = () {
    final path = (Platform.environment['PATH'] ?? '').split(':').where((dir) => dir.isNotEmpty);
    return const [
      'gsettings',
      'kwriteconfig6',
      'kwriteconfig5',
    ].any((program) => path.any((dir) => File('$dir/$program').existsSync()));
  }();

  /// Router mode is the TUN with auto_redirect, whose nftables chains need the kernel's nf_tables
  /// (hiddify-core v2/config/router_mode.go). A kernel without it, such as unkernel's, failed every
  /// connect with "missing nftables support: create inet nat chain", so the mode is not offered
  /// there. The kernel has it when the module is loaded or built in (/sys/module), or can load it:
  /// modules.dep and modules.builtin list it, and OpenWrt keeps its modules flat in the release's
  /// directory. Reading these needs no root.
  static final bool _linuxHasNftables = () {
    const module = 'nf_tables';
    if (Directory('/sys/module/$module').existsSync()) return true;
    final String release;
    try {
      release = File('/proc/sys/kernel/osrelease').readAsStringSync().trim();
    } on FileSystemException {
      return false;
    }
    final dir = '/lib/modules/$release';
    if (File('$dir/$module.ko').existsSync()) return true;
    for (final list in const ['modules.dep', 'modules.builtin']) {
      try {
        if (File('$dir/$list').readAsStringSync().contains('/$module.ko')) return true;
      } on FileSystemException {
        // not there: the next list, or the kernel has no such module
      }
    }
    return false;
  }();

  /// supported service mode based on platform, use this instead of [values] in UI
  static List<ServiceMode> get choices {
    if (!PlatformUtils.hasVpn) return [proxy];
    if (PlatformUtils.isLinux) {
      return values
          .where((mode) => (mode != systemProxy || _linuxCanSetSystemProxy) && (mode != router || _linuxHasNftables))
          .toList();
    } else if (PlatformUtils.isWindows) {
      return [proxy, systemProxy, tun];
    } else if (_macAppStore) {
      return [proxy, tun];
    } else if (PlatformUtils.isMacOS) {
      return [proxy, systemProxy, tun];
    }
    // mobile
    return [proxy, tun];
  }

  /// The mode a connection runs in: the kill switch turns the proxy modes into VPN mode
  /// (ConfigOptionRepository.withKillSwitch); router mode stays, it is a VPN for the network.
  ServiceMode effective({required bool killSwitch}) => switch (this) {
    // in a browser or the iOS Simulator there is no VPN to turn it into
    proxy || systemProxy when killSwitch && PlatformUtils.hasVpn => tun,
    _ => this,
  };

  // bool get isExperimental => switch (this) {
  //       tun => PlatformUtils.isDesktop,
  //       tunService => PlatformUtils.isDesktop,
  //       _ => false,
  //     };

  String present(TranslationsEn t) => switch (this) {
    proxy => t.pages.settings.inbound.serviceModes.proxy,
    systemProxy => t.pages.settings.inbound.serviceModes.systemProxy,
    tun => t.pages.settings.inbound.serviceModes.tun,
    router => t.pages.settings.inbound.serviceModes.router,
    // tunService => t.pages.settings.inbound.serviceModes.tunService,
  };

  String presentShort(TranslationsEn t) => switch (this) {
    proxy => t.pages.settings.inbound.shortServiceModes.proxy,
    systemProxy => t.pages.settings.inbound.shortServiceModes.systemProxy,
    tun => t.pages.settings.inbound.shortServiceModes.tun,
    router => t.pages.settings.inbound.shortServiceModes.router,
    // tunService => t.pages.settings.inbound.shortServiceModes.tunService,
  };
}

/// The root certificates the core's TLS trusts (`certificate-store`). Chrome's list leaves out the
/// roots a vendor or a state adds to a device.
@JsonEnum(valueField: 'key')
enum CertificateStore {
  chrome("chrome"),
  mozilla("mozilla"),
  system("system");

  const CertificateStore(this.key);

  final String key;

  static CertificateStore fromKey(String key) => values.firstWhere((e) => e.key == key, orElse: () => chrome);

  String present(TranslationsEn t) => switch (this) {
    chrome => t.pages.settings.general.certificateStore.chrome,
    mozilla => t.pages.settings.general.certificateStore.mozilla,
    system => t.pages.settings.general.certificateStore.system,
  };
}

/// The auto mode: the user's goal for picking a server by itself (#2522). Lowest starts the
/// select group on the lowest group, the others set the core's balance group for their goal and
/// start on it; the core maps them (hiddify-core v2/config/auto_mode.go). A pick of a server by
/// hand is kept. Gaming and streaming have the core measure each server's jitter too.
@JsonEnum(valueField: 'key')
enum DefaultProxy {
  lowest("lowest"),
  stable("stable"),
  spread("spread"),
  firstAlive("first-alive"),
  gaming("gaming"),
  streaming("streaming"),

  /// The server that moves a test download fastest, not the one with the lowest ping (#2939): the core
  /// turns its transfer check on for it and ranks by how long each server took.
  speed("speed");

  const DefaultProxy(this.key);

  final String key;

  /// The mode saved under [key]. Before #2522 the choices were lowest, "balance" (spread over all
  /// servers, round robin by default), now spread by a sticky pool, and "first" (the profile's
  /// first server), now the first that works. Anything else is lowest, the default.
  static DefaultProxy fromKey(String key) => switch (key) {
    "balance" => spread,
    "first" => firstAlive,
    _ => values.firstWhere((e) => e.key == key, orElse: () => lowest),
  };

  /// Whether the mode is the core's balance group; lowest is the lowest group.
  bool get usesBalanceGroup => this != lowest;

  /// What the balance group does in this mode: with lowest it is still there to pick by hand, as
  /// spread.
  DefaultProxy get balanceGroupMode => usesBalanceGroup ? this : spread;

  /// How often the servers are tested when the user has not chosen it: a game notices a server
  /// going bad within a minute.
  Duration get defaultCheckInterval => this == gaming ? const Duration(minutes: 1) : const Duration(minutes: 10);

  String present(TranslationsEn t) => switch (this) {
    lowest => t.pages.settings.autoSelect.lowest,
    stable => t.pages.settings.autoSelect.stable,
    spread => t.pages.settings.autoSelect.spread,
    firstAlive => t.pages.settings.autoSelect.firstAlive,
    gaming => t.pages.settings.autoSelect.gaming,
    streaming => t.pages.settings.autoSelect.streaming,
    speed => t.pages.settings.autoSelect.speed,
  };

  String describe(TranslationsEn t) => switch (this) {
    lowest => t.pages.settings.autoSelect.lowestDescription,
    stable => t.pages.settings.autoSelect.stableDescription,
    spread => t.pages.settings.autoSelect.spreadDescription,
    firstAlive => t.pages.settings.autoSelect.firstAliveDescription,
    gaming => t.pages.settings.autoSelect.gamingDescription,
    streaming => t.pages.settings.autoSelect.streamingDescription,
    speed => t.pages.settings.autoSelect.speedDescription,
  };
}

/// IPv6 for the apps. Off by default ([ipv4Only]): most proxies have no IPv6 at their exit, and a
/// connection the proxy cannot carry dies after it opened, which browsers never retry over IPv4
/// (#2307, #2420). On ([preferIPv4], [preferIPv6]), the core verifies each proxy once at its URL
/// test and uses IPv6 only through a proxy found carrying it, carrying the rest over IPv4. IPv6
/// always routes into the VPN, so nothing leaks past it. A subscription may turn it on with an
/// `ipv6-mode` header.
@JsonEnum(valueField: 'key')
enum IPv6Mode {
  ipv4Only("ipv4_only"),
  preferIPv4("prefer_ipv4"),
  preferIPv6("prefer_ipv6");

  const IPv6Mode(this.key);

  final String key;

  /// The stored value; the retired ipv6_only counts as the preference nearest it.
  static IPv6Mode fromKey(String? key) => switch (key) {
    "prefer_ipv4" => preferIPv4,
    "prefer_ipv6" || "ipv6_only" => preferIPv6,
    _ => ipv4Only,
  };

  String present(TranslationsEn t) => switch (this) {
    ipv4Only => t.pages.settings.routing.ipv6Modes.ipv4Only,
    preferIPv4 => t.pages.settings.routing.ipv6Modes.preferIpv4,
    preferIPv6 => t.pages.settings.routing.ipv6Modes.preferIpv6,
  };

  String describe(TranslationsEn t) => switch (this) {
    ipv4Only => t.pages.settings.routing.ipv6Modes.ipv4OnlyDescription,
    preferIPv4 => t.pages.settings.routing.ipv6Modes.preferIpv4Description,
    preferIPv6 => t.pages.settings.routing.ipv6Modes.preferIpv6Description,
  };
}

@JsonEnum(valueField: 'key')
enum DomainStrategy {
  auto(""),
  preferIpv6("prefer_ipv6"),
  preferIpv4("prefer_ipv4"),
  ipv4Only("ipv4_only"),
  ipv6Only("ipv6_only");

  const DomainStrategy(this.key);

  final String key;

  String present(TranslationsEn t) => switch (this) {
    auto => t.pages.settings.dns.domainStrategy.auto,
    preferIpv6 => t.pages.settings.dns.domainStrategy.preferIpv6,
    preferIpv4 => t.pages.settings.dns.domainStrategy.preferIpv4,
    ipv4Only => t.pages.settings.dns.domainStrategy.ipv4Only,
    ipv6Only => t.pages.settings.dns.domainStrategy.ipv6Only,
  };
}

/// What a speed test of a proxy measures: its download, its upload, or both, one after the other.
enum SpeedTestDirection { download, upload, both }

/// The TUN's TCP/IP stack. [sing15] is sing-tun's own stack, the default since sing-box 1.15: the
/// core then sends no `stack` option. The others are the legacy stacks, sent as chosen, kept for a
/// user who needs one until sing-box 1.17 removes them.
enum TunImplementation {
  sing15,
  mixed,
  system,
  gvisor;

  /// Whether it runs under Apple's kill switch (includeAllNetworks). The core puts [sing15] in place
  /// of one that does not (hiddify-core `AppleKillSwitchStack`).
  bool get worksWithAppleKillSwitch => this != mixed && this != system;

  String present(TranslationsEn t) => switch (this) {
    sing15 => t.pages.settings.inbound.tunImplementations.sing15,
    mixed => t.pages.settings.inbound.tunImplementations.mixed,
    system => t.pages.settings.inbound.tunImplementations.system,
    gvisor => t.pages.settings.inbound.tunImplementations.gvisor,
  };
}

@JsonEnum(valueField: 'key')
enum ChainStatus {
  off('off'),
  extraSecurity('extra_security'),
  unblocker('unblocker');

  const ChainStatus(this.key);


  final String key;

  /// The status saved as [value]: its name, or its key in an options file.
  static ChainStatus fromStored(String value) =>
      values.firstWhere((e) => e.name == value || e.key == value, orElse: () => off);

  bool isOff() => this == off;
  bool isUnblocker() => this == unblocker;
  bool isExtraSecurity() => this == extraSecurity;
}

@JsonEnum(valueField: 'key')
enum ChainMode {
  psiphon('psiphon'),
  // WARP races WireGuard, AmneziaWG and MASQUE in the core and keeps the fastest. The core's own
  // "warp" is WireGuard only, so this sends "warp_auto".
  warp('warp_auto'),
  profile('profile');

  const ChainMode(this.key);

  final String key;

  // Modes offered in the UI.
  static const selectable = [psiphon, warp, profile];

  // A stored mode that is no longer selectable falls back to [fallback].
  // [name] is the core's key in an options file.
  static ChainMode fromStored(String name, ChainMode fallback) {
    final mode = ChainMode.values.asNameMap()[name] ?? fromKey(name);
    return mode != null && selectable.contains(mode) ? mode : fallback;
  }

  /// The mode of a core mode key; every WARP tunnel's key is [warp].
  static ChainMode? fromKey(String key) =>
      WarpTunnel.values.any((e) => e.key == key) ? warp : values.where((e) => e.key == key).firstOrNull;

  /// The key the core runs this mode by: WARP's says which tunnel.
  String coreKey(WarpTunnel tunnel) => this == warp ? tunnel.key : key;

  String present(Translations t) => switch (this) {
    psiphon => t.common.psiphon,
    warp => t.common.warp,
    profile => t.common.profile,
  };

  IconData icon() => switch (this) {
    psiphon => Icons.local_parking,
    warp => Icons.cloud,
    profile => Icons.link,
  };

  Color color() => switch (this) {
    psiphon => ChainConst.psiphonColor,
    warp => ChainConst.warpColor,
    profile => ChainConst.profileColor,
  };

  bool isPsiphon() => this == psiphon;
  bool isWarp() => this == warp;
  bool isProfile() => this == profile;
}

/// The tunnel a WARP chain hop runs, by the core's chain mode key.
enum WarpTunnel {
  // races WireGuard, AmneziaWG and MASQUE and keeps the fastest
  auto('warp_auto'),
  wireguard('warp'),
  amneziaWg('warp_awg'),
  masque('warp_masque');

  const WarpTunnel(this.key);

  final String key;

  String present(Translations t) => switch (this) {
    auto => t.common.auto,
    wireguard => 'WireGuard',
    amneziaWg => 'AmneziaWG',
    masque => 'MASQUE',
  };

  /// MASQUE has no WireGuard peer: the clean IP, port and noise do not apply to it.
  bool get usesWireGuardPeer => this != masque;
}

/// Where a WARP chain hop finds its peer.
@JsonEnum(valueField: 'key')
enum WarpEndpointSource {
  /// the endpoint Cloudflare assigned to the device
  profile('profile'),

  /// found by the scanner, which remembers what answered on this network
  scan('scan'),

  /// the address the user typed (the clean IP and port)
  custom('custom');

  const WarpEndpointSource(this.key);

  final String key;

  /// The sources a hop can use. A hop behind a detour (extra security dials through the user's
  /// pick) never scans: probing endpoints through a proxy only measures the proxy, so the core
  /// takes the assigned endpoint instead.
  static List<WarpEndpointSource> of({required bool detour}) => detour ? const [profile, custom] : values;

  String present(Translations t) => switch (this) {
    profile => t.pages.settings.chain.warp.endpointSources.profile,
    scan => t.pages.settings.chain.warp.endpointSources.scan,
    custom => t.pages.settings.chain.warp.endpointSources.custom,
  };
}

@JsonEnum(valueField: 'key')
enum PsiphonRegion {
  auto('AUTO'),
  austria('AT'),
  australia('AU'),
  belgium('BE'),
  bulgaria('BG'),
  canada('CA'),
  switzerland('CH'),
  czechRepublic('CZ'),
  germany('DE'),
  denmark('DK'),
  estonia('EE'),
  spain('ES'),
  finland('FI'),
  france('FR'),
  unitedKingdom('GB'),
  croatia('HR'),
  hungary('HU'),
  ireland('IE'),
  india('IN'),
  italy('IT'),
  japan('JP'),
  latvia('LV'),
  netherlands('NL'),
  norway('NO'),
  poland('PL'),
  portugal('PT'),
  romania('RO'),
  serbia('RS'),
  sweden('SE'),
  singapore('SG'),
  slovakia('SK'),
  unitedStates('US');

  const PsiphonRegion(this.key);

  /// The region stored as its name, or exported in an options file as its [key].
  static PsiphonRegion parse(String text) => values.firstWhere((e) => e.key == text, orElse: () => values.byName(text));

  final String key;

  String present(Translations t) => switch (this) {
    auto => t.pages.settings.chain.psiphon.regions.auto,
    austria => t.pages.settings.chain.psiphon.regions.at,
    australia => t.pages.settings.chain.psiphon.regions.au,
    belgium => t.pages.settings.chain.psiphon.regions.be,
    bulgaria => t.pages.settings.chain.psiphon.regions.bg,
    canada => t.pages.settings.chain.psiphon.regions.ca,
    switzerland => t.pages.settings.chain.psiphon.regions.ch,
    czechRepublic => t.pages.settings.chain.psiphon.regions.cz,
    germany => t.pages.settings.chain.psiphon.regions.de,
    denmark => t.pages.settings.chain.psiphon.regions.dk,
    estonia => t.pages.settings.chain.psiphon.regions.ee,
    spain => t.pages.settings.chain.psiphon.regions.es,
    finland => t.pages.settings.chain.psiphon.regions.fi,
    france => t.pages.settings.chain.psiphon.regions.fr,
    unitedKingdom => t.pages.settings.chain.psiphon.regions.gb,
    croatia => t.pages.settings.chain.psiphon.regions.hr,
    hungary => t.pages.settings.chain.psiphon.regions.hu,
    ireland => t.pages.settings.chain.psiphon.regions.ie,
    india => t.pages.settings.chain.psiphon.regions.kIn,
    italy => t.pages.settings.chain.psiphon.regions.it,
    japan => t.pages.settings.chain.psiphon.regions.jp,
    latvia => t.pages.settings.chain.psiphon.regions.lv,
    netherlands => t.pages.settings.chain.psiphon.regions.nl,
    norway => t.pages.settings.chain.psiphon.regions.no,
    poland => t.pages.settings.chain.psiphon.regions.pl,
    portugal => t.pages.settings.chain.psiphon.regions.pt,
    romania => t.pages.settings.chain.psiphon.regions.ro,
    serbia => t.pages.settings.chain.psiphon.regions.rs,
    sweden => t.pages.settings.chain.psiphon.regions.se,
    singapore => t.pages.settings.chain.psiphon.regions.sg,
    slovakia => t.pages.settings.chain.psiphon.regions.sk,
    unitedStates => t.pages.settings.chain.psiphon.regions.us,
  };
}

enum MuxProtocol { h2mux, smux, yamux }

// @JsonEnum(valueField: 'key')
// enum WarpDetourMode {
//   proxyOverWarp("proxy_over_warp"),
//   warpOverProxy("warp_over_proxy");

//   const WarpDetourMode(this.key);

//   final String key;

//   String present(TranslationsEn t) => switch (this) {
//     proxyOverWarp => t.pages.settings.warp.detourModes.proxyOverWarp,
//     warpOverProxy => t.pages.settings.warp.detourModes.warpOverProxy,
//   };

//   String presentExplain(TranslationsEn t) => switch (this) {
//     proxyOverWarp => t.pages.settings.warp.detourModes.proxyOverWarpExplain,
//     warpOverProxy => t.pages.settings.warp.detourModes.warpOverProxyExplain,
//   };
// }

/// The protocols Psiphon tries (hiddify-core `protocol-mode`). In-proxy (Conduit) runs on UDP from
/// the device, so it is offered on the unblocker hop only, where Psiphon is the first hop.
@JsonEnum(valueField: 'key')
enum PsiphonProtocolMode {
  auto('auto'),
  direct('direct'),
  cdn('cdn'),
  inproxy('inproxy');

  const PsiphonProtocolMode(this.key);

  final String key;

  static const behindDetour = [auto, direct, cdn];

  String present(Translations t) => switch (this) {
    auto => t.pages.settings.chain.psiphon.protocolModes.auto,
    direct => t.pages.settings.chain.psiphon.protocolModes.direct,
    cdn => t.pages.settings.chain.psiphon.protocolModes.cdn,
    inproxy => t.pages.settings.chain.psiphon.protocolModes.inproxy,
  };
}

/// What to do with the connections that reach the TUN with no owning app (`unowned-tun`, Android).
@JsonEnum(valueField: 'key')
enum UnownedTun {
  off(""),
  block("block"),
  bypass("bypass");

  const UnownedTun(this.key);

  final String key;

  static UnownedTun fromKey(String? key) => values.firstWhere((v) => v.key == key, orElse: () => off);

  String present(TranslationsEn t) => switch (this) {
    off => t.pages.settings.routing.unownedTunModes.off,
    block => t.pages.settings.routing.unownedTunModes.block,
    bypass => t.pages.settings.routing.unownedTunModes.bypass,
  };

  String describe(TranslationsEn t) => switch (this) {
    off => t.pages.settings.routing.unownedTunModes.offDescription,
    block => t.pages.settings.routing.unownedTunModes.blockDescription,
    bypass => t.pages.settings.routing.unownedTunModes.bypassDescription,
  };
}

/// Where the traffic no routing rule matches goes (`default-outbound`, #2979): through the proxy,
/// or direct, so only the rules' traffic (a few apps, for example) uses the proxy, or nowhere: the
/// core refuses it, so only the rules' traffic connects (#3079).
@JsonEnum(valueField: 'key')
enum DefaultOutbound {
  proxy("proxy"),
  direct("direct"),
  block("block");

  const DefaultOutbound(this.key);

  final String key;

  static DefaultOutbound fromKey(String? key) => values.firstWhere((v) => v.key == key, orElse: () => proxy);

  String present(TranslationsEn t) => switch (this) {
    proxy => t.pages.settings.routing.defaultOutboundModes.proxy,
    direct => t.pages.settings.routing.defaultOutboundModes.direct,
    block => t.pages.settings.routing.defaultOutboundModes.block,
  };

  String describe(TranslationsEn t) => switch (this) {
    proxy => t.pages.settings.routing.defaultOutboundModes.proxyDescription,
    direct => t.pages.settings.routing.defaultOutboundModes.directDescription,
    block => t.pages.settings.routing.defaultOutboundModes.blockDescription,
  };
}
