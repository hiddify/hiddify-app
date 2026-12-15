import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/route_rules/model/proxy_filter.dart';
import 'package:hiddify/utils/validators.dart';

void main() {
  String regex(ProxyFilterMode mode, String text) => ProxyFilter(mode, text).toRegex();

  test('every mode writes an expression the core reads', () {
    expect(regex(ProxyFilterMode.all, 'anything'), '');
    expect(regex(ProxyFilterMode.contains, 'germany'), 'germany');
    expect(regex(ProxyFilterMode.contains, 'de.1 (fast)'), r'de\.1 \(fast\)');
    expect(regex(ProxyFilterMode.exact, 'Germany 1'), r'^Germany 1$');
    expect(regex(ProxyFilterMode.regex, '🇩🇪|germany'), '🇩🇪|germany');
    expect(regex(ProxyFilterMode.contains, '  '), '');
    for (final mode in ProxyFilterMode.values) {
      expect(isProxyFilter(regex(mode, r'a+b|c[d] $x^ \y')), mode == ProxyFilterMode.regex ? anything : isTrue);
    }
  });

  test('a saved expression opens in the simplest mode that writes it again', () {
    for (final (mode, text) in [
      (ProxyFilterMode.all, ''),
      (ProxyFilterMode.contains, 'germany'),
      (ProxyFilterMode.contains, r'de.1 (fast) $5'),
      (ProxyFilterMode.exact, 'Germany 1'),
      (ProxyFilterMode.exact, 'a.b'),
      (ProxyFilterMode.regex, '🇩🇪|germany'),
      (ProxyFilterMode.regex, '^de'),
    ]) {
      final parsed = ProxyFilter.parse(ProxyFilter(mode, text).toRegex());
      expect((parsed.mode, parsed.text), (mode, text), reason: '$mode $text');
    }
  });
}
