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

/// A proxy filter as the editor shows it: a [mode] and the user's [text].
class ProxyFilter {
  const ProxyFilter(this.mode, this.text);

  final ProxyFilterMode mode;
  final String text;

  /// The core's expression: empty for every proxy.
  String toRegex() {
    final value = text.trim();
    if (value.isEmpty) return '';
    return switch (mode) {
      ProxyFilterMode.all => '',
      ProxyFilterMode.contains => _escape(value),
      ProxyFilterMode.exact => '^${_escape(value)}\$',
      ProxyFilterMode.regex => value,
    };
  }

  /// The editor's view of a saved expression: the simplest mode that writes it again.
  static ProxyFilter parse(String regex) {
    final value = regex.trim();
    if (value.isEmpty) return const ProxyFilter(ProxyFilterMode.all, '');
    if (value.length > 2 && value.startsWith('^') && value.endsWith(r'$') && !value.endsWith(r'\$')) {
      final name = _unescape(value.substring(1, value.length - 1));
      if (name != null && name.isNotEmpty) return ProxyFilter(ProxyFilterMode.exact, name);
    }
    final text = _unescape(value);
    if (text != null) return ProxyFilter(ProxyFilterMode.contains, text);
    return ProxyFilter(ProxyFilterMode.regex, value);
  }
}
