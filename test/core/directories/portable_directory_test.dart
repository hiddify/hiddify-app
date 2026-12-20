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

  test("the new zip over an older one moves aside the older zip's Flutter data folder", () {
    // the older zip's top folder: the Release tree, with Flutter's own data folder
    File(path('data/flutter_assets/AssetManifest.bin')).createSync(recursive: true);
    File(path('hiddify_portable_data/db.sqlite'))
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    Directory(path('app')).createSync();

    expect(AppDirectories.portableDataPath(path('app')), path('data'));
    expect(File(path('data/db.sqlite')).readAsStringSync(), 'x');
    expect(Directory(path('data/flutter_assets')).existsSync(), isFalse);
    expect(Directory(path('hiddify_portable_data')).existsSync(), isFalse);
    final aside = root.listSync().where((e) => p.basename(e.path).startsWith('data.old-app-')).toList();
    expect(aside, hasLength(1));
    expect(Directory(p.join(aside.single.path, 'flutter_assets')).existsSync(), isTrue);
  });

  test("the older zip's Flutter data folder is never used as the data folder", () {
    File(path('data/flutter_assets/AssetManifest.bin')).createSync(recursive: true);
    Directory(path('app')).createSync();

    expect(AppDirectories.portableDataPath(path('app')), path('data'));
    expect(Directory(path('data')).existsSync(), isFalse);
  });

  test('an older zip kept in a folder named "app" keeps its folder next to it', () {
    File(path('App/hiddify_portable_data/db.sqlite')).createSync(recursive: true);

    expect(AppDirectories.portableDataPath(path('App')), path('App/hiddify_portable_data'));
    expect(Directory(path('data')).existsSync(), isFalse);
  });

  test('an existing data folder wins over an older one', () {
    Directory(path('data')).createSync();
    Directory(path('hiddify_portable_data')).createSync();

    expect(AppDirectories.portableDataPath(path('app')), path('data'));
    expect(Directory(path('hiddify_portable_data')).existsSync(), isTrue);
  });
}
