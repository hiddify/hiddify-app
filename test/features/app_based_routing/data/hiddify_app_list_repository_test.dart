import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/data/hiddify_app_list_repository.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

String list(int version, List<Map<String, dynamic>> apps, {String platform = 'windows', int format = 1}) =>
    jsonEncode({'format': format, 'platform': platform, 'version': version, 'apps': apps});

Map<String, dynamic> app(String id, {List<String> windows = const [], List<String> tags = const ['messenger']}) => {
  'id': id,
  'name': id[0].toUpperCase() + id.substring(1),
  'tags': tags,
  'icon': '',
  'processNames': windows,
};

void main() {
  late Db db;
  late DesktopAppDataSource dao;
  late Directory dir;
  late String bundled;
  late String published;
  var downloads = 0;

  HiddifyAppListRepository repo() => HiddifyAppListRepositoryImpl(
    loadBundled: () async => bundled,
    cacheFile: File('${dir.path}/app_list.json'),
    download: () async {
      downloads++;
      return published;
    },
    dataSource: dao,
    platform: DesktopPlatform.windows,
    now: () => DateTime.utc(2026, 12, 7),
  );

  setUp(() {
    db = Db(NativeDatabase.memory());
    dao = DesktopAppDao(db);
    dir = Directory.systemTemp.createTempSync('app_list_test');
    bundled = list(100, [
      app('telegram', windows: ['Telegram.exe']),
      app('skype', windows: ['Skype.exe', 'SkypeApp.exe'], tags: ['conferencing']),
    ]);
    published = bundled;
    downloads = 0;
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<Set<String>> picks() async => {for (final p in await dao.watchPicks(AppProxyMode.exclude).first) p.appId};

  group('parse', () {
    test('each bundled list parses for its platform', () {
      for (final p in DesktopPlatform.values) {
        final l = HiddifyAppList.parse(File('assets/app_list/${p.name}.json').readAsStringSync(), p);
        expect(l.apps, isNotEmpty, reason: p.name);
      }
    });

    test('reads ids, names, tags and the platform fields', () {
      final l = HiddifyAppList.parse(
        list(7, [
          {
            'id': 'Cafe Bazaar',
            'name': 'Bazaar',
            'tags': ['app-store', 'region:ir'],
            'icon': 'PHN2Zz4=',
            'processNames': ['Bazaar'],
            'bundleIds': ['com.farsitel.bazaar'],
          },
        ], platform: 'macos'),
        DesktopPlatform.macos,
      );
      final a = l.apps.single;
      expect(l.version, 7);
      expect(a.id, 'Cafe Bazaar');
      expect(a.name, 'Bazaar');
      expect(a.tags, ['app-store', 'region:ir']);
      expect(a.bundleIds, ['com.farsitel.bazaar']);
      expect(a.programs, const [DesktopAppProgram('Bazaar', ProgramKind.name)]);
    });

    test('a broken, foreign or newer-format file is refused', () {
      const win = DesktopPlatform.windows;
      expect(() => HiddifyAppList.parse('<html>', win), throwsFormatException);
      expect(() => HiddifyAppList.parse('{"apps": []}', win), throwsFormatException);
      expect(() => HiddifyAppList.parse(list(1, [], platform: 'macos'), win), throwsFormatException);
      expect(() => HiddifyAppList.parse(list(1, [], format: 2), win), throwsFormatException);
      expect(() => HiddifyAppList.parse(list(1, [app('a'), app('a')]), win), throwsFormatException);
      expect(
        () => HiddifyAppList.parse(
          list(1, [
            {'name': 'No id'},
          ]),
          win,
        ),
        throwsFormatException,
      );
    });
  });

  group('the copy in use', () {
    test('the bundled list on first start, then the cache', () async {
      expect((await repo().current()).version, 100);
      bundled = list(50, []);
      expect((await repo().current()).version, 100, reason: 'an older bundled list never replaces the cache');
    });

    test('a broken cache falls back to the bundled list', () async {
      File('${dir.path}/app_list.json').writeAsStringSync('{broken');
      expect((await repo().current()).version, 100);
    });

    test('a newer download replaces the cache; an older or equal one does not', () async {
      await repo().current();
      published = list(100, []);
      expect(await repo().refresh(), isNull);
      published = list(101, [
        app('telegram', windows: ['Telegram.exe']),
      ]);
      expect((await repo().refresh())?.version, 101);
      expect((await repo().current()).version, 101);
      expect(downloads, 2);
    });

    test('a broken download leaves the copy in use', () async {
      await repo().current();
      published = 'not json';
      await expectLater(repo().refresh(), throwsFormatException);
      expect((await repo().current()).version, 100);
    });
  });

  group('merging a newer list', () {
    test('a picked app the list dropped becomes a custom app and stays picked', () async {
      await repo().current();
      await dao.setPicked(AppProxyMode.exclude, ['skype', 'telegram'], picked: true);
      await dao.saveEdit('skype', removed: ['SkypeApp.exe']);
      published = list(101, [
        app('telegram', windows: ['Telegram.exe']),
      ]);
      await repo().refresh();

      final custom = (await dao.watchCustomApps(DesktopPlatform.windows).first).single;
      expect(custom.name, 'Skype');
      expect(custom.programs, const [DesktopAppProgram('Skype.exe', ProgramKind.name)]);
      expect(custom.tags, ['conferencing']);
      expect(await picks(), {'telegram', custom.id});
      expect(await dao.watchEdits().first, isEmpty);
    });

    test('an app nobody picked or edited just goes', () async {
      await repo().current();
      published = list(101, [
        app('telegram', windows: ['Telegram.exe']),
      ]);
      await repo().refresh();
      expect(await dao.watchCustomApps(DesktopPlatform.windows).first, isEmpty);
    });

    test('an edit the list absorbed is dropped, in any case on Windows', () async {
      await repo().current();
      await dao.saveEdit(
        'telegram',
        added: const [
          DesktopAppProgram('telegram beta.exe', ProgramKind.name),
          DesktopAppProgram(r'D:\Tools\tg.exe', ProgramKind.path),
        ],
        removed: ['Telegram.exe'],
      );
      published = list(101, [
        app('telegram', windows: ['TelegramDesktop.exe', 'Telegram Beta.exe']),
      ]);
      await repo().refresh();
      final edit = (await dao.watchEdits().first).single;
      expect(edit.added, const [DesktopAppProgram(r'D:\Tools\tg.exe', ProgramKind.path)]);
      expect(edit.removed, isEmpty, reason: 'Telegram.exe is no longer in the list, so removing it means nothing');
    });

    test('an edit the list fully absorbed is deleted', () async {
      await repo().current();
      await dao.saveEdit('telegram', added: const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)]);
      published = list(101, [
        app('telegram', windows: ['Telegram.exe', 'Telegram Beta.exe']),
      ]);
      await repo().refresh();
      expect(await dao.watchEdits().first, isEmpty);
    });

    test('a newer bundled list after an app update is merged the same way', () async {
      await repo().current();
      await dao.setPicked(AppProxyMode.exclude, ['skype'], picked: true);
      bundled = list(102, [
        app('telegram', windows: ['Telegram.exe']),
      ]);
      expect((await repo().current()).version, 102);
      expect((await dao.watchCustomApps(DesktopPlatform.windows).first).single.name, 'Skype');
    });
  });
}
