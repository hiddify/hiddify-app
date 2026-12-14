import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/validators.dart';

void main() {
  // hiddify-core#108
  test('isGithubProxy', () {
    for (final value in ['', '  ', 'https://mirror.example', 'https://mirror.example/', 'http://1.2.3.4:8080/gh/']) {
      expect(isGithubProxy(value), isTrue, reason: value);
    }
    for (final value in ['mirror.example', 'ftp://mirror.example/', 'https://', 'https://m.example/?u=', 'https://m.example/#a', 'https://m ex.example/', 'https://m.example/a b/', 'https://m.example/%zz/']) {
      expect(isGithubProxy(value), isFalse, reason: value);
    }
  });

  group('isUrl', () {
    const link = 'https://raw.githubusercontent.com/someone/vpn-configs/refs/heads/main/BLACK_VLESS_RUS.txt';

    test('accepts links', () {
      for (final value in [
        link,
        'http://example.com',
        'https://user:pass@sub-domain.example.co.uk:8443/path?q=1#name',
        'ftp://1.2.3.4/file',
        'https://پیام.ایران.ir/sub',
        // #2720: Punycode labels have two hyphens
        'https://xn--0zwm56d.com/sub',
        'https://sub.xn--e1afmkfd.xn--p1ai/sub',
        'https://测试.com',
      ]) {
        expect(isUrl(value), isTrue, reason: value);
      }
    });

    test('rejects what is not one link', () {
      for (final value in ['', 'example.com', 'https://localhost', 'vless://id@example.com:443', '$link\n$link']) {
        expect(isUrl(value), isFalse, reason: value);
      }
    });

    // #2657: several pasted links took seconds here, on the UI isolate
    test('several links at once are rejected without backtracking', () {
      final text = List.filled(5, link).join('\r\n');
      final watch = Stopwatch()..start();
      expect(isUrl(text), isFalse);
      expect(watch.elapsedMilliseconds, lessThan(50));
    });
  });

  group('isDomainSuffix', () {
    test('accepts what sing-box domain_suffix takes', () {
      for (final value in ['.com', '.ir', 'ir', 'noon.com', '.noon.com', 'mtalk.google.com', 'xn--mgba3a4f16a.ir']) {
        expect(isDomainSuffix(value), isTrue, reason: value);
      }
    });

    test('rejects malformed values', () {
      for (final value in [
        '',
        '.',
        '..com',
        'noon..com',
        'noon.com.',
        '.c',
        'noon com',
        'http://noon.com',
        '*.noon.com',
      ]) {
        expect(isDomainSuffix(value), isFalse, reason: value);
      }
    });
  });

  group('isProxyFilter', () {
    test('accepts empty and the expressions the core reads', () {
      for (final value in [
        '',
        '  ',
        '🇩🇪',
        '🇩🇪|germany',
        r'^🇩🇪 germany \[\d\]$',
        'de|nl',
        '(?i)DE',
        '(?i:de)|nl',
        '(?P<c>de)',
        r'a\\1',
        r'\x41',
      ]) {
        expect(isProxyFilter(value), isTrue, reason: value);
      }
    });

    test('rejects what is not an RE2 expression', () {
      for (final value in ['(🇩🇪', '[de', r'(?=de)', r'(?<!x)de', r'(de)\1', r'\y', r'de\Z', r'(de)\8', '\\🇩🇪']) {
        expect(isProxyFilter(value), isFalse, reason: value);
      }
    });
  });

  // hiddify-app#2856: the LAN sharing allow list, as hiddify-core reads it
  group('isIpOrCidr', () {
    test('addresses and ranges', () {
      for (final value in ['192.168.1.5', '10.0.0.0/8', ' 192.168.1.0/24 ', 'fd00::1', 'fd00::/64', '0.0.0.0/0']) {
        expect(isIpOrCidr(value), isTrue, reason: value);
      }
    });
    test('not addresses', () {
      for (final value in ['', '192.168.1.300', '10.0.0.0/33', 'fd00::/129', '10.0.0.0/', '10.0.0.0/8/1', 'host', '10.0.0.0/08']) {
        expect(isIpOrCidr(value), isFalse, reason: value);
      }
    });
  });

  test('splitListInput', () {
    expect(splitListInput(' 10.0.0.1, 10.0.0.2;10.0.0.3  10.0.0.4 ,'), ['10.0.0.1', '10.0.0.2', '10.0.0.3', '10.0.0.4']);
    expect(splitListInput('  '), isEmpty);
  });

  test('decodeStringList', () {
    expect(decodeStringList('["a; b","c"]'), ['a; b', 'c']);
    expect(decodeStringList('not json'), isEmpty);
    expect(decodeStringList('{"a":1}'), isEmpty);
  });
}
