import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/route_rules/model/proxy_filter.dart';
import 'package:hiddify/utils/validators.dart';

void main() {
  String regex(ProxyFilterMode mode, String text) => ProxyFilter(mode, [text]).toRegex();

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

  test('several texts are alternatives', () {
    expect(const ProxyFilter(ProxyFilterMode.contains, ['de.1', ' fr ', '']).toRegex(), r'de\.1|fr');
    expect(const ProxyFilter(ProxyFilterMode.exact, ['DE|1', 'FR']).toRegex(), r'^DE\|1$|^FR$');
    // the exact ones match whole names only, each of them
    final exact = RegExp(const ProxyFilter(ProxyFilterMode.exact, ['DE', 'FR']).toRegex());
    expect(['DE', 'FR', 'DE 1', 'a FR'].where(exact.hasMatch), ['DE', 'FR']);
  });

  test('a saved expression opens in the simplest mode that writes it again', () {
    for (final (mode, texts) in <(ProxyFilterMode, List<String>)>[
      (ProxyFilterMode.all, []),
      (ProxyFilterMode.contains, ['germany']),
      (ProxyFilterMode.contains, [r'de.1 (fast) $5']),
      (ProxyFilterMode.contains, ['🇩🇪', 'germany', 'a|b']),
      (ProxyFilterMode.exact, ['Germany 1']),
      (ProxyFilterMode.exact, ['a.b', r'c|d$', r'e\']),
      (ProxyFilterMode.regex, ['^de']),
      (ProxyFilterMode.regex, [r'^de$|fr']),
      (ProxyFilterMode.regex, ['de |fr']),
      (ProxyFilterMode.regex, ['de||fr']),
      (ProxyFilterMode.regex, ['(de|fr) 1']),
    ]) {
      final parsed = ProxyFilter.parse(ProxyFilter(mode, texts).toRegex());
      expect((parsed.mode, parsed.texts.join('\n')), (mode, texts.join('\n')), reason: '$mode $texts');
    }
  });

  test('a group is named by the texts, not the expression', () {
    expect(ProxyFilter.shortName(r'^DE \(1\)$'), 'DE (1)');
    expect(ProxyFilter.shortName(r'^DE$|^FR$|^NL$|^US$'), 'DE, FR +2');
    expect(ProxyFilter.shortName('^de'), '^de');
  });
}
