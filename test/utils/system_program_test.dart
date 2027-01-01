import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/system_program.dart';

void main() {
  // #3211: PATH was searched, where a program of the user's own folder comes first
  test('a program is found by its full path, in the first folder that has it', () {
    final root = Directory.systemTemp.createTempSync('system-program');
    addTearDown(() => root.deleteSync(recursive: true));
    final [a, b] = [for (final name in ['a', 'b']) (Directory('${root.path}/$name')..createSync()).path];
    File('$b/pkexec').createSync();
    expect(systemProgram('pkexec', folders: [a, b]), '$b/pkexec');
    File('$a/pkexec').createSync();
    expect(systemProgram('pkexec', folders: [a, b]), '$a/pkexec');
    expect(systemProgram('sudo', folders: [a, b]), isNull);
    expect(systemProgram('$b/pkexec', folders: const []), '$b/pkexec');
    expect(systemProgram('$b/sudo', folders: [a, b]), isNull);
  });

  test('sh is in a system folder', () => expect(systemProgram('sh'), startsWith('/')), testOn: 'linux || mac-os');
}
