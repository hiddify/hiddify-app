import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_backup.dart';

void main() {
  const backup = PerAppProxyBackup(
    include: PerAppProxyBackupMode(selected: ['com.a'], deselected: ['com.b']),
    exclude: PerAppProxyBackupMode(selected: ['com.c']),
  );
  final exported = const JsonEncoder.withIndent('  ').convert(backup.toJson());

  // #3211: a file with the list the clipboard has was refused
  test('an exported list is read back', () {
    expect(PerAppProxyBackup.parse(exported), backup);
  });

  test('a file an older version saved, its JSON in a JSON string, is read too', () {
    expect(PerAppProxyBackup.parse(jsonEncode(exported)), backup);
  });

  test('what is no list is refused', () {
    for (final input in ['', 'text', '"text"', 'null', '[]', '1']) {
      expect(() => PerAppProxyBackup.parse(input), throwsA(anything), reason: input);
    }
  });

  // the error goes to the log, which users send in reports
  test('the error does not quote the text, as the clipboard may hold a link', () {
    for (final input in ['vless://secret@example.com', '"vless://secret@example.com"', '["secret"]']) {
      expect(
        () => PerAppProxyBackup.parse(input),
        throwsA(isA<FormatException>().having((e) => '$e', 'text', isNot(contains('secret')))),
        reason: input,
      );
    }
  });
}
