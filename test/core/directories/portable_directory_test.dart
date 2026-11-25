import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('portable'));
  tearDown(() => root.deleteSync(recursive: true));

  String path(String rel) => p.join(root.path, rel);

  test('the app folder layout keeps the data beside the app folder', () {
    Directory(path('app')).createSync();
    expect(AppDirectories.portableDataPath(path('app')), path('data'));
  });

  test('an older zip with the executable at the top keeps its folder next to it', () {
    expect(AppDirectories.portableDataPath(root.path), path('hiddify_portable_data'));
  });

  test('the new zip unpacked over an older one takes over its data', () {
    File(path('hiddify_portable_data/db.sqlite'))
      ..createSync(recursive: true)
      ..writeAsStringSync('x');

    expect(AppDirectories.portableDataPath(path('app')), path('data'));
    expect(File(path('data/db.sqlite')).readAsStringSync(), 'x');
    expect(Directory(path('hiddify_portable_data')).existsSync(), isFalse);
  });

  test('an existing data folder wins over an older one', () {
    Directory(path('data')).createSync();
    Directory(path('hiddify_portable_data')).createSync();

    expect(AppDirectories.portableDataPath(path('app')), path('data'));
    expect(Directory(path('hiddify_portable_data')).existsSync(), isTrue);
  });
}
