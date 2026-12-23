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

  /// Points every reference to the tag [from] at [to], after its item was renamed; with [to] null, its
  /// item was removed, and the references go: a proxy that connected through it connects directly.
  /// A reference to no item would fail the start of the whole profile. Nothing changes while another
  /// item still has the tag. Returns a call for each item changed, which puts its references back.
  List<void Function()> retarget(String from, String? to) {
    if (from.isEmpty || from == to || tags.contains(from)) return const [];
    final undo = <void Function()>[];
    for (final kind in ConfigItemKind.values) {
      for (final item in items(kind)) {
        final restore = <void Function()>[];
        void set(Map<String, dynamic> map, String key, Object? value) {
          final old = map[key];
          restore.add(() => map[key] = old);
          value == null ? map.remove(key) : map[key] = value;
        }

        // a detour may also be inside, such as a WARP profile's
        void walk(Object? value) {
          if (value is List) value.forEach(walk);
          if (value is! Map<String, dynamic>) return;
          if (value['detour'] == from) set(value, 'detour', to);
          value.values.toList().forEach(walk);
        }

        walk(item);
        if (item['outbounds'] case final List<dynamic> members when members.contains(from)) {
          set(item, 'outbounds', [
            for (final m in members)
              if (m != from) m else ?to,
          ]);
        }
        if (item['default'] == from) set(item, 'default', to);
        if (restore.isNotEmpty) {
          undo.add(() {
            for (final put in restore) {
              put();
            }
          });
        }
      }
    }
    return undo;
  }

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

/// [value] when it is text. A config the user or a provider wrote may hold anything in any field.
String? textOf(Object? value) => value is String ? value : null;

/// [value] when it is a JSON object, as [textOf].
Map<String, dynamic>? objectOf(Object? value) => value is Map<String, dynamic> ? value : null;

/// The field of [item] the editor cannot show, as it holds the wrong kind of value, or null.
String? wrongTypeField(Map<String, dynamic> item) {
  for (final key in const ['type', 'tag']) {
    if (item[key] != null && item[key] is! String) return key;
  }
  for (final key in const ['tls', 'transport']) {
    if (item[key] != null && item[key] is! Map<String, dynamic>) return key;
  }
  return null;
}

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
  final type = textOf(item['type']) ?? '';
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
  final tls = objectOf(item['tls']);
  bool pinned(Map<String, dynamic> tls, String key) => switch (tls[key]) {
    final String s => s.isNotEmpty,
    final List<dynamic> l => l.isNotEmpty,
    _ => false,
  };
  String? tlsReason() {
    if (tls == null || tls['enabled'] != true) return 'plaintext';
    if (tls['reality'] case {'enabled': true}) return null;
    if (tls['insecure'] == true && !pinned(tls, 'certificate_sha256') && !pinned(tls, 'certificate_public_key_sha256')) {
      return 'tls_insecure';
    }
    return null;
  }

  // MASQUE is always TLS and has only one kind of pin
  String? masqueReason(Map<String, dynamic>? tls) =>
      tls != null && tls['insecure'] == true && !pinned(tls, 'certificate_public_key_sha256') ? 'tls_insecure' : null;

  String? cipherReason(Object? method) => switch ((textOf(method) ?? '').toLowerCase()) {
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
      final encryption = (textOf(item['encryption']) ?? '').trim().toLowerCase();
      if (encryption.isNotEmpty && encryption != 'none') return null;
      return tlsReason();
    case 'http' || 'trojan' || 'anytls' || 'naive' || 'hysteria' || 'hysteria2' || 'tuic' || 'trusttunnel':
      return tlsReason();
    case 'juicity':
      // always TLS; a pinned chain hash checks the server without a CA
      if ((textOf(item['pinned_certchain_sha256']) ?? '').isNotEmpty || tls == null) return null;
      return insecureReason({'type': 'trojan', 'tls': {...tls, 'enabled': true}});
    case 'masque-client':
      return tlsReason();
    case 'masque':
      return masqueReason(tls);
    case 'warp':
      return masqueReason(objectOf(objectOf(item['masque'])?['tls']));
    case 'sudoku':
      if ((textOf(item['aead_method']) ?? '').toLowerCase() != 'none') return null;
      final mask = objectOf(item['http_mask']);
      final maskTls = objectOf(mask?['tls']);
      if (mask?['enabled'] == true && maskTls?['enabled'] == true) {
        return insecureReason({'type': 'trojan', 'tls': maskTls});
      }
      return 'no_cipher';
    case 'masterdns':
      return switch ((textOf(item['encryption']) ?? '').trim().toLowerCase()) {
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

/// What the editor's "Clean up" can remove.
enum ConfigProblem { duplicate, insecure, unreadable }

/// The place of an item in a [ConfigDocument].
typedef ConfigItemRef = ({ConfigItemKind kind, int index});

/// The proxies of a config that repeat another, that are not secure, or that cannot be read. Groups and the
/// built-in outbounds are never in it (see [isEditableOutbound]).
class ConfigProblems {
  ConfigProblems._(this.duplicates, this.insecure, this.unreadable);

  /// Reads [doc]; with [schema], a protocol the core does not know makes an item unreadable.
  factory ConfigProblems.of(ConfigDocument doc, {ConfigSchema? schema}) {
    final duplicates = <ConfigItemRef, String>{};
    final insecure = <ConfigItemRef>{};
    final unreadable = <ConfigItemRef>{};
    final seen = <String, String>{};
    for (final kind in ConfigItemKind.values) {
      for (final (index, raw) in ((doc.root[kind.key] as List?) ?? const []).indexed) {
        final ref = (kind: kind, index: index);
        if (raw is! Map<String, dynamic> || raw['type'] is! String || (raw['type'] as String).isEmpty) {
          unreadable.add(ref);
          continue;
        }
        if (kind == ConfigItemKind.outbound && !isEditableOutbound(raw)) continue;
        final type = raw['type'] as String;
        if (type == 'hinvalid' || (schema != null && schema.protocol(kind, type) == null)) {
          unreadable.add(ref);
          continue;
        }
        final tag = textOf(raw['tag']) ?? '';
        final key = '${kind.key} ${duplicateKey(raw)}';
        if (seen[key] case final String first) {
          duplicates[ref] = first;
        } else {
          seen[key] = tag;
        }
        if (insecureReason(raw) != null) insecure.add(ref);
      }
    }
    return ConfigProblems._(duplicates, insecure, unreadable);
  }

  /// Each item that repeats an earlier one, with the tag of the first of them, which stays.
  final Map<ConfigItemRef, String> duplicates;
  final Set<ConfigItemRef> insecure;
  final Set<ConfigItemRef> unreadable;

  Set<ConfigItemRef> of(ConfigProblem problem) => switch (problem) {
    ConfigProblem.duplicate => duplicates.keys.toSet(),
    ConfigProblem.insecure => insecure,
    ConfigProblem.unreadable => unreadable,
  };

  bool get isEmpty => duplicates.isEmpty && insecure.isEmpty && unreadable.isEmpty;
}

/// What makes two items the same proxy: every field but the name (`tag`), whatever the order of the keys. Two
/// items that differ in any other field (an SNI, a path, a key) are different proxies.
String duplicateKey(Map<String, dynamic> item) => jsonEncode(_sorted({...item}..remove('tag')));

Object? _sorted(Object? value) => switch (value) {
  final Map<dynamic, dynamic> map => {
    for (final key in (map.keys.map((k) => '$k').toList()..sort())) key: _sorted(map[key]),
  },
  final List<dynamic> list => [for (final v in list) _sorted(v)],
  _ => value,
};

extension ConfigDocumentCleanup on ConfigDocument {
  /// Removes the items of [problems] in [chosen], and gives the number removed. An item that one kept uses as
  /// its `detour` stays, unless it is a duplicate: the detour then names the first of its copies. Groups lose
  /// the members removed, and a removed copy becomes the first of its copies; a group never loses its last
  /// member: the first one then stays. A group's `default` follows the same rule, or is dropped when it goes.
  int removeProblems(ConfigProblems problems, Set<ConfigProblem> chosen) {
    final remove = {for (final problem in chosen) ...problems.of(problem)};
    if (remove.isEmpty) return 0;
    Map<String, dynamic>? at(ConfigItemRef ref) => switch ((root[ref.kind.key] as List?)?[ref.index]) {
      final Map<String, dynamic> item => item,
      _ => null,
    };
    final owner = <String, ConfigItemRef>{};
    for (final kind in ConfigItemKind.values) {
      for (final (index, raw) in ((root[kind.key] as List?) ?? const []).indexed) {
        if (raw case {'tag': final String tag} when tag.isNotEmpty) owner.putIfAbsent(tag, () => (kind: kind, index: index));
      }
    }
    final all = [
      for (final kind in ConfigItemKind.values)
        for (var i = 0; i < ((root[kind.key] as List?)?.length ?? 0); i++) (kind: kind, index: i),
    ];
    // a removed duplicate's tag -> the tag of the copy that stays
    String follow(String tag) {
      final ref = owner[tag];
      if (ref != null && remove.contains(ref)) {
        if (problems.duplicates[ref] case final String first when first.isNotEmpty && first != tag) return first;
      }
      return tag;
    }

    bool removed(String tag) => switch (owner[tag]) {
      final ConfigItemRef ref => remove.contains(ref),
      null => false,
    };
    // where a reference to [tag] points after the clean-up, or null when what it can point at goes
    String? resolve(String tag) {
      final to = follow(tag);
      return removed(to) ? null : to;
    }

    // keeps the item a reference to [tag] ends at; true when it was to be removed
    bool keep(String tag) {
      final target = owner[follow(tag)];
      return target != null && remove.remove(target);
    }

    // a kept item keeps its detour, and a group at least one member
    for (var changed = true; changed;) {
      changed = false;
      for (final ref in all) {
        if (remove.contains(ref)) continue;
        final item = at(ref);
        if (item == null) continue;
        if (item['detour'] case final String detour when detour.isNotEmpty && resolve(detour) == null) {
          if (keep(detour)) changed = true;
        }
        if (item['outbounds'] case final List<dynamic> members) {
          final tags = members.whereType<String>().toList();
          if (tags.isNotEmpty && tags.every((m) => resolve(m) == null) && keep(tags.first)) changed = true;
        }
      }
    }
    for (final ref in all) {
      if (remove.contains(ref)) continue;
      final item = at(ref);
      if (item == null) continue;
      if (item['detour'] case final String detour when removed(detour)) item['detour'] = resolve(detour);
      if (item['outbounds'] case final List<dynamic> members) {
        item['outbounds'] = <dynamic>{
          for (final m in members)
            if (m is! String)
              m
            else if (resolve(m) case final String to)
              to,
        }.toList();
      }
      if (item['default'] case final String preferred when removed(preferred)) {
        if (resolve(preferred) case final String to) {
          item['default'] = to;
        } else {
          item.remove('default');
        }
      }
    }
    for (final ref in remove.toList()..sort((a, b) => b.index.compareTo(a.index))) {
      (root[ref.kind.key] as List).removeAt(ref.index);
    }
    return remove.length;
  }
}
