import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/idna.dart';

void main() {
  group('hostToAscii', () {
    test('converts labels that are not ASCII (RFC 3492 vectors)', () {
      expect(hostToAscii('测试.com'), 'xn--0zwm56d.com');
      expect(hostToAscii('пример.рф'), 'xn--e1afmkfd.xn--p1ai');
      expect(hostToAscii('bücher.de'), 'xn--bcher-kva.de');
      expect(hostToAscii('ایران.ir'), 'xn--mgba3a4f16a.ir');
      expect(hostToAscii('ПРИМЕР。рф'), 'xn--e1afmkfd.xn--p1ai');
    });

    test('leaves ASCII as it is', () {
      expect(hostToAscii('sub.example.com'), 'sub.example.com');
      expect(hostToAscii('xn--0zwm56d.com'), 'xn--0zwm56d.com');
    });
  });

  group('normalizeUrlHost', () {
    test('a host in another script, raw or percent-encoded', () {
      expect(normalizeUrlHost('https://测试.com/sub?a=1#n'), 'https://xn--0zwm56d.com/sub?a=1#n');
      expect(normalizeUrlHost('https://%E6%B5%8B%E8%AF%95.com:8443/sub'), 'https://xn--0zwm56d.com:8443/sub');
      expect(normalizeUrlHost('https://user:pass@测试.com/'), 'https://user:pass@xn--0zwm56d.com/');
    });

    test('anything else is returned as it is', () {
      for (final url in [
        'https://Example.com/A%20b?x=Y',
        'https://example.com/测试',
        'https://[fe80::1%25en0]:8080/sub',
        'https://1.2.3.4/sub',
        'not a url',
      ]) {
        expect(normalizeUrlHost(url), url);
      }
    });
  });
}
