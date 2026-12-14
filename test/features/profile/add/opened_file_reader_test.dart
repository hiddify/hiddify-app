import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/add/opened_file_reader.dart';

void main() {
  final conf = Uint8List.fromList('[Interface]'.codeUnits);

  test('reads Android items by their bytes and Windows items by their path', () async {
    final read = <String>[];
    final files = await openedFilesFrom(
      [
        {'name': 'a.ovpn', 'bytes': conf},
        {'path': r'C:\Users\u\Downloads\wg0.conf'},
      ],
      readFile: (path) async {
        read.add(path);
        return conf;
      },
    );
    expect(files.map((f) => f.name), ['a.ovpn', 'wg0.conf']);
    expect(read, [r'C:\Users\u\Downloads\wg0.conf']);
  });

  test('leaves out files that are empty, unreadable, too big or not files', () async {
    final files = await openedFilesFrom([
      {'name': 'empty.conf', 'bytes': Uint8List(0)},
      {'name': 'big.zip', 'bytes': Uint8List(maxOpenedFileBytes + 1)},
      {'path': '/gone.ovpn'},
      'not a map',
      {'name': 'ok.conf', 'bytes': conf},
    ], readFile: (_) async => null);
    expect(files.map((f) => f.name), ['ok.conf']);
  });

  test('anything but a list is no files', () async {
    expect(await openedFilesFrom(null), isEmpty);
    expect(await openedFilesFrom({'path': 'x'}), isEmpty);
  });

  test('reads a file by its path, and not one over the limit', () async {
    final dir = await Directory.systemTemp.createTemp('opened_files_test');
    addTearDown(() => dir.delete(recursive: true));
    final small = File('${dir.path}/a.conf')..writeAsBytesSync(conf);
    final big = File('${dir.path}/b.zip')..writeAsBytesSync(Uint8List(maxOpenedFileBytes + 1));
    expect(await readOpenedFile(small.path), conf);
    expect(await readOpenedFile(big.path), isNull);
    expect(await readOpenedFile('${dir.path}/missing.ovpn'), isNull);
  });
}
