import 'dart:convert';

import 'package:crypto/crypto.dart';

/// A user name and password the user gave for a subscription or an OpenVPN server.
typedef Credentials = ({String username, String password});

/// Credentials and trust the user gives for a profile, kept in the profile itself where the core
/// reads them, the same way for every kind:
///
/// - a subscription behind HTTP basic authentication keeps them in its link,
///   `https://user:pass@host/path`, which the core's and the app's downloads both send;
/// - an OpenVPN profile keeps them in its endpoint, as `username` and `password`, and a server
///   certificate the user trusts as `tls.peer_fingerprint` in place of the certificate authority,
///   as OpenVPN 2.6 pins one with `peer-fingerprint`.
abstract final class ProfileCredentials {
  /// [url] with [credentials] as its user info, each part percent-encoded.
  static String withBasicAuth(String url, Credentials credentials) {
    final uri = Uri.parse(url.trim());
    final userInfo = '${Uri.encodeComponent(credentials.username)}:${Uri.encodeComponent(credentials.password)}';
    return uri.replace(userInfo: userInfo).toString();
  }

  /// The credentials in the user info of [url], decoded; null when it has none.
  static Credentials? basicAuthOf(String url) {
    final userInfo = Uri.tryParse(url.trim())?.userInfo ?? '';
    if (userInfo.isEmpty) return null;
    final colon = userInfo.indexOf(':');
    final username = colon < 0 ? userInfo : userInfo.substring(0, colon);
    final password = colon < 0 ? '' : userInfo.substring(colon + 1);
    return (username: decodeUserInfo(username), password: decodeUserInfo(password));
  }

  /// [part] of a link's user info, decoded; as it is when its percent-encoded bytes are not UTF-8.
  static String decodeUserInfo(String part) {
    try {
      return Uri.decodeComponent(part);
    } on FormatException {
      return part;
    }
  }

  /// Whether a server asked for HTTP basic authentication: its `WWW-Authenticate` header names
  /// the Basic scheme. A panel that refuses an expired subscription answers 401 or 403 without it.
  static bool asksBasicAuth(Iterable<String> wwwAuthenticate) =>
      wwwAuthenticate.any((value) => RegExp(r'(^|,)\s*basic\b', caseSensitive: false).hasMatch(value));

  /// The endpoint types that keep a user name, a password and the server certificate the user trusts the
  /// same way: OpenVPN, SSTP (`certificate_sha256` pins the certificate in place of the authority) and
  /// OpenConnect (`peer_fingerprint` pins its public key).
  static const vpnClientTypes = {'openvpn-client', 'sstp-client', 'openconnect'};

  static final _ovpnRemote = RegExp(r'^\s*remote\s', multiLine: true);
  static final _ovpnAuthUserPass = RegExp(r'^\s*auth-user-pass\b', multiLine: true);
  static final _ovpnAuthBlock = RegExp(r'<auth-user-pass>.*?</auth-user-pass>\s*', dotAll: true, caseSensitive: false);

  /// Whether [content] is an OpenVPN profile that asks the user for a user name and password:
  /// `auth-user-pass` with nothing after it, or with a file the app cannot read, and no inline
  /// `<auth-user-pass>` block.
  static bool ovpnNeedsCredentials(String content) {
    if (!_ovpnRemote.hasMatch(content)) return false;
    if (content.toLowerCase().contains('<auth-user-pass>')) return false;
    return _ovpnAuthUserPass.hasMatch(content);
  }

  /// The server an OpenVPN profile connects to first, to name it to the user.
  static String ovpnServer(String content) =>
      RegExp(r'^\s*remote\s+(\S+)', multiLine: true).firstMatch(content)?.group(1) ?? 'OpenVPN';

  /// [content], an OpenVPN profile, with [credentials] as its inline `<auth-user-pass>` block, in
  /// place of the one it had.
  static String ovpnWithCredentials(String content, Credentials credentials) {
    final text = content.replaceAll(_ovpnAuthBlock, '');
    final separator = text.endsWith('\n') ? '' : '\n';
    return '$text$separator<auth-user-pass>\n${credentials.username}\n${credentials.password}\n</auth-user-pass>\n';
  }

  /// The OpenVPN client endpoints of a stored profile (sing-box JSON), with the config they are
  /// in; null when it is not JSON, an encrypted one among them.
  static (Map<String, dynamic>, List<Map<String, dynamic>>)? _ovpnEndpoints(String json) {
    final Object? config;
    try {
      config = jsonDecode(json);
    } on FormatException {
      return null;
    }
    if (config is! Map<String, dynamic>) return null;
    final endpoints = config['endpoints'];
    if (endpoints is! List) return (config, const []);
    return (
      config,
      [
        for (final endpoint in endpoints)
          if (endpoint is Map<String, dynamic> && vpnClientTypes.contains(endpoint['type'])) endpoint,
      ],
    );
  }

  /// The endpoints of [endpoints] that [tag] names; all of them when it names none and there is
  /// one (the app may show a tag the core shortened).
  static List<Map<String, dynamic>> _tagged(List<Map<String, dynamic>> endpoints, String? tag) {
    final named = endpoints.where((e) => e['tag'] == tag).toList();
    if (named.isNotEmpty) return named;
    return endpoints.length == 1 ? endpoints : const [];
  }

  /// Whether [endpoint], an OpenConnect one, signs in with something else than a user name and
  /// password: the cookie of a session, a client certificate, or answers to the server's forms.
  static bool _openConnectSignsInOtherwise(Map<String, dynamic> endpoint) {
    bool given(Object? value) => value != null && value != '' && (value is! List || value.isNotEmpty);
    final tls = endpoint['tls'];
    return given(endpoint['cookie']) ||
        given(endpoint['form_entries']) ||
        (tls is Map && (given(tls['client_certificate']) || given(tls['client_certificate_path'])));
  }

  /// The blank and comment lines [content] starts with, such as `#profile-title: …` of a subscription,
  /// which the core skips, and the rest of it.
  static (String, String) _splitLeadingComments(String content) {
    var start = 0;
    while (start < content.length) {
      final newline = content.indexOf('\n', start);
      final end = newline < 0 ? content.length : newline + 1;
      final line = content.substring(start, end).trim();
      if (line.isNotEmpty && !line.startsWith('#') && !line.startsWith('//')) break;
      start = end;
    }
    return (content.substring(0, start), content.substring(start));
  }

  /// The OpenVPN, SSTP and OpenConnect client endpoints of a sing-box config [content] the user adds, which
  /// sign in with a user name and password and carry none, with the JSON they are in (a whole
  /// config, or one endpoint alone, after any comment lines); null when there is none. An OpenVPN endpoint with a static
  /// key, an SSTP one that signs in with a certificate (EAP-TLS), and an OpenConnect one with a cookie or a
  /// client certificate, need none.
  static (Object, List<Map<String, dynamic>>)? _vpnClientsWithoutCredentials(String content) {
    final json = _splitLeadingComments(content).$2.trim();
    if (!json.startsWith('{')) return null;
    final Object? config;
    try {
      config = jsonDecode(json);
    } on FormatException {
      return null;
    }
    if (config is! Map<String, dynamic>) return null;
    final all = config['endpoints'];
    final own = vpnClientTypes.contains(config['type'])
        ? [config]
        : [
            if (all is List)
              for (final e in all)
                if (e is Map<String, dynamic> && vpnClientTypes.contains(e['type'])) e,
          ];
    final missing = [
      for (final endpoint in own)
        if ((endpoint['username'] ?? '') == '' &&
            !(endpoint['type'] == 'openvpn-client' && endpoint['mode'] == 'static_key') &&
            !(endpoint['type'] == 'sstp-client' && endpoint['eap_tls'] != null) &&
            !(endpoint['type'] == 'openconnect' && _openConnectSignsInOtherwise(endpoint)))
          endpoint,
    ];
    return missing.isEmpty ? null : (config, missing);
  }

  /// Whether [content], a sing-box config the user adds, has an OpenVPN, SSTP or OpenConnect endpoint that
  /// signs in with a user name and password and carries none. An OpenVPN server always asks for
  /// them (`auth-user-pass`), so they are asked for when it is added, as for an `.ovpn` file.
  static bool vpnJsonNeedsCredentials(String content) => _vpnClientsWithoutCredentials(content) != null;

  /// How many endpoints [vpnJsonNeedsCredentials] finds.
  static int vpnJsonCountWithoutCredentials(String content) => _vpnClientsWithoutCredentials(content)?.$2.length ?? 0;

  /// The first endpoint [vpnJsonNeedsCredentials] finds, to name it to the user: its server and
  /// its type.
  static ({String server, String type}) vpnJsonServer(String content) {
    final endpoint = _vpnClientsWithoutCredentials(content)!.$2.first;
    final servers = endpoint['servers'];
    final first = servers is List && servers.isNotEmpty ? servers.first : null;
    final firstServer = first is Map ? first['server'] : null;
    final server = endpoint['server'] ?? firstServer ?? endpoint['tag'] ?? 'OpenVPN';
    return (server: '$server', type: endpoint['type'] as String);
  }

  /// [content] with [credentials] in every endpoint [vpnJsonNeedsCredentials] finds, the comment lines
  /// it starts with kept, as the profile's name and usage are read from them; as it is when there is none.
  static String vpnJsonWithCredentials(String content, Credentials credentials) {
    final found = _vpnClientsWithoutCredentials(content);
    if (found == null) return content;
    for (final endpoint in found.$2) {
      endpoint['username'] = credentials.username;
      endpoint['password'] = credentials.password;
    }
    return _splitLeadingComments(content).$1 + const JsonEncoder.withIndent('  ').convert(found.$1);
  }

  /// Whether the stored profile [json] has an OpenVPN endpoint.
  static bool hasOvpnEndpoint(String json) => _ovpnEndpoints(json)?.$2.isNotEmpty ?? false;

  /// The user name of the OpenVPN endpoint [tag] of the stored profile [json], to fill the
  /// dialog with; null when it has none.
  static String? ovpnUsername(String json, String? tag) {
    final endpoints = _ovpnEndpoints(json);
    if (endpoints == null) return null;
    final username = _tagged(endpoints.$2, tag).firstOrNull?['username'];
    return username is String && username.isNotEmpty ? username : null;
  }

  /// The stored profile [json] with [credentials] in its OpenVPN endpoint [tag]; null when it has
  /// no such endpoint.
  static String? ovpnJsonWithCredentials(String json, String? tag, Credentials credentials) {
    final endpoints = _ovpnEndpoints(json);
    if (endpoints == null) return null;
    final (config, all) = endpoints;
    final targets = _tagged(all, tag);
    if (targets.isEmpty) return null;
    for (final endpoint in targets) {
      endpoint['username'] = credentials.username;
      endpoint['password'] = credentials.password;
    }
    return const JsonEncoder.withIndent('  ').convert(config);
  }

  /// Whether the stored profiles [a] and [b] are the same config, whatever their spacing: the user
  /// gave the answer the profile already had.
  static bool sameConfig(String a, String b) {
    try {
      return jsonEncode(jsonDecode(a)) == jsonEncode(jsonDecode(b));
    } on FormatException {
      return a == b;
    }
  }

  /// The pin of [endpoint]'s type: SSTP's TLS pins by `certificate_sha256`, OpenVPN and OpenConnect by
  /// `peer_fingerprint`.
  static String _pinKey(Map<String, dynamic> endpoint) =>
      endpoint['type'] == 'sstp-client' ? 'certificate_sha256' : 'peer_fingerprint';

  /// The certificate authority of [endpoint]'s type; the file it may be in has `_path` after it.
  static String _caKey(Map<String, dynamic> endpoint) =>
      endpoint['type'] == 'openconnect' ? 'certificate_authority' : 'certificate';

  /// [fingerprint] as the pin of [endpoint]'s type is written: OpenConnect names the hash, of the public key.
  static String _pin(Map<String, dynamic> endpoint, String fingerprint) =>
      endpoint['type'] == 'openconnect' ? 'sha256:$fingerprint' : fingerprint;

  /// The stored profile [json] with the server certificate of [fingerprint] (canonical: 64
  /// lowercase hex digits) pinned in its OpenVPN endpoint [tag], in place of its certificate
  /// authority and the fingerprints it pinned before; null when it has no such endpoint.
  static String? ovpnJsonTrusting(String json, String? tag, String fingerprint) {
    final endpoints = _ovpnEndpoints(json);
    if (endpoints == null) return null;
    final (config, all) = endpoints;
    final targets = _tagged(all, tag);
    if (targets.isEmpty) return null;
    for (final endpoint in targets) {
      final tls = endpoint['tls'] is Map<String, dynamic> ? endpoint['tls'] as Map<String, dynamic> : <String, dynamic>{};
      tls.remove(_caKey(endpoint));
      tls.remove('${_caKey(endpoint)}_path');
      tls.remove('peer_fingerprint');
      tls.remove('certificate_sha256');
      tls[_pinKey(endpoint)] = [_pin(endpoint, fingerprint)];
      endpoint['tls'] = tls;
    }
    return const JsonEncoder.withIndent('  ').convert(config);
  }

  /// The server an endpoint connects to, to compare.
  static String _server(Map<String, dynamic> e) =>
      jsonEncode([e['server'], e['server_port'], e['servers'], e['network']]);

  /// Whether [a] and [b] connect to a server in common: an OpenVPN profile may list several addresses of one,
  /// and one of them changes now and then.
  static bool _sharesServer(Map<String, dynamic> a, Map<String, dynamic> b) {
    Set<String> hosts(Object? servers) => {
      if (servers is List)
        for (final server in servers)
          if (server is Map && server['server'] is String) (server['server'] as String).toLowerCase(),
    };
    return _server(a) == _server(b) || hosts(a['servers']).intersection(hosts(b['servers'])).isNotEmpty;
  }

  /// The server certificates [endpoint] pins. The core stores a list of one as the value alone.
  static List<Object?> _pinsOf(Map<String, dynamic> endpoint) {
    final tls = endpoint['tls'];
    return switch (tls is Map ? tls[_pinKey(endpoint)] : null) {
      final String one when one.isNotEmpty => [one],
      final List<dynamic> many => many,
      _ => const [],
    };
  }

  /// The endpoint of [olds], a profile before its update, that [endpoint] of the updated one was.
  /// A subscription numbers its links by position in their tags ("name § 3"), so a link added or
  /// removed before one gives it another tag, or the tag another server had: the one that connects
  /// to the same server is it, with the same tag when several do; else the one with the same tag,
  /// whose server changed. Its server changed only when no endpoint of [news], the updated ones,
  /// connects to it any more: when one does, the tag went to another server, which gets nothing of it.
  static Map<String, dynamic>? _endpointBefore(
    List<Map<String, dynamic>> olds,
    List<Map<String, dynamic>> news,
    Map<String, dynamic> endpoint,
  ) {
    const server = _server;
    final sameTag = olds.where((e) => e['tag'] == endpoint['tag']).firstOrNull;
    final sameServer = olds.where((e) => server(e) == server(endpoint)).toList();
    if (sameTag != null && sameServer.contains(sameTag)) return sameTag;
    if (sameServer.length == 1) return sameServer.single;
    if (sameTag != null && news.any((e) => server(e) == server(sameTag))) return null;
    return sameTag;
  }

  /// The certificate authority [endpoint] trusts, as a digest to tell a later one from it; null
  /// when it has none written in (a path names no content to compare).
  static String? _caDigest(Map<String, dynamic> endpoint) {
    final tls = endpoint['tls'];
    if (tls is! Map) return null;
    // the core stores a list of one as the value alone
    final certificates = switch (tls[_caKey(endpoint)]) {
      final String one => [one],
      final List<dynamic> many => many.whereType<String>().toList(),
      _ => const <String>[],
    };
    if (certificates.isEmpty) return null;
    final text = certificates.join().replaceAll(RegExp(r'\s+'), '');
    return sha256.convert(utf8.encode(text)).toString();
  }

  /// In place of the digest of a certificate authority: there was none when the user gave the trust.
  static const _noCa = '';

  /// The certificate authorities that trusting a server certificate in the OpenVPN endpoint [tag]
  /// of the stored profile [json] puts aside ([ovpnJsonTrusting]), as digests by endpoint tag: an
  /// update keeps the user's trust while the server still sends the same one (see [carryOvpnEdits]).
  static Map<String, String> ovpnCasReplaced(String json, String? tag) {
    final endpoints = _ovpnEndpoints(json);
    if (endpoints == null) return const {};
    return {
      for (final endpoint in _tagged(endpoints.$2, tag))
        // with a certificate trusted before, the authority was put aside then, and is kept already
        if ((endpoint['tag'], _caDigest(endpoint) ?? (_pinsOf(endpoint).isEmpty ? _noCa : null)) case (
          final String tag,
          final String digest,
        ))
          tag: digest,
    };
  }

  /// [carryOvpnEdits] with no record of the certificate authorities the user's trust put aside.
  static String carryOvpnUserEdits(String oldJson, String newJson) => carryOvpnEdits(oldJson, newJson).json;

  /// [newJson], a subscription's profile as the server sent it now, with what the user gave its
  /// OpenVPN endpoints in [oldJson] before: the credentials, where the server sent none, and a
  /// trusted server certificate, where the server pins none and still sends the certificate
  /// authority the user's trust put aside ([casReplaced]: digests by the endpoint's tag in
  /// [oldJson], see [ovpnCasReplaced]). When the server sends another one, the trust is not carried:
  /// the new authority is used, and the user is asked again only when it does not verify the server
  /// either. A trust with no digest kept (saved by an older version) is carried, and the authority
  /// it puts aside now is remembered. Gives [newJson] as it is when nothing carries over, and the
  /// digests of the trusts carried, by their tag in it.
  static ({String json, Map<String, String> casReplaced}) carryOvpnEdits(
    String oldJson,
    String newJson, {
    Map<String, String> casReplaced = const {},
  }) {
    final before = _ovpnEndpoints(oldJson);
    final after = _ovpnEndpoints(newJson);
    final kept = <String, String>{};
    if (before == null || after == null || before.$2.isEmpty || after.$2.isEmpty) {
      return (json: newJson, casReplaced: kept);
    }
    var changed = false;
    for (final endpoint in after.$2) {
      final old = _endpointBefore(before.$2, after.$2, endpoint);
      if (old == null) continue;
      final username = old['username'];
      if ((endpoint['username'] ?? '') == '' && username is String && username.isNotEmpty) {
        endpoint['username'] = username;
        endpoint['password'] = old['password'] ?? '';
        changed = true;
      }
      final oldTls = old['tls'];
      final pinned = _pinsOf(old);
      // the certificate is of that server: another one, or another protocol, shows its own
      final trustedByUser =
          oldTls is Map &&
          oldTls[_caKey(old)] == null &&
          pinned.isNotEmpty &&
          old['type'] == endpoint['type'] &&
          _sharesServer(old, endpoint);
      // a link with nothing to say about TLS has none at all
      final tls = endpoint['tls'] ?? <String, dynamic>{};
      if (trustedByUser && tls is Map<String, dynamic> && tls[_pinKey(endpoint)] == null) {
        final now = _caDigest(endpoint);
        final replaced = casReplaced[old['tag']];
        // another certificate authority than the one the user put aside: the server changed it, and
        // the new one is tried before the user is asked
        if (now != null && replaced != null && now != replaced) continue;
        tls.remove(_caKey(endpoint));
        tls.remove('${_caKey(endpoint)}_path');
        tls[_pinKey(endpoint)] = List<Object?>.of(pinned);
        endpoint['tls'] = tls;
        if (endpoint['tag'] case final String tag) kept[tag] = replaced ?? now ?? _noCa;
        changed = true;
      }
    }
    return (json: changed ? const JsonEncoder.withIndent('  ').convert(after.$1) : newJson, casReplaced: kept);
  }

  static final _peerFingerprint = RegExp(r'peer-fingerprint ((?:[0-9A-F]{2}:){31}[0-9A-F]{2})');

  /// The server certificate an OpenVPN endpoint does not trust, from its error: the fingerprint it
  /// offers to pin, canonical; null when the error is another.
  static String? ovpnUntrustedFingerprint(String error) =>
      _peerFingerprint.firstMatch(error)?.group(1)!.replaceAll(':', '').toLowerCase();

  /// Whether the error of an OpenVPN endpoint is a refused user name and password (AUTH_FAILED): not
  /// a failure the server calls temporary, nor a challenge it asks, which other credentials do not answer.
  static bool ovpnAuthFailed(String error) =>
      error.contains('authentication failed') &&
      !error.contains('authentication failed: temporary failure') &&
      !error.contains('authentication failed: dynamic challenge required');

  /// A canonical fingerprint as people compare them: upper case byte pairs separated by colons.
  static String displayFingerprint(String fingerprint) => [
    for (var i = 0; i + 1 < fingerprint.length; i += 2) fingerprint.substring(i, i + 2).toUpperCase(),
  ].join(':');
}
