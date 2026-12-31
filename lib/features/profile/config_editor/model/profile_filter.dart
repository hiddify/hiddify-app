import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart' show countryOf;
import 'package:hiddify/features/proxy/keep_top/keep_top.dart' 
    show isOfKinds, isUserProxy, proxyPort, proxySecurity, proxyTransport;

/// What a profile's filter does to the proxies of its config: the ones it leaves out, of [total] proxies.
/// With [noneLeft] its rules leave no proxy, so the core runs them all and nothing is left out.
typedef ProfileFilterResult = ({Set<ConfigItemRef> dropped, int total, bool noneLeft});

/// The proxies of [doc] the filter in [userOverride] leaves out. The core decides it, each time it builds the
/// config; these are its rules (hiddify-core config.FilteredProxies, ChosenProxies and KindProxies, in hcore's
/// order), so the editor can show what KeepTopDialog's choices do to a list that keeps every proxy. A change
/// there is made here too. What only the running core knows is not in it: how many are the fastest, their
/// pings, and the regions kept by the country of their IP (`keepTopCountries`).
ProfileFilterResult filterProfile(ConfigDocument doc, UserOverride? userOverride) {
  final rules = ProfileParser.filterOverride(userOverride);
  Set<String> kinds(List<String>? values) => {
    for (final value in values ?? const <String>[]) value.trim().toLowerCase(),
  };
  final kindProtocols = kinds(userOverride?.keepTopProtocols);
  final transports = kinds(userOverride?.keepTopTransports);
  final security = kinds(userOverride?.keepTopSecurity);
  final ports = {...?userOverride?.keepTopPorts};
  final ofKind = kindProtocols.isNotEmpty || transports.isNotEmpty || security.isNotEmpty || ports.isNotEmpty;
  final byHand = userOverride?.keepTags ?? const <String>[];
  if (rules.isEmpty && !ofKind && byHand.isEmpty) return (dropped: const {}, total: 0, noneLeft: false);
  List<String> list(String key) => (rules[key] as List<String>?) ?? const [];
  Set<String> lower(String key) => {for (final value in list(key)) value.trim().toLowerCase()};
  Set<String> upper(String key) => {for (final value in list(key)) value.trim().toUpperCase()};
  final keepNames = list('keep-names').map(_namePattern).toList();
  final dropNames = list('drop-names').map(_namePattern).toList();
  final keepProtocols = lower('keep-protocols');
  final dropProtocols = lower('drop-protocols');
  final keepCountries = upper('keep-countries');
  final dropCountries = upper('drop-countries');
  final dropInsecure = rules['drop-insecure'] == true;
  final dropDuplicates = rules['drop-duplicates'] == true;

  final seen = <String>{};
  bool stays(String tag, Map<String, dynamic> item) {
    final name = tag.split('§').first.trim();
    final type = (textOf(item['type']) ?? '').toLowerCase();
    if (keepNames.isNotEmpty && !keepNames.any((matches) => matches(name))) return false;
    if (dropNames.any((matches) => matches(name))) return false;
    if (dropProtocols.contains(type) || (keepProtocols.isNotEmpty && !keepProtocols.contains(type))) return false;
    final country = countryOf(tag);
    if (dropCountries.contains(country) || (keepCountries.isNotEmpty && !keepCountries.contains(country))) return false;
    if (dropInsecure && insecureReason(item) != null) return false;
    // last: only a proxy the other rules keep makes a later one its duplicate
    return !dropDuplicates || seen.add(duplicateKey(item));
  }

  final proxies = <ConfigItemRef, String>{};
  final items = <ConfigItemRef, Map<String, dynamic>>{};
  final byTag = <String, List<Map<String, dynamic>>>{};
  final fit = <String>{};
  for (final kind in ConfigItemKind.values) {
    for (final (index, item) in doc.items(kind).indexed) {
      final tag = textOf(item['tag']) ?? '';
      byTag.putIfAbsent(tag, () => []).add(item);
      if (!isUserProxy(tag, textOf(item['type']) ?? '')) continue;
      proxies[(kind: kind, index: index)] = tag;
      items[(kind: kind, index: index)] = item;
      if (stays(tag, item)) fit.add(tag);
    }
  }

  // [tags], and the proxies they go through, which stay too
  Set<String> withDetours(Set<String> tags) {
    final needed = {...tags};
    final open = tags.toList();
    void addDetours(Object? value) {
      if (value is List) value.forEach(addDetours);
      if (value is! Map) return;
      for (final key in const ['detour', 'handshake_detour']) {
        if (value[key] case final String tag when tag.isNotEmpty && needed.add(tag)) open.add(tag);
      }
      value.values.forEach(addDetours);
    }

    while (open.isNotEmpty) {
      byTag[open.removeLast()]?.forEach(addDetours);
    }
    return needed;
  }

  // each step works on what the one before left, and one that leaves none is not applied
  var left = fit.isEmpty ? proxies.values.toSet() : withDetours(fit);
  var noneLeft = fit.isEmpty;
  final chosen = byHand.toSet().intersection(proxies.values.toSet()).intersection(left);
  if (chosen.isNotEmpty) {
    // the ones picked by hand run whatever their kind
    left = withDetours(chosen);
  } else if (ofKind) {
    final matching = {
      for (final MapEntry(key: ref, value: tag) in proxies.entries)
        if (items[ref]! case final item
            when left.contains(tag) &&
                isOfKinds(
                  textOf(item['type']) ?? '',
                  proxyTransport(item),
                  proxySecurity(item),
                  proxyPort(item),
                  protocols: kindProtocols,
                  transports: transports,
                  securities: security,
                  ports: ports,
                ))
          tag,
    };
    if (matching.isEmpty) {
      noneLeft = true;
    } else {
      left = withDetours(matching);
    }
  }
  final dropped = {
    for (final MapEntry(key: ref, value: tag) in proxies.entries)
      if (!left.contains(tag)) ref,
  };
  return (dropped: dropped, total: proxies.length, noneLeft: noneLeft && dropped.isEmpty && proxies.isNotEmpty);
}

/// What Go's regular expressions (RE2) refuse and Dart's take: looking around and back references.
final _notInGo = RegExp(r'\(\?<?[=!]|\\[1-9]');

/// What Go takes and Dart does not know: the flag for no case (names are matched so anyway), one-letter
/// classes without braces, and the POSIX classes, which are for ASCII only.
final _onlyInGo = RegExp(r'^\(\?i\)|\\([pP])([A-Z])|\[:(\^?)([a-z]+):\]|\\.', dotAll: true);
const _posixClasses = {
  'alnum': '0-9A-Za-z',
  'alpha': 'A-Za-z',
  'ascii': r'\x00-\x7F',
  'blank': r'\t ',
  'cntrl': r'\x00-\x1F\x7F',
  'digit': '0-9',
  'graph': '!-~',
  'lower': 'a-z',
  'print': ' -~',
  'punct': r'!-\/:-@\[-`\{-~',
  'space': r'\t\n\v\f\r ',
  'upper': 'A-Z',
  'word': '0-9A-Za-z_',
  'xdigit': '0-9A-Fa-f',
};

String _asInDart(String pattern) => pattern.replaceAllMapped(_onlyInGo, (match) {
  if (match[1] != null) return '\\${match[1]}{${match[2]}}';
  if (match[4] != null) return match[3]!.isEmpty ? _posixClasses[match[4]] ?? match[0]! : match[0]!;
  return match[0] == '(?i)' ? '' : match[0]!;
});

/// Whether a name matches [pattern], without case: a regular expression, or plain text when it is not a valid
/// one for the core.
bool Function(String name) _namePattern(String pattern) {
  if (!_notInGo.hasMatch(pattern)) {
    // by whole characters, as Go does; Dart then refuses some needless escapes (`\-`) that Go takes
    for (final unicode in const [true, false]) {
      try {
        return RegExp(_asInDart(pattern), caseSensitive: false, unicode: unicode).hasMatch;
      } on FormatException {
        continue;
      }
    }
  }
  final text = pattern.toLowerCase();
  return (name) => name.toLowerCase().contains(text);
}
