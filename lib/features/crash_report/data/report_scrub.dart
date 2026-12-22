/// Removes addresses, domains, links, user IDs and secrets from report text: a port of the core's
/// scrubbing (hiddify-core/hiddify-sing-box/experimental/libbox/h_report_sanitize.go), for the
/// report the app writes alone when its core cannot be set up ([writeReadableReport]). Every other
/// report is scrubbed by the core as it zips it. A change to one is made to the other.
///
/// Dart's expressions backtrack, Go's do not: one that may start anywhere in a long run of the
/// characters it repeats takes time with the square of the run's length (34 seconds for 40 KB of
/// base64). So such a pattern starts only where its run does, with a lookbehind, or repeats a limited
/// number of times.
String scrubReportText(String text) {
  var scrubbed = text;
  for (final (pattern, replace) in _scrubbers) {
    scrubbed = scrubbed.replaceAllMapped(pattern, replace);
  }
  return _scrubDomains(_scrubIPv6(scrubbed));
}

final _scrubbers = <(RegExp, String Function(Match))>[
  // proxy share links and DNS stamps carry server, port and credentials
  (
    RegExp(
      r'''\b(?:vless|vmess|trojan|ss|ssr|socks5?|hysteria2?|hy2|tuic|wireguard|wg|awg|warp|mieru|naive|anytls|shadowtls|sdns|ssh|sudoku)://[^\s"'<>]+''',
      caseSensitive: false,
    ),
    (_) => '<link>',
  ),
  // URLs keep their scheme and host, not their path and query, which can hold tokens
  (RegExp(r'''\b(https?|wss?)://([^/\s"'<>?#]+)[^\s"'<>]*''', caseSensitive: false), (m) => '${m[1]}://<host>'),
  (RegExp(r'\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b', caseSensitive: false), (_) => '<uuid>'),
  (RegExp(r'(?<![a-z0-9._%+-])[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}\b', caseSensitive: false), (_) => '<email>'),
  // private keys in PEM, their line breaks written out or escaped, also when the text ends in one
  (RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(?:-----END [A-Z ]*PRIVATE KEY-----|$)'), (_) => '<key>'),
  // secrets written as key=value, "key": "value", or \"key\":\"value\" in JSON kept as a JSON
  // string, however deep: the WARP configs in the settings gave their private keys away (#3023)
  (
    RegExp(
      r'''(\b|_)(password|passwd|token|auth[_-]?token|secret|private[_-]?key|pre[_-]?shared[_-]?key|psk|key|cookie|license|uuid|client[_-]?id)((?:\\*["'])?\s*[:=]\s*(?:\\*["'])?)(?:\\+[^\s"'\\]|[^\s"',;&\\])+''',
      caseSensitive: false,
    ),
    (m) => '${m[1]}${m[2]}${m[3]}<redacted>',
  ),
  // what still looks like a key of 32 bytes or more in base64, whatever it is called
  (RegExp('(?<![A-Za-z0-9+/])[A-Za-z0-9+/]{42,}={1,2}'), (_) => '<key>'),
  (RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b'), (_) => '<ipv4>'),
  // MAC addresses, as the BSSID of a Wi-Fi network, before IPv6, whose candidates they look like
  (RegExp(r'\b(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}\b', caseSensitive: false), (_) => '<mac>'),
];

/// Text that may be an IPv6 address; [_scrubIPv6] keeps only real ones, so a time (10:01:22) stays.
final _ipv6Candidate = RegExp('(?<![0-9a-f:])[0-9a-f:]*:[0-9a-f:]*:[0-9a-f:]*(?:%[0-9a-z._-]+)?', caseSensitive: false);

String _scrubIPv6(String text) {
  final out = StringBuffer();
  var last = 0;
  for (final match in _ipv6Candidate.allMatches(text)) {
    final start = match.start;
    final end = match.end;
    // part of a word, as "d::" of "std::vector"
    if (start > 0 && _isWord(text.codeUnitAt(start - 1)) || end < text.length && _isWord(text.codeUnitAt(end))) {
      continue;
    }
    final candidate = text.substring(start, end);
    // a colon before or after the address belongs to the text around it ("from fe80::1:")
    for (final trimmed in [candidate, _trimSingleColons(candidate)]) {
      if (_isIPv6(trimmed)) {
        out
          ..write(text.substring(last, start))
          ..write(candidate.replaceFirst(trimmed, '<ipv6>'));
        last = end;
        break;
      }
    }
  }
  out.write(text.substring(last));
  return out.toString();
}

bool _isIPv6(String text) {
  final zone = text.indexOf('%');
  final address = zone < 0 ? text : text.substring(0, zone);
  if (!address.contains(':')) return false;
  try {
    Uri.parseIPv6Address(address);
    return true;
  } on FormatException {
    return false;
  }
}

bool _isWord(int c) => c == 0x5f || c >= 0x30 && c <= 0x39 || c >= 0x61 && c <= 0x7a || c >= 0x41 && c <= 0x5a;

/// Takes a colon off each end, unless it is half of "::".
String _trimSingleColons(String text) {
  var start = 0;
  var end = text.length;
  if (text.startsWith(':') && !text.startsWith('::')) start++;
  if (text.endsWith(':') && !text.endsWith('::')) end--;
  return start < end ? text.substring(start, end) : '';
}

/// Text that may be a domain name: two or more labels and a top-level domain of letters.
/// [_scrubDomains] keeps only those with a known top-level domain, so a file name
/// (configuration.json) or a call in a trace (ref.read) stays.
final _domainCandidate = RegExp(
  r'\b(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.){1,126}([a-z]{2,24})\b\.?',
  caseSensitive: false,
);

/// The top-level domains of more than two letters that are taken for domains; any two-letter one
/// is a country's, except the file extensions in [_fileExtensionTLDs].
const _genericTLDs = {
  'ir', 'com', 'net', 'org', 'info', 'biz', 'edu', 'gov', 'mil', 'int', 'xyz', 'top', 'online', //
  'site', 'cloud', 'club', 'shop', 'store', 'tech', 'space', 'website', 'icu', 'vip', 'pro', 'live',
  'link', 'click', 'fun', 'life', 'world', 'today', 'news', 'blog', 'host', 'network', 'digital',
  'media', 'work', 'cyou', 'buzz', 'sbs', 'lol', 'monster', 'rest', 'best', 'asia', 'mobi', 'name',
  'email', 'lat', 'uno', 'run', 'hair', 'beauty', 'quest', 'skin',
};

/// Two-letter top-level domains that are mostly file extensions in logs.
const _fileExtensionTLDs = {
  'so', 'sh', 'py', 'rs', 'md', 'pl', 'cc', 'mm', 'js', 'ts', 'go', 'kt', 'gz', 'xz', 'db', 'rb', //
  'cs', 'hh',
};

/// Hides domain names, keeping their top-level domain (`<domain>.ir`), which tells a local site from
/// a foreign one. Hosts in a path (github.com/sagernet/sing-box in a trace,
/// /Applications/Hiddify.app/) are kept.
String _scrubDomains(String text) {
  final out = StringBuffer();
  var last = 0;
  for (final match in _domainCandidate.allMatches(text)) {
    final start = match.start;
    final end = match.end;
    final tld = match[1]!;
    final lower = tld.toLowerCase();
    if (!_genericTLDs.contains(lower) && (lower.length != 2 || _fileExtensionTLDs.contains(lower))) continue;
    if (start > 0 && r'/\<@'.contains(text[start - 1]) || end < text.length && text[end] == '/') continue;
    out
      ..write(text.substring(last, start))
      ..write('<domain>.$tld');
    if (text[end - 1] == '.') out.write('.');
    last = end;
  }
  out.write(text.substring(last));
  return out.toString();
}
