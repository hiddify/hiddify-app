import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/file_preferences_store.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

void main() {
  late Directory root;
  late Directory data;
  late File installed;

  setUp(() {
    root = Directory.systemTemp.createTempSync('prefs');
    data = Directory(p.join(root.path, 'data'))..createSync();
    installed = File(p.join(root.path, 'AppData', 'shared_preferences.json'))..createSync(recursive: true);
  });
  tearDown(() => root.deleteSync(recursive: true));

  Map<String, dynamic> readJson(File f) => jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  File dataFile() => File(p.join(data.path, FilePreferencesStore.fileName));

  Future<SharedPreferences> open() {
    SharedPreferencesStorePlatform.instance = FilePreferencesStore.open(
      data,
      migrateFrom: installed,
      migratePrefix: 'portable.',
    );
    SharedPreferences.resetStatic();
    SharedPreferences.setPrefix('portable.');
    return SharedPreferences.getInstance();
  }

  test('only a settings file that can not be read is put aside, and kept', () {
    installed.writeAsStringSync('{"flutter.theme": "dark"}');
    FilePreferencesStore.putAsideBroken(installed);
    expect(readJson(installed), {'flutter.theme': 'dark'});
    installed.writeAsStringSync('{"flutter.theme": "da');
    FilePreferencesStore.putAsideBroken(installed);
    expect(installed.existsSync(), isFalse);
    expect(File('${installed.path}.corrupt').readAsStringSync(), '{"flutter.theme": "da');
  });

  test('settings are written to the data folder and read back after a restart', () async {
    installed.deleteSync();
    final prefs = await open();
    await prefs.setString('theme', 'dark');
    await prefs.setStringList('list', ['a', 'b']);
    await prefs.setInt('n', 3);
    await prefs.remove('n');

    expect(installed.existsSync(), isFalse);
    expect(readJson(dataFile()), {
      'portable.theme': 'dark',
      'portable.list': ['a', 'b'],
    });

    final again = await open();
    expect(again.getString('theme'), 'dark');
    expect(again.getStringList('list'), ['a', 'b']);
  });

  test("the portable keys move out of the installed build's file, its own keys stay", () async {
    installed.writeAsStringSync(jsonEncode({'portable.theme': 'dark', 'flutter.theme': 'light'}));
    final prefs = await open();

    expect(prefs.getString('theme'), 'dark');
    expect(readJson(installed), {'flutter.theme': 'light'});
    expect(readJson(dataFile()), {'portable.theme': 'dark'});
  });

  test('a file left with only portable keys is deleted', () async {
    installed.writeAsStringSync(jsonEncode({'portable.theme': 'dark'}));
    await open();
    expect(installed.existsSync(), isFalse);
  });

  test('nothing moves once the data folder has its own file', () async {
    dataFile().writeAsStringSync(jsonEncode({'portable.theme': 'blue'}));
    installed.writeAsStringSync(jsonEncode({'portable.theme': 'dark'}));
    final prefs = await open();

    expect(prefs.getString('theme'), 'blue');
    expect(readJson(installed), {'portable.theme': 'dark'});
  });

  test('a damaged file is kept aside and the app starts with defaults', () async {
    dataFile().writeAsStringSync('{not json');
    final prefs = await open();

    expect(prefs.getKeys(), isEmpty);
    expect(File('${dataFile().path}.corrupt').readAsStringSync(), '{not json');
  });

  test('a file whose bytes are not UTF-8 is kept aside too, and the app starts', () async {
    final damaged = [0x7b, 0xff, 0xfe, 0x7d]; // `{`, two bytes that are not UTF-8, `}`
    dataFile().writeAsBytesSync(damaged);
    final prefs = await open();

    expect(prefs.getKeys(), isEmpty);
    expect(File('${dataFile().path}.corrupt').readAsBytesSync(), damaged);
  });
}
