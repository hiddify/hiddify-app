import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/add/profile_files.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';

ProfileFile _file(String name) => (name: name, bytes: Uint8List(0));

void main() {
  test('adds every file, in order, a zip as an archive', () async {
    final calls = <String>[];
    final result = await addProfileFiles(
      [_file('a.conf'), _file('b.ZIP'), _file('c.ovpn')],
      addText: (f) async => calls.add('text ${f.name}'),
      addArchive: (f) async => calls.add('zip ${f.name}'),
    );
    expect(calls, ['text a.conf', 'zip b.ZIP', 'text c.ovpn']);
    expect(result.added, 3);
    expect(result.failed, isEmpty);
  });

  test('waits for each add before the next starts', () async {
    final first = Completer<void>();
    final started = <String>[];
    final done = addProfileFiles(
      [_file('a.conf'), _file('b.conf')],
      addText: (f) {
        started.add(f.name);
        return f.name == 'a.conf' ? first.future : Future.value();
      },
      addArchive: (_) async {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(started, ['a.conf']);
    first.complete();
    expect((await done).added, 2);
    expect(started, ['a.conf', 'b.conf']);
  });

  test('a failed file does not stop the others and is named with its error', () async {
    const error = ProfileFailure.invalidConfig('bad');
    final result = await addProfileFiles(
      [_file('a.conf'), _file('bad.conf'), _file('c.conf')],
      addText: (f) async {
        if (f.name == 'bad.conf') throw error;
      },
      addArchive: (_) async {},
    );
    expect(result.added, 2);
    expect(result.failed.map((f) => f.name), ['bad.conf']);
    expect(result.failed.single.error, error);
  });

  test('a file the user cancelled is neither added nor failed', () async {
    final result = await addProfileFiles(
      [_file('a.ovpn'), _file('b.conf')],
      addText: (f) async {
        if (f.name == 'a.ovpn') throw const ProfileFailure.cancelByUser();
      },
      addArchive: (_) async {},
    );
    expect(result.added, 1);
    expect(result.failed, isEmpty);
  });

  test('zip profile name drops the extension whatever its case', () {
    expect(zipProfileName(_file('configs.Zip')), 'configs');
    expect(isZipProfileFile(_file('x.zip.conf')), isFalse);
  });

  test('a zip without a .zip name is known by its signature', () {
    final zip = (name: 'msf:1234', bytes: Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 0x14]));
    final text = (name: 'msf:1235', bytes: Uint8List.fromList('[Interface]'.codeUnits));
    expect(isZipProfileFile(zip), isTrue);
    expect(isZipProfileFile(text), isFalse);
  });
}
