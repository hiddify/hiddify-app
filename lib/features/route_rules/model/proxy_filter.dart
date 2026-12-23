/// How a routing rule picks its proxies by name. The core reads one RE2 expression
/// (route_rule.proto proxy_filter, matched without regard to case); the rule editor asks the
/// user the simpler way and writes the expression for them.
enum ProxyFilterMode { all, contains, exact, regex }

/// The characters RE2 reads as syntax outside a class.
const _meta = r'\.+*?()|[]{}^$';

String _escape(String text) {
  final out = StringBuffer();
  for (final char in text.split('')) {
    if (_meta.contains(char)) out.write(r'\');
    out.write(char);
  }
  return out.toString();
}

/// [text] when [regex] is [text] escaped, else null: every syntax character escaped, and every
/// backslash escaping one.
String? _unescape(String regex) {
  final out = StringBuffer();
  for (var i = 0; i < regex.length; i++) {
    final char = regex[i];
    if (char == r'\') {
      if (i + 1 >= regex.length || !_meta.contains(regex[i + 1])) return null;
      out.write(regex[++i]);
    } else if (_meta.contains(char)) {
      return null;
    } else {
      out.write(char);
    }
  }
  return out.toString();
}

/// The alternatives of [regex]: its parts between the `|` that are not escaped.
List<String> _alternatives(String regex) {
  final parts = <String>[];
  var start = 0;
  for (var i = 0; i < regex.length; i++) {
    if (regex[i] == r'\') {
      i++;
    } else if (regex[i] == '|') {
      parts.add(regex.substring(start, i));
      start = i + 1;
    }
  }
  return parts..add(regex.substring(start));
}

String? _unescapeExact(String regex) => regex.length > 2 && regex.startsWith('^') && regex.endsWith(r'$')
    ? _unescape(regex.substring(1, regex.length - 1))
    : null;

/// A proxy filter as the editor shows it: a [mode] and the user's [texts]. A name passes when it
/// contains, or is, any of them; with [ProxyFilterMode.regex] the one text is the expression.
class ProxyFilter {
  const ProxyFilter(this.mode, this.texts);

  final ProxyFilterMode mode;
  final List<String> texts;

  /// The core's expression: empty for every proxy.
  String toRegex() {
    final values = [
      for (final text in texts)
        if (text.trim() case final value when value.isNotEmpty) value,
    ];
    return switch (mode) {
      ProxyFilterMode.all => '',
      ProxyFilterMode.contains => values.map(_escape).join('|'),
      ProxyFilterMode.exact => values.map((value) => '^${_escape(value)}\$').join('|'),
      ProxyFilterMode.regex => values.firstOrNull ?? '',
    };
  }

  /// Whether a proxy called [name] passes the [text] of this [mode], as the core compares them:
  /// without regard to case. For the modes that take texts, not an expression.
  static bool matches(ProxyFilterMode mode, String text, String name) => mode == ProxyFilterMode.exact
      ? name.toLowerCase() == text.trim().toLowerCase()
      : name.toLowerCase().contains(text.trim().toLowerCase());

  /// The editor's view of a saved expression: the simplest mode that writes it again.
  static ProxyFilter parse(String regex) {
    final value = regex.trim();
    if (value.isEmpty) return const ProxyFilter(ProxyFilterMode.all, []);
    final parts = _alternatives(value);
    for (final (mode, read) in [(ProxyFilterMode.exact, _unescapeExact), (ProxyFilterMode.contains, _unescape)]) {
      final filter = ProxyFilter(mode, parts.map(read).nonNulls.toList());
      // an expression the mode writes differently ("a||b", "a |b") does not mean the same
      if (filter.texts.length == parts.length && filter.toRegex() == value) return filter;
    }
    return ProxyFilter(ProxyFilterMode.regex, [value]);
  }

  /// A saved expression in a few words, for the name of its group: its first texts, and how many
  /// more there are.
  static String shortName(String regex) {
    final texts = parse(regex).texts;
    return texts.length <= 2 ? texts.join(', ') : '${texts.take(2).join(', ')} +${texts.length - 2}';
  }
}
