/// The tunnels an `aether://` link can name.
enum AetherProtocol {
  wireGuard('wg', 'WireGuard'),
  masque('masque', 'MASQUE'),
  wireGuardInWireGuard('gool', 'WireGuard + WireGuard'),
  wireGuardInMasque('wg-over-masque', 'MASQUE + WireGuard'),
  masqueInMasque('mim', 'MASQUE + MASQUE');

  const AetherProtocol(this.key, this.title);

  final String key;

  /// The outer tunnel first, then the one inside it.
  final String title;

  /// Whether the tunnel the network sees is MASQUE, and not WireGuard.
  bool get outerMasque => this == masque || this == wireGuardInMasque || this == masqueInMasque;

  /// Whether one tunnel runs inside another.
  bool get twoHops => this != wireGuard && this != masque;
}

/// How far the scanner goes, by the link's `scan`.
enum AetherScan { turbo, balanced, thorough, stealth }

/// The choices of the Aether form and the `aether://` link they make, which the core reads
/// (ray2sing's aether.go). A setting the chosen protocol does not use is kept here, so it is back when
/// the protocol is, but stays out of [link].
class AetherSettings {
  const AetherSettings({
    this.name = 'Aether',
    this.protocol = AetherProtocol.masque,
    this.http2 = false,
    this.ipv6 = false,
    this.scan = AetherScan.balanced,
    this.endpoint = '',
    this.noise = '',
    this.noiseCount = '',
    this.noiseSize = '',
    this.noiseDelay = '',
    this.opener = '',
    this.country = '',
    this.serverName = '',
    this.fragment = false,
  });

  final String name;
  final AetherProtocol protocol;

  /// MASQUE over HTTP/2 (TCP), not HTTP/3 (UDP).
  final bool http2;
  final bool ipv6;
  final AetherScan scan;

  /// `host:port` of the tunnel the network sees; empty to scan for one.
  final String endpoint;

  /// WireGuard's noise: empty leaves it to the core's search, [off], or one of [noises].
  final String noise;

  /// Ranges such as `3-7`; empty is what [noise] has itself.
  final String noiseCount;
  final String noiseSize;
  final String noiseDelay;

  /// What is sent ahead of MASQUE's HTTP/3 handshake: empty leaves it to the core, [off], or one of [openers].
  final String opener;

  /// The exit's country, one of [countries]; empty leaves it to the core.
  final String country;

  /// MASQUE's server names, separated by commas; empty is the core's list.
  final String serverName;
  final bool fragment;

  static const off = 'off';

  /// The core's named noises (hiddify.NoisePresets).
  static const noises = ['random', 'quic', 'quic-mimic', 'dns', 'dns-cloudflare', 'sip', 'stun'];
  static const openers = ['stun', 'quic-v2'];

  bool get usesNoise => !protocol.outerMasque;
  bool get usesNoiseDetails => usesNoise && noise.isNotEmpty && noise != off;
  bool get usesHttpVersion => protocol.outerMasque;

  /// HTTP/2 has no opener: the core sends it ahead of a QUIC handshake.
  bool get usesOpener => protocol.outerMasque && !http2;

  /// The address family and the scan are about finding an endpoint; a given one has its own family.
  bool get scans => endpoint.trim().isEmpty;

  /// The countries the exit can be put in. A tunnel in MASQUE is dialed through a public NAT64 there. MASQUE
  /// alone has only its handshake made there, through Psiphon, which the core does over HTTP/3 and IPv4 alone.
  List<String> get countries => switch (protocol) {
    AetherProtocol.wireGuardInMasque || AetherProtocol.masqueInMasque => const ['NL', 'GB', 'FI', 'US'],
    AetherProtocol.masque when !http2 && !_dialsIpv6 => const ['DE'],
    _ => const [],
  };

  /// Whether [link] runs Psiphon, whose terms the user has to agree to.
  bool get usesPsiphon => protocol == AetherProtocol.masque && countries.contains(country);

  bool get _dialsIpv6 => scans ? ipv6 : endpoint.trim().startsWith('[');

  static final _endpoint = RegExp(r'^(\[[0-9a-fA-F:.]+\]|[A-Za-z0-9.-]+):(\d{1,5})$');
  static final _range = RegExp(r'^\d{1,4}(-\d{1,4})?$');
  static final _serverNames = RegExp(r'^[A-Za-z0-9.*_-]+(\s*,\s*[A-Za-z0-9.*_-]+)*$');

  static bool isEndpoint(String value) {
    final port = int.tryParse(_endpoint.firstMatch(value.trim())?[2] ?? '');
    return port != null && port > 0 && port < 65536;
  }

  static bool isRange(String value) {
    if (!_range.hasMatch(value.trim())) return false;
    final ends = value.trim().split('-').map(int.parse).toList();
    return ends.first <= ends.last;
  }

  static bool isServerNames(String value) => _serverNames.hasMatch(value.trim());

  static bool _ok(String value, bool Function(String) check) => value.trim().isEmpty || check(value);

  // Whether the fields [link] uses of a step are empty or well formed.
  bool get isEndpointValid => _ok(endpoint, isEndpoint);
  bool get isNoiseValid =>
      !usesNoiseDetails || [noiseCount, noiseSize, noiseDelay].every((range) => _ok(range, isRange));
  bool get isServerNameValid => !protocol.outerMasque || _ok(serverName, isServerNames);

  /// Whether every field [link] uses is empty or well formed.
  bool get isValid => isEndpointValid && isNoiseValid && isServerNameValid;

  String get link {
    final address = endpoint.trim();
    final query = <String, String>{
      'protocol': protocol.key,
      if (usesHttpVersion) 'transport': http2 ? 'h2' : 'h3',
      'ip': _dialsIpv6 ? 'v6' : 'v4',
      if (scans) 'scan': scan.name,
      if (!scans && protocol.twoHops) 'outer': address,
      if (usesNoise && noise == off) 'noize': off,
      if (usesNoiseDetails) ...{
        'ifpm': noise,
        if (noiseCount.trim().isNotEmpty) 'ifp': noiseCount.trim(),
        if (noiseSize.trim().isNotEmpty) 'ifps': noiseSize.trim(),
        if (noiseDelay.trim().isNotEmpty) 'ifpd': noiseDelay.trim(),
      },
      if (usesOpener && opener.isNotEmpty) 'opener': opener,
      if (countries.contains(country)) (protocol == AetherProtocol.masque ? 'handshake_via' : 'nat64'): country,
      if (protocol.outerMasque) ...{
        if (serverName.trim().isNotEmpty) 'sni': serverName.trim(),
        if (fragment) 'fragment': '1',
      },
    };
    final parameters = query.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
    final title = name.trim().isEmpty ? 'Aether' : name.trim();
    return 'aether://${scans || protocol.twoHops ? '' : address}?$parameters#${Uri.encodeComponent(title)}';
  }

  AetherSettings copyWith({
    String? name,
    AetherProtocol? protocol,
    bool? http2,
    bool? ipv6,
    AetherScan? scan,
    String? endpoint,
    String? noise,
    String? noiseCount,
    String? noiseSize,
    String? noiseDelay,
    String? opener,
    String? country,
    String? serverName,
    bool? fragment,
  }) => AetherSettings(
    name: name ?? this.name,
    protocol: protocol ?? this.protocol,
    http2: http2 ?? this.http2,
    ipv6: ipv6 ?? this.ipv6,
    scan: scan ?? this.scan,
    endpoint: endpoint ?? this.endpoint,
    noise: noise ?? this.noise,
    noiseCount: noiseCount ?? this.noiseCount,
    noiseSize: noiseSize ?? this.noiseSize,
    noiseDelay: noiseDelay ?? this.noiseDelay,
    opener: opener ?? this.opener,
    country: country ?? this.country,
    serverName: serverName ?? this.serverName,
    fragment: fragment ?? this.fragment,
  );
}
