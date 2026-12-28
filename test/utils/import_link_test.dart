import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/link_parsers.dart';
import 'package:hiddify/utils/validators.dart';

void main() {
  test("the links of other clients' import buttons add a subscription, a page of the app does not", () {
    for (final link in [
      'hiddify://import/https://a.example/sub?token=1&id=2#Name',
      'hiddify://install-config?url=https%3A%2F%2Fa.example%2Fsub',
      'clash://install-config?url=https%3A%2F%2Fa.example%2Fsub',
      'sing-box://import-remote-profile?url=https%3A%2F%2Fa.example%2Fsub#Name',
    ]) {
      expect(LinkParser.isImport(link), isTrue, reason: link);
    }
    for (final link in ['hiddify:///settings/routing-options?routeRule=abc', 'hiddify://', 'no link']) {
      expect(LinkParser.isImport(link), isFalse, reason: link);
    }
  });

  test('a port range goes up to 65535, and not backwards', () {
    for (final range in ['1', '65535', '1:65535', '1024:65535', '443:443']) {
      expect(isPortOrPortRange(range), isTrue, reason: range);
    }
    for (final range in ['', '0', '65536', '443:80', '1:2:3', 'a:b', '1:']) {
      expect(isPortOrPortRange(range), isFalse, reason: range);
    }
  });
}
