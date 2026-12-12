import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

void main() {
  late Db db;
  late DesktopAppDataSource dao;

  setUp(() {
    db = Db(NativeDatabase.memory());
    dao = DesktopAppDao(db);
  });
  tearDown(() => db.close());

  Future<Set<String>> picks(AppProxyMode mode) async => {for (final p in await dao.watchPicks(mode).first) p.appId};

  CustomAppEntry myGame({List<DesktopAppProgram>? programs}) => CustomAppEntry(
    id: '7f3c-uuid',
    name: 'MyGame',
    platform: DesktopPlatform.windows,
    programs:
        programs ??
        const [
          DesktopAppProgram(r'D:\Games\MyGame\mygame.exe', ProgramKind.path),
          DesktopAppProgram('launcher.exe', ProgramKind.name),
        ],
    tags: const ['gaming'],
    createdAt: DateTime.utc(2026, 12, 7),
  );

  group('picks', () {
    test('each mode keeps its own list', () async {
      await dao.setPicked(AppProxyMode.exclude, ['telegram', 'bale'], picked: true);
      await dao.setPicked(AppProxyMode.include, ['chrome'], picked: true);
      expect(await picks(AppProxyMode.exclude), {'telegram', 'bale'});
      expect(await picks(AppProxyMode.include), {'chrome'});

      await dao.setPicked(AppProxyMode.exclude, ['bale'], picked: false);
      expect(await picks(AppProxyMode.exclude), {'telegram'});
      expect(await picks(AppProxyMode.include), {'chrome'});
    });

    test('picking again keeps the first time', () async {
      await dao.setPicked(AppProxyMode.exclude, ['telegram'], picked: true);
      final first = (await dao.watchPicks(AppProxyMode.exclude).first).single.pickedAt;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await dao.setPicked(AppProxyMode.exclude, ['telegram'], picked: true);
      expect((await dao.watchPicks(AppProxyMode.exclude).first).single.pickedAt, first);
    });

    test('clearing one mode leaves the other and the edits', () async {
      await dao.setPicked(AppProxyMode.exclude, ['telegram'], picked: true);
      await dao.setPicked(AppProxyMode.include, ['chrome'], picked: true);
      await dao.saveEdit('telegram', removed: ['TelegramWidgetHelper.exe']);
      expect(await dao.clearPicks(AppProxyMode.exclude), 1);
      expect(await picks(AppProxyMode.exclude), isEmpty);
      expect(await picks(AppProxyMode.include), {'chrome'});
      expect(await dao.watchEdits().first, hasLength(1));
    });
  });

  group('edits', () {
    test('kept when the app is unticked, and the same in both modes', () async {
      await dao.setPicked(AppProxyMode.exclude, ['telegram'], picked: true);
      await dao.saveEdit(
        'telegram',
        added: const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)],
        removed: ['TelegramWidgetHelper.exe'],
      );
      await dao.setPicked(AppProxyMode.exclude, ['telegram'], picked: false);
      final edit = (await dao.watchEdits().first).single;
      expect(edit.appId, 'telegram');
      expect(edit.added, const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)]);
      expect(edit.removed, ['TelegramWidgetHelper.exe']);
      expect(edit.tags, isNull);
    });

    test('an edit with nothing left is deleted', () async {
      await dao.saveEdit('telegram', removed: ['TelegramWidgetHelper.exe']);
      await dao.saveEdit('telegram');
      expect(await dao.watchEdits().first, isEmpty);
    });

    test('tags alone keep the row: an installed app the list lacks', () async {
      await dao.saveEdit(r'folder:c:\program files\notepad++', tags: ['developer']);
      expect((await dao.watchEdits().first).single.tags, ['developer']);
    });

    test('duplicates are stored once', () async {
      await dao.saveEdit(
        'telegram',
        added: const [
          DesktopAppProgram('Telegram Beta.exe', ProgramKind.name),
          DesktopAppProgram('Telegram Beta.exe', ProgramKind.name),
        ],
        removed: ['a.exe', 'a.exe'],
      );
      final edit = (await dao.watchEdits().first).single;
      expect(edit.added, hasLength(1));
      expect(edit.removed, ['a.exe']);
    });

    test('Reset drops the edit', () async {
      await dao.saveEdit('telegram', removed: ['TelegramWidgetHelper.exe']);
      expect(await dao.resetEdit('telegram'), 1);
      expect(await dao.watchEdits().first, isEmpty);
    });
  });

  group('custom apps', () {
    test('programs keep their kind and the value as found', () async {
      await dao.saveCustomApp(myGame());
      final app = (await dao.watchCustomApps(DesktopPlatform.windows).first).single;
      expect(app.programs, const [
        DesktopAppProgram(r'D:\Games\MyGame\mygame.exe', ProgramKind.path),
        DesktopAppProgram('launcher.exe', ProgramKind.name),
      ]);
      expect(app.tags, ['gaming']);
    });

    test("only this platform's custom apps are listed", () async {
      await dao.saveCustomApp(myGame());
      expect(await dao.watchCustomApps(DesktopPlatform.macos).first, isEmpty);
    });

    test('deleting one drops its picks in both modes', () async {
      await dao.saveCustomApp(myGame());
      await dao.setPicked(AppProxyMode.exclude, ['7f3c-uuid', 'telegram'], picked: true);
      await dao.setPicked(AppProxyMode.include, ['7f3c-uuid'], picked: true);
      await dao.deleteCustomApp('7f3c-uuid');
      expect(await dao.watchCustomApps(DesktopPlatform.windows).first, isEmpty);
      expect(await picks(AppProxyMode.exclude), {'telegram'});
      expect(await picks(AppProxyMode.include), isEmpty);
    });
  });

  group('ids that change', () {
    test('an installed app the list now covers moves to the list id', () async {
      const scanKey = r'folder:c:\users\me\appdata\local\bale';
      await dao.setPicked(AppProxyMode.exclude, [scanKey], picked: true);
      await dao.saveEdit(scanKey, tags: ['messenger']);
      await dao.moveApp(scanKey, 'bale');
      expect(await picks(AppProxyMode.exclude), {'bale'});
      expect((await dao.watchEdits().first).single.appId, 'bale');
    });

    test("the target's own pick and edit win", () async {
      await dao.setPicked(AppProxyMode.exclude, ['old', 'new'], picked: true);
      await dao.saveEdit('old', removed: ['x.exe']);
      await dao.saveEdit('new', removed: ['y.exe']);
      await dao.moveApp('old', 'new');
      expect(await picks(AppProxyMode.exclude), {'new'});
      expect((await dao.watchEdits().first).single.removed, ['y.exe']);
    });

    test('an app the list dropped becomes a custom app with its edit folded in', () async {
      await dao.setPicked(AppProxyMode.exclude, ['skype'], picked: true);
      await dao.saveEdit(
        'skype',
        added: const [DesktopAppProgram('SkypeBridge.exe', ProgramKind.name)],
        removed: ['SkypeApp.exe'],
      );
      await dao.adoptAsCustomApp(
        listId: 'skype',
        app: CustomAppEntry(
          id: 'new-uuid',
          name: 'Skype',
          platform: DesktopPlatform.windows,
          programs: const [
            DesktopAppProgram('Skype.exe', ProgramKind.name),
            DesktopAppProgram('SkypeApp.exe', ProgramKind.name),
          ],
          tags: const ['conferencing'],
          createdAt: DateTime.utc(2026, 12, 7),
        ),
      );
      final app = (await dao.watchCustomApps(DesktopPlatform.windows).first).single;
      expect(app.programs, const [
        DesktopAppProgram('Skype.exe', ProgramKind.name),
        DesktopAppProgram('SkypeBridge.exe', ProgramKind.name),
      ]);
      expect(await picks(AppProxyMode.exclude), {'new-uuid'});
      expect(await dao.watchEdits().first, isEmpty);
    });
  });
}
