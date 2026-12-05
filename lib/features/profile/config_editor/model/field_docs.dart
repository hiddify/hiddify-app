import 'dart:convert';

/// One step of a field's path from the root of an outbound or endpoint: a property name, and the `type` of the
/// variant the property's object took when it is one of several (the transport's `ws`, `grpc`, ...).
typedef PathSegment = ({String name, String? variant});

/// The English label and description of a field.
class FieldDoc {
  const FieldDoc({this.label, this.description, this.required = false});

  factory FieldDoc.fromJson(Map<String, dynamic> json) => FieldDoc(
    label: json['label'] as String?,
    description: json['description'] as String?,
    required: json['required'] == true,
  );

  final String? label;
  final String? description;

  /// The protocol does not work without the field.
  final bool required;
}

/// What the editor says about a protocol, and where its documentation is.
class ProtocolInfo {
  const ProtocolInfo({required this.type, this.label, this.description, this.doc, this.site});

  factory ProtocolInfo.fromJson(String type, Map<String, dynamic> json) => ProtocolInfo(
    type: type,
    label: json['label'] as String?,
    description: json['description'] as String?,
    doc: json['doc'] as String?,
    site: json['site'] as String?,
  );

  final String type;
  final String? label;
  final String? description;

  /// The page's path on its site, such as `features/protocols/warp` or `configuration/outbound/vless`.
  final String? doc;

  /// `hiddify` for the Hiddify fork's pages on hiddify.com, `singbox` for upstream's.
  final String? site;

  String get displayName => label ?? humanizeKey(type);

  /// The protocol's documentation: the Hiddify fork's pages are on hiddify.com in English (`/core/`) and in
  /// Persian (`/fa/core/`); the upstream protocols are documented on sing-box's own site.
  Uri? docUri({bool persian = false}) {
    final doc = this.doc;
    if (doc == null || doc.isEmpty) return null;
    return switch (site) {
      'singbox' => Uri.parse('https://sing-box.sagernet.org/$doc/'),
      _ => Uri.parse('https://hiddify.com/${persian ? 'fa/' : ''}core/$doc/'),
    };
  }
}

/// The English labels and descriptions of the config's fields, by JSON path (assets/config_editor/config_field_docs.json,
/// made by `make config-editor-assets` from the core's docs and tool/config_editor/field_docs.manual.json).
///
/// A key is the path from the root of an outbound or endpoint, after the protocol it applies to: `vless.uuid` for
/// VLESS's own field, `*.tls.server_name` for a field every protocol shares. The object a `type` picks among
/// variants carries it in brackets: `*.transport[ws].path`. Array items add no step: `wireguard.peers.public_key`.
class FieldDocs {
  FieldDocs._(this._fields, this._protocols);

  factory FieldDocs.fromJson(Map<String, dynamic> json) {
    final fields = <String, FieldDoc>{
      for (final MapEntry(:key, :value) in ((json['fields'] as Map?) ?? const {}).entries)
        if (value is Map<String, dynamic>) key as String: FieldDoc.fromJson(value),
    };
    final protocols = <String, ProtocolInfo>{
      for (final MapEntry(:key, :value) in ((json['protocols'] as Map?) ?? const {}).entries)
        if (value is Map<String, dynamic>) key as String: ProtocolInfo.fromJson(key, value),
    };
    return FieldDocs._(fields, protocols);
  }

  factory FieldDocs.decode(String text) => FieldDocs.fromJson(jsonDecode(text) as Map<String, dynamic>);

  static final empty = FieldDocs._(const {}, const {});

  final Map<String, FieldDoc> _fields;
  final Map<String, ProtocolInfo> _protocols;

  /// The keys a field at [path] of a [type] item is looked up by, most specific first.
  static List<String> keysFor(String type, List<PathSegment> path) {
    final plain = path.map((s) => s.name).join('.');
    final withVariants = path.map((s) => s.variant == null ? s.name : '${s.name}[${s.variant}]').join('.');
    return {
      '$type.$withVariants',
      '$type.$plain',
      '*.$withVariants',
      '*.$plain',
    }.toList();
  }

  FieldDoc? lookup(String type, List<PathSegment> path) {
    if (path.isEmpty) return null;
    for (final key in keysFor(type, path)) {
      if (_fields[key] case final doc?) return doc;
    }
    return null;
  }

  String label(String type, List<PathSegment> path) =>
      lookup(type, path)?.label ?? (path.isEmpty ? '' : humanizeKey(path.last.name));

  String? description(String type, List<PathSegment> path) {
    final text = lookup(type, path)?.description?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  bool isRequired(String type, List<PathSegment> path) => lookup(type, path)?.required ?? false;

  ProtocolInfo protocol(String type) => _protocols[type] ?? ProtocolInfo(type: type);
}

const _acronyms = {
  'tls': 'TLS',
  'sni': 'SNI',
  'uuid': 'UUID',
  'alpn': 'ALPN',
  'mtu': 'MTU',
  'dns': 'DNS',
  'ip': 'IP',
  'ipv4': 'IPv4',
  'ipv6': 'IPv6',
  'inet4': 'IPv4',
  'inet6': 'IPv6',
  'udp': 'UDP',
  'tcp': 'TCP',
  'ech': 'ECH',
  'utls': 'uTLS',
  'quic': 'QUIC',
  'grpc': 'gRPC',
  'http': 'HTTP',
  'url': 'URL',
  'id': 'ID',
  'ttl': 'TTL',
  'warp': 'WARP',
  'psk': 'PSK',
  'rtt': 'RTT',
  'xudp': 'XUDP',
  'kcp': 'KCP',
  'xhttp': 'XHTTP',
  'ws': 'WebSocket',
  'mbps': 'Mbps',
  'sha256': 'SHA-256',
  'api': 'API',
  'ssh': 'SSH',
  'awg': 'AWG',
};

/// `server_port` → "Server port", `portBindings` → "Port bindings": a label for a key no doc names.
String humanizeKey(String key) {
  final words = key
      .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
      .split(RegExp('[_\\-. ]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w.toLowerCase())
      .toList();
  if (words.isEmpty) return key;
  final result = <String>[];
  for (final (i, word) in words.indexed) {
    final acronym = _acronyms[word];
    if (acronym != null) {
      result.add(acronym);
    } else {
      result.add(i == 0 ? '${word[0].toUpperCase()}${word.substring(1)}' : word);
    }
  }
  return result.join(' ');
}
