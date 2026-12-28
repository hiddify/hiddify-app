import 'dart:convert';

/// https://gist.github.com/dperini/729294
final _urlRegex = RegExp(
  // r"^(?:(?:(?:https?|ftp):)?\/\/)(?:\S+(?::\S*)?@)?(?:(?!(?:10|127)(?:\.\d{1,3}){3})(?!(?:169\.254|192\.168)(?:\.\d{1,3}){2})(?!172\.(?:1[6-9]|2\d|3[0-1])(?:\.\d{1,3}){2})(?:[1-9]\d?|1\d\d|2[01]\d|22[0-3])(?:\.(?:1?\d{1,2}|2[0-4]\d|25[0-5])){2}(?:\.(?:[1-9]\d?|1\d\d|2[0-4]\d|25[0-4]))|(?:(?:[a-z0-9\u00a1-\uffff][a-z0-9\u00a1-\uffff_-]{0,62})?[a-z0-9\u00a1-\uffff]\.)+(?:[a-z\u00a1-\uffff]{2,}\.?))(?::\d{2,5})?(?:[/?#]\S*)?$",
  // Every part has one way to match: the old `(?:x+-?)*x+` labels, `\S+(?::\S*)?@` and `(?:\/[^\s]*)?#?.*` matched
  // the same text in many ways, so a text with a second line (two pasted links) backtracked for seconds, and froze
  // the UI on slow devices (#2657). They accepted the same strings as these. A label may have
  // several hyphens inside, as Punycode has (`xn--0zwm56d`, #2720): `-+` and the letters around it
  // take different characters, so there is still one way to match.
  r'^(?:https?|ftp):\/\/(?:\S+@)?(?:(?:[0-9]{1,3}\.){3}[0-9]{1,3}|[a-z\u00a1-\uffff0-9]+(?:-+[a-z\u00a1-\uffff0-9]+)*(?:\.[a-z\u00a1-\uffff0-9]+(?:-+[a-z\u00a1-\uffff0-9]+)*)*\.[a-z\u00a1-\uffff]{2,})(?::\d{2,5})?.*$',
);

/// https://stackoverflow.com/a/12968117
final _portRegex = RegExp(r"^([1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5])$");

// android package-name
// RegExp(r'^([A-Za-z]{1}[A-Za-z\d_]*\.)+[A-Za-z][A-Za-z\d_]*$');
// windows prcess name
// RegExp(r"^(?!\s)[a-zA-Z\d\s\-\]\^!@#$%&()[+_=~'`.,;]+(?<![\s.]|CON|PRN|AUX|NUL|COM[\d]|COM[¹²³]|LPT[\d]|LPT[¹²³])\.(exe|bat|cmd|com)$", caseSensitive: false);
// linux process name
// RegExp(r'''^(?!\s)[a-zA-Z\d\s\-\]\^\\!?@#$%&*()[<>+_=|~'`".,:;]+(?<!\s)$''');
// mac process name
// RegExp(r'''^(?!\s)[a-zA-Z\d\s\-\]\^\\!?@#$%&*()[<>+_=|~'`".,;]+(?<!\s)$''');
// domain
// RegExp(r'^((?=[a-z0-9-]{1,63}\.)(xn--)?[a-z0-9]+(-[a-z0-9]+)*\.)+([a-z]{2,63}|xn--[a-z0-9-]{1,63})$');

final _processNameWindowsRegex = RegExp(r'^[^<>:"\\/|?*]+(?<![\s.])\.(exe|bat|cmd|com)$', caseSensitive: false);

final _processNameLinuxRegex = RegExp(r'^[^\\]+$');

final _processNameMacOSRegex = RegExp(r'^[^\\:]+$');

final _processPathWindowsRegex = RegExp(
  r'^[a-zA-Z]:\\([^<>:"\\/|?*]*(?<!\\)\\)*[^<>:"\\/|?*]+(?<![\s.])\.(exe|bat|cmd|com)$',
  caseSensitive: false,
);

final _processPathLinuxRegex = RegExp(r'^/([^/]*(?<!/)/)*[^/]+$');

final _processPathMacOSRegex = RegExp(r'^/([^/:]*(?<!/)/)*[^/:]+$');

final _cidrPrefixRegex = RegExp(r'^(0|[1-9]\d{0,2})$');

final _domainRegex = RegExp(r'^([a-zA-Z\d\-]+\.)+[a-zA-Z\d\-]{2,}$', caseSensitive: false);

/// What sing-box's domain_suffix takes: a top-level suffix (`.ir`, `ir`), a whole
/// domain with its subdomains (`noon.com`), or only its subdomains (`.noon.com`).
final _domainSuffix = RegExp(r'^\.?([a-zA-Z\d\-_]+\.)*[a-zA-Z\d\-]{2,}$', caseSensitive: false);

/// https://stackoverflow.com/questions/3809401/what-is-a-good-regular-expression-to-match-a-url/3809435#3809435
bool isUrl(String input) {
  return _urlRegex.hasMatch(input.trim().toLowerCase());
}

bool isPort(String input) {
  return _portRegex.hasMatch(input);
}

bool isProcessName(String input) {
  if (_processNameWindowsRegex.hasMatch(input) ||
      _processNameLinuxRegex.hasMatch(input) ||
      _processNameMacOSRegex.hasMatch(input)) {
    return true;
  } else {
    return false;
  }
}

bool isProcessPath(String input) {
  if (_processPathWindowsRegex.hasMatch(input) ||
      _processPathLinuxRegex.hasMatch(input) ||
      _processPathMacOSRegex.hasMatch(input)) {
    return true;
  } else {
    return false;
  }
}

/// A port, or a range as sing-box's port_range takes it: `start:end`, the start not after the end.
bool isPortOrPortRange(String input) {
  final parts = input.split(':');
  if (parts.length > 2 || !parts.every(isPort)) return false;
  return int.parse(parts.first) <= int.parse(parts.last);
}

/// An IPv4 or IPv6 address, with an optional prefix length.
bool isIpCidr(String input) {
  final parts = input.split('/');
  if (parts.length > 2) return false;
  final isIPv6 = parts.first.contains(':');
  try {
    if (isIPv6) {
      Uri.parseIPv6Address(parts.first);
    } else {
      Uri.parseIPv4Address(parts.first);
    }
  } on FormatException {
    return false;
  }
  if (parts.length == 1) return true;
  return _cidrPrefixRegex.hasMatch(parts.last) && int.parse(parts.last) <= (isIPv6 ? 128 : 32);
}

bool isDomain(String input) {
  return _domainRegex.hasMatch(input);
}

bool isDomainSuffix(String input) {
  return _domainSuffix.hasMatch(input);
}

final _githubProxyUnparsable = RegExp(r'\s|%(?![0-9A-Fa-f]{2})');
final _githubProxyHost = RegExp(r'^[A-Za-z0-9.\-_:]+$');

/// A GitHub proxy (`github-proxy`): empty for none, or an http(s) address without a query, which
/// the core puts before a whole GitHub URL (https://mirror.example/https://raw.githubusercontent.com/...).
bool isGithubProxy(String input) {
  final value = input.trim();
  if (value.isEmpty) return true;
  // Uri.tryParse escapes what the core's url.Parse refuses (a space, a bad %-escape, an odd
  // character in the host), and the core then fails the whole config: refuse those here too.
  if (_githubProxyUnparsable.hasMatch(value)) return false;
  final uri = Uri.tryParse(value);
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty &&
      _githubProxyHost.hasMatch(uri.host) &&
      !uri.hasQuery &&
      !uri.hasFragment;
}

// What RE2, which the core matches a proxy filter with, does not have: lookaround.
final _notRe2 = RegExp(r'\(\?<?[=!]');

// RE2's inline flags, which Dart's RegExp does not read: "(?i)", "(?i-s:".
final _re2FlagGroup = RegExp(r'\(\?[imsU]*(?:-[imsU]*)?:');
final _re2Flags = RegExp(r'\(\?[imsU]+(?:-[imsU]*)?\)');

// The letters and digits RE2 takes after a backslash; any other one, or a character past ASCII,
// is an error there, where Dart reads it as the character itself.
const _re2EscapeLetters = 'afnrtvxdDsSwWbBAzpPQE01234567';
final _alnum = RegExp(r'[A-Za-z0-9]');

/// Whether RE2 takes the escapes of [input]: no backreference (a lone \1 to \7, \8, \9), no
/// escaped letter it does not know (\y, \e, \Z), no escaped character past ASCII.
bool _re2Escapes(String input) {
  for (var i = 0; i < input.length; i++) {
    if (input[i] != r'\') continue;
    if (++i >= input.length) return false;
    final c = input.codeUnitAt(i);
    if (c >= 0x80) return false;
    final ch = input[i];
    if (_alnum.hasMatch(ch) && !_re2EscapeLetters.contains(ch)) return false;
    // \1 to \7 is octal only with another octal digit after it; alone it is a backreference
    if ('1234567'.contains(ch) && (i + 1 >= input.length || !'01234567'.contains(input[i + 1]))) return false;
  }
  return true;
}

/// A rule's proxy filter (hiddify-core route_rule.proto proxy_filter): empty, or a regular
/// expression the core can use. The core matches it without case on the names of the proxies.
bool isProxyFilter(String input) {
  if (input.trim().isEmpty) return true;
  if (_notRe2.hasMatch(input) || !_re2Escapes(input)) return false;
  final dart = input
      .replaceAll(_re2FlagGroup, '(?:')
      .replaceAll(_re2Flags, '')
      .replaceAll('(?P<', '(?<');
  try {
    RegExp(dart);
    return true;
  } on FormatException {
    return false;
  }
}

/// Whether [input] is an IP address (v4 or v6) or a CIDR range (an address and a prefix length),
/// as hiddify-core reads them for `lan-sharing-allowed-ips`.
bool isIpOrCidr(String input) {
  final parts = input.trim().split('/');
  if (parts.length > 2 || parts.first.isEmpty) return false;
  final List<int> bytes;
  try {
    bytes = parts.first.contains(':') ? Uri.parseIPv6Address(parts.first) : Uri.parseIPv4Address(parts.first);
  } on FormatException {
    return false;
  }
  if (parts.length == 1) return true;
  final bits = int.tryParse(parts[1]);
  return bits != null && '$bits' == parts[1] && bits >= 0 && bits <= bytes.length * 8;
}

/// The strings of a JSON list; none when [json] is not one.
List<String> decodeStringList(String json) {
  try {
    if (jsonDecode(json) case final List<dynamic> list) return [for (final item in list) if (item is String) item];
  } on FormatException {
    // not JSON: none
  }
  return const [];
}

/// The entries of a list typed as one line, separated by commas, spaces or semicolons.
List<String> splitListInput(String input) =>
    input.split(RegExp(r'[,;\s]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
