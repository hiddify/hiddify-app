import 'dart:convert';

import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';

/// The config the editor works on: a JSON object whose `outbounds` and `endpoints` it lists. Other top-level
/// keys are kept as they are.
class ConfigDocument {
  ConfigDocument(Map<String, dynamic> root) : root = deepCopy(root)! as Map<String, dynamic>;

  ConfigDocument.empty() : root = {'outbounds': <dynamic>[], 'endpoints': <dynamic>[]};

  /// The config in [text], or null when it is not a JSON object.
  static ConfigDocument? tryParse(String text) {
    if (text.trim().isEmpty) return ConfigDocument.empty();
    try {
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic>) return null;
      return ConfigDocument(json);
    } on FormatException {
      return null;
    }
  }

  final Map<String, dynamic> root;

  List<Map<String, dynamic>> items(ConfigItemKind kind) => [
    for (final item in (root[kind.key] as List?) ?? const []) item is Map<String, dynamic> ? item : {'value': item},
  ];

  int get count => ConfigItemKind.values.fold(0, (n, kind) => n + ((root[kind.key] as List?)?.length ?? 0));

  List<dynamic> _list(ConfigItemKind kind) => (root[kind.key] as List?) ?? (root[kind.key] = <dynamic>[]);

  void replace(ConfigItemKind kind, int index, Map<String, dynamic> item) => _list(kind)[index] = item;

  void add(ConfigItemKind kind, Map<String, dynamic> item) => _list(kind).add(item);

  void insert(ConfigItemKind kind, int index, Map<String, dynamic> item) =>
      _list(kind).insert(index.clamp(0, _list(kind).length), item);

  Map<String, dynamic> removeAt(ConfigItemKind kind, int index) => _list(kind).removeAt(index) as Map<String, dynamic>;

  /// Every tag in the config, which a `detour` can name.
  List<String> get tags => [
    for (final kind in ConfigItemKind.values)
      for (final item in items(kind))
        if (item['tag'] case final String tag when tag.isNotEmpty) tag,
  ];

  /// [base], or [base] with the first number that makes it a tag no other item has.
  String uniqueTag(String base, {String? except}) {
    final taken = tags.toSet()..remove(except);
    if (!taken.contains(base)) return base;
    for (var i = 2; ; i++) {
      if (!taken.contains('$base-$i')) return '$base-$i';
    }
  }

  String encode() => const JsonEncoder.withIndent('  ').convert(root);

  /// Adds the proxies and endpoints of the config [json] (what the core makes of proxy links) after the ones
  /// already here, and gives the number added. Groups and the built-in outbounds are left out (see
  /// [isEditableOutbound]); a tag another item has gets a number, and a `detour` to a renamed tag of the
  /// same import follows it.
  int importFrom(String json) {
    final Object? parsed;
    try {
      parsed = jsonDecode(json);
    } on FormatException {
      return 0;
    }
    if (parsed is! Map<String, dynamic>) return 0;
    final imported = <(ConfigItemKind, Map<String, dynamic>)>[
      for (final kind in ConfigItemKind.values)
        if (parsed[kind.key] case final List<dynamic> list)
          for (final item in list)
            if (item is Map<String, dynamic> && (kind == ConfigItemKind.endpoint || isEditableOutbound(item)))
              (kind, deepCopy(item)! as Map<String, dynamic>),
    ];
    // what each tag of the import became; a detour names the first item with its tag
    final renamed = <String, String>{};
    for (final (kind, item) in imported) {
      final tag = switch (item['tag']) {
        final String tag when tag.isNotEmpty => tag,
        _ => null,
      };
      final type = switch (item['type']) {
        final String type when type.isNotEmpty => type,
        _ => 'proxy',
      };
      final unique = uniqueTag(tag ?? type);
      if (tag != null) renamed.putIfAbsent(tag, () => unique);
      item['tag'] = unique;
      add(kind, item);
    }
    for (final (_, item) in imported) {
      if (renamed[item['detour']] case final String tag) item['detour'] = tag;
    }
    return imported.length;
  }
}

/// Whether [outbound] of a config is a proxy the user edits, not a group, a DNS or block outbound, or one
/// of the direct outbounds the core adds itself.
bool isEditableOutbound(Map<String, dynamic> outbound) =>
    outbound['type'] != null &&
    !const ['selector', 'urltest', 'dns', 'block'].contains(outbound['type']) &&
    !const ['direct', 'bypass', 'direct-fragment'].contains(outbound['tag']);

/// A copy of a JSON value that shares no list or map with it.
Object? deepCopy(Object? value) => switch (value) {
  final Map<dynamic, dynamic> map => <String, dynamic>{
    for (final MapEntry(:key, :value) in map.entries) '$key': deepCopy(value),
  },
  final List<dynamic> list => <dynamic>[for (final v in list) deepCopy(v)],
  _ => value,
};

const _transportNames = {
  'ws': 'WS',
  'grpc': 'gRPC',
  'http': 'HTTP',
  'httpupgrade': 'HTTPUpgrade',
  'xhttp': 'XHTTP',
  'quic': 'QUIC',
  'mkcp': 'mKCP',
  'raw': 'RAW',
  'xdrive': 'XDRIVE',
};

/// A transport's name as the proxy list shows it.
String transportName(String type) => _transportNames[type] ?? type.toUpperCase();

/// The protocol, transport and security of an item, as the proxy list shows them: `VLESS · XHTTP · REALITY`.
String protocolSummary(Map<String, dynamic> item, FieldDocs docs) {
  final type = item['type'] as String? ?? '';
  final parts = <String>[if (type.isNotEmpty) docs.protocol(type).displayName];
  if (item['transport'] case {'type': final String transport} when transport.isNotEmpty) {
    parts.add(transportName(transport));
  }
  if (item['tls'] case final Map<String, dynamic> tls when tls['enabled'] == true) {
    parts.add(switch (tls['reality']) {
      {'enabled': true} => 'REALITY',
      _ => 'TLS',
    });
  }
  return parts.join(' · ');
}

/// The server and port an item connects to, as `host:port`, or null when it has none of its own.
String? serverAddress(Map<String, dynamic> item) {
  final server = item['server'];
  if (server is! String || server.isEmpty) {
    if (item['peers'] case [{'address': final String address} && final Map<String, dynamic> peer, ...]) {
      return _hostPort(address, peer['port']);
    }
    return null;
  }
  return _hostPort(server, item['server_port']);
}

/// Shown for a host or port its provider encrypted (an `enc:` value).
const encryptedMark = '🔒';

String _hostPort(String host, Object? port) {
  bool encrypted(Object? v) => v is String && v.startsWith('enc:');
  if (encrypted(host)) return encryptedMark;
  return port == null || encrypted(port) ? host : _withPort(host, port);
}

String _withPort(String host, Object port) => host.contains(':') ? '[$host]:$port' : '$host:$port';

/// Why anyone on the way can read or change an item's traffic, as the core's reasons (`plaintext`, `no_cipher`,
/// `weak_cipher`, `tls_insecure`), or null when they cannot. The same rules as hiddify-sing-box's
/// option.InsecureReason, so the editor marks what the proxy list will mark.
String? insecureReason(Map<String, dynamic> item) {
  final tls = item['tls'] as Map<String, dynamic>?;
  String? tlsReason() {
    if (tls == null || tls['enabled'] != true) return 'plaintext';
    if (tls['reality'] case {'enabled': true}) return null;
    bool pinned(String key) => switch (tls[key]) {
      final String s => s.isNotEmpty,
      final List<dynamic> l => l.isNotEmpty,
      _ => false,
    };
    if (tls['insecure'] == true && !pinned('certificate_sha256') && !pinned('certificate_public_key_sha256')) {
      return 'tls_insecure';
    }
    return null;
  }

  String? cipherReason(Object? method) => switch ((method as String? ?? '').toLowerCase()) {
    '' || 'none' || 'plain' || 'dummy' => 'no_cipher',
    'table' || 'rc4' => 'weak_cipher',
    _ => null,
  };

  switch (item['type']) {
    case 'socks':
      return 'plaintext';
    case 'shadowsocks' || 'shadowsocksr':
      return cipherReason(item['method']);
    case 'vmess':
      if (item['security'] == 'none' || item['security'] == 'zero') {
        final reason = tlsReason();
        return reason == 'plaintext' ? 'no_cipher' : reason;
      }
      return null;
    case 'vless':
      final encryption = (item['encryption'] as String? ?? '').trim().toLowerCase();
      if (encryption.isNotEmpty && encryption != 'none') return null;
      return tlsReason();
    case 'http' || 'trojan' || 'anytls' || 'naive' || 'hysteria' || 'hysteria2' || 'tuic' || 'trusttunnel':
      return tlsReason();
    case 'juicity':
      // always TLS; a pinned chain hash checks the server without a CA
      if ((item['pinned_certchain_sha256'] as String? ?? '').isNotEmpty || tls == null) return null;
      return insecureReason({'type': 'trojan', 'tls': {...tls, 'enabled': true}});
    case 'masterdns':
      return switch ((item['encryption'] as String? ?? '').trim().toLowerCase()) {
        'none' || '0' => 'no_cipher',
        '' || 'xor' || '1' => 'weak_cipher',
        _ => null,
      };
  }
  return null;
}

/// The groups the type picker sorts the protocols into, in the order it shows them.
enum ProtocolCategory { popular, wireguard, unblock, dnsTunnel, other }

/// The category of each protocol the picker offers. Groups, `direct`, `block` and the server-side endpoints are
/// left out: the editor lists the proxies of a profile, and the app makes the groups itself.
const protocolCatalog = <String, ProtocolCategory>{
  'vless': ProtocolCategory.popular,
  'vmess': ProtocolCategory.popular,
  'trojan': ProtocolCategory.popular,
  'shadowsocks': ProtocolCategory.popular,
  'hysteria2': ProtocolCategory.popular,
  'tuic': ProtocolCategory.popular,
  'juicity': ProtocolCategory.popular,
  'shadowquic': ProtocolCategory.popular,
  'wireguard': ProtocolCategory.wireguard,
  'awg': ProtocolCategory.wireguard,
  'warp': ProtocolCategory.wireguard,
  'masque': ProtocolCategory.wireguard,
  'masque-client': ProtocolCategory.wireguard,
  'psiphon': ProtocolCategory.unblock,
  'mieru': ProtocolCategory.unblock,
  'sudoku': ProtocolCategory.unblock,
  'anytls': ProtocolCategory.unblock,
  'naive': ProtocolCategory.unblock,
  'shadowtls': ProtocolCategory.unblock,
  'trusttunnel': ProtocolCategory.unblock,
  'gooserelay': ProtocolCategory.unblock,
  'call': ProtocolCategory.unblock,
  'tor': ProtocolCategory.unblock,
  'dnstt': ProtocolCategory.dnsTunnel,
  'masterdns': ProtocolCategory.dnsTunnel,
  'soar': ProtocolCategory.dnsTunnel,
};

/// The types the picker never offers.
const hiddenProtocols = {
  'selector',
  'urltest',
  'balancer',
  'fallback',
  'direct',
  'block',
  'dns',
  'bridge',
  'hinvalid',
  'masque-server',
  'openvpn-server',
  'ikev2-server',
  'sstp-server',
  'tunnel_server',
};

/// The fields of a protocol the wizard asks for and the editor shows first, beyond `server` and `server_port`.
/// Fields the docs mark required come first and are added to these.
const essentialFields = <String, List<String>>{
  'vless': ['uuid', 'flow'],
  'vmess': ['uuid', 'security', 'alter_id'],
  'trojan': ['password'],
  'shadowsocks': ['method', 'password'],
  'hysteria2': ['password', 'up_mbps', 'down_mbps'],
  'hysteria': ['auth_str', 'up_mbps', 'down_mbps'],
  'tuic': ['uuid', 'password', 'congestion_control'],
  'juicity': ['uuid', 'password', 'congestion_control', 'pinned_certchain_sha256', 'underlay'],
  'shadowquic': [
    'username',
    'password',
    'server_name',
    'alpn',
    'udp_over_stream',
    'zero_rtt_handshake',
    'congestion_control',
  ],
  'socks': ['version', 'username', 'password'],
  'http': ['username', 'password'],
  'ssh': ['user', 'password', 'private_key'],
  'naive': ['username', 'password'],
  'anytls': ['password'],
  'shadowtls': ['version', 'password'],
  'mieru': ['portBindings', 'username', 'password'],
  'wireguard': ['private_key', 'address', 'peers', 'mtu'],
  'awg': ['private_key', 'address', 'peers', 'mtu'],
  'warp': ['mode'],
  'psiphon': ['region'],
  'dnstt': ['domain', 'publicKey', 'resolvers'],
  'masterdns': ['domains', 'resolvers', 'encryption', 'key'],
  'soar': ['domain', 'public_key', 'resolvers'],
  'ikev2-client': ['pre_shared_key', 'username', 'password', 'remote_id', 'local_id', 'transport'],
  'sstp-client': ['username', 'password', 'host', 'tls'],
};

/// Fields the editor tucks under "Connection options": how the core dials, the same for every protocol.
const dialFields = {
  'detour',
  'bind_interface',
  'inet4_bind_address',
  'inet6_bind_address',
  'bind_address_no_port',
  'protect_path',
  'routing_mark',
  'reuse_addr',
  'netns',
  'connect_timeout',
  'tcp_fast_open',
  'tcp_multi_path',
  'disable_tcp_keep_alive',
  'tcp_keep_alive',
  'tcp_keep_alive_interval',
  'udp_fragment',
  'domain_resolver',
  'domain_strategy',
  'network_strategy',
  'network_type',
  'fallback_network_type',
  'fallback_delay',
  'tls_fragment',
  'finalmask',
};

/// The essential fields of [type] that its schema has, in the order the editor shows them.
List<String> essentialsOf(String type, SchemaNode node, FieldDocs docs) {
  final properties = node.properties.keys;
  return {
    for (final key in ['server', 'server_port']) key,
    for (final key in properties)
      if (key != 'type' && key != 'tag' && docs.isRequired(type, [(name: key, variant: null)])) key,
    ...?essentialFields[type],
  }.where(node.properties.containsKey).toList();
}

/// The protocols whose TLS can be REALITY.
const realityProtocols = {'vless', 'trojan'};

/// The protocols that cannot work without TLS: their wizard has no "None" security.
const tlsRequiredProtocols = {
  'hysteria',
  'hysteria2',
  'tuic',
  'juicity',
  'naive',
  'anytls',
  'trusttunnel',
  'shadowtls',
};

/// The transports the wizard offers, in its order; a protocol gets the ones its schema has.
const wizardTransports = ['ws', 'grpc', 'httpupgrade', 'xhttp', 'http', 'quic'];
