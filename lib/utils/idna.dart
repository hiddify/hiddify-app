/// A link whose host is in another script (`https://测试.com`) with that host in its ASCII form
/// (`https://xn--0zwm56d.com`), which DNS and certificates use. Dart's Uri percent-encodes such a
/// host, which its HTTP client then takes for an IPv6 address with a zone, and the core used the
/// name as it is for TLS (#2720). Anything else is returned as it is.
String normalizeUrlHost(String url) {
  final uri = Uri.tryParse(url);
  // an ASCII host has no %: Uri encodes only what is not ASCII. An IPv6 host keeps its zone
  if (uri == null || !uri.host.contains('%') || uri.host.contains(':')) return url;
  final String host;
  try {
    host = Uri.decodeComponent(uri.host);
  } on FormatException {
    // percent-encoded bytes that are not UTF-8: no name to convert
    return url;
  }
  return uri.replace(host: hostToAscii(host)).toString();
}

/// [host] with each label that is not ASCII in Punycode (RFC 3492), after the parts of the
/// UTS #46 mapping that matter for a typed or pasted link: lower case, and the full stops of
/// other scripts as dots.
String hostToAscii(String host) {
  return host
      .toLowerCase()
      .replaceAll(RegExp('[。．｡]'), '.')
      .split('.')
      .map((label) => label.runes.every((c) => c < 0x80) ? label : 'xn--${_punycode(label.runes.toList())}')
      .join('.');
}

const _base = 36;
const _tMin = 1;
const _tMax = 26;
const _skew = 38;
const _damp = 700;

String _punycode(List<int> input) {
  final out = StringBuffer();
  for (final c in input) {
    if (c < 0x80) out.writeCharCode(c);
  }
  final basic = out.length;
  var handled = basic;
  if (basic > 0) out.write('-');
  var n = 0x80;
  var delta = 0;
  var bias = 72;
  while (handled < input.length) {
    final m = input.where((c) => c >= n).reduce((a, b) => a < b ? a : b);
    delta += (m - n) * (handled + 1);
    n = m;
    for (final c in input) {
      if (c < n) delta++;
      if (c != n) continue;
      var q = delta;
      for (var k = _base; ; k += _base) {
        final t = k <= bias ? _tMin : (k >= bias + _tMax ? _tMax : k - bias);
        if (q < t) break;
        out.writeCharCode(_digit(t + (q - t) % (_base - t)));
        q = (q - t) ~/ (_base - t);
      }
      out.writeCharCode(_digit(q));
      bias = _adapt(delta, handled + 1, first: handled == basic);
      delta = 0;
      handled++;
    }
    delta++;
    n++;
  }
  return out.toString();
}

int _digit(int d) => d < 26 ? 0x61 + d : 0x30 + d - 26;

int _adapt(int delta, int points, {required bool first}) {
  var d = first ? delta ~/ _damp : delta ~/ 2;
  d += d ~/ points;
  var k = 0;
  while (d > ((_base - _tMin) * _tMax) ~/ 2) {
    d ~/= _base - _tMin;
    k += _base;
  }
  return k + (_base - _tMin + 1) * d ~/ (d + _skew);
}

/// Whether [a] and [b] are the same subscription link: the scheme and the host in any letter case,
/// as they have none, and everything else (user, port, path, query, fragment) as it is, since a
/// subscription's path and token are case-sensitive and tell one account from another.
bool sameSubscriptionLink(String a, String b) {
  if (a == b) return true;
  final ua = Uri.tryParse(a);
  final ub = Uri.tryParse(b);
  if (ua == null || ub == null || !ua.hasAuthority || !ub.hasAuthority) return false;
  return ua.scheme.toLowerCase() == ub.scheme.toLowerCase() &&
      ua.host.toLowerCase() == ub.host.toLowerCase() &&
      ua.userInfo == ub.userInfo &&
      ua.port == ub.port &&
      ua.path == ub.path &&
      ua.query == ub.query &&
      ua.fragment == ub.fragment;
}
