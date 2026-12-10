import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';

const list = HiddifyAppList(
  platform: DesktopPlatform.windows,
  version: 1,
  apps: [
    HiddifyApp(
      id: 'Telegram',
      name: 'Telegram',
      tags: ['messenger'],
      processNames: ['Telegram.exe', 'TelegramWidgetHelper.exe'],
    ),
    HiddifyApp(id: 'Discord', name: 'Discord', tags: ['messenger'], processNames: ['Discord.exe']),
    HiddifyApp(id: 'Chrome', name: 'Google Chrome', tags: ['browser'], processNames: ['chrome.exe']),
    HiddifyApp(id: 'Slack', name: 'Slack', tags: ['messenger'], processNames: ['slack.exe']),
  ],
);

DesktopApp scanned(String key, String name, List<String> exes, {List<String> roots = const []}) => DesktopApp(
  keys: [key],
  name: name,
  roots: roots.toSet(),
  exePaths: exes.toSet(),
  matchNames: const {},
  sources: const {DesktopAppSource.startMenu},
  iconSource: exes.first,
);

final installed = [
  // the list's Telegram, found by its program name whatever the case
  scanned(r'folder:c:\users\me\appdata\roaming\telegram desktop', 'Telegram Desktop', [
    r'C:\Users\me\AppData\Roaming\Telegram Desktop\telegram.exe',
  ]),
  scanned(r'folder:c:\program files\google\chrome', 'Google Chrome', [r'C:\Program Files\Google\Chrome\chrome.exe']),
  // not in the list
  scanned(r'folder:c:\program files\notepad++', 'Notepad++', [r'C:\Program Files\Notepad++\notepad++.exe']),
];

final myGame = CustomAppEntry(
  id: 'uuid-1',
  name: 'MyGame',
  platform: DesktopPlatform.windows,
  programs: const [
    DesktopAppProgram(r'D:\Games\MyGame\mygame.exe', ProgramKind.path),
    DesktopAppProgram(r'D:\Games\MyGame\updater.exe', ProgramKind.path),
  ],
  tags: const [],
  createdAt: DateTime.utc(2026, 12, 7),
);

AppEditEntry edit(
  String id, {
  List<DesktopAppProgram> added = const [],
  List<String> removed = const [],
  List<String>? tags,
}) => AppEditEntry(appId: id, added: added, removed: removed, tags: tags, editedAt: DateTime.utc(2026, 12, 7));

DesktopAppCatalog catalog({Map<String, AppEditEntry> edits = const {}, Set<String> running = const {}}) =>
    DesktopAppCatalog(
      platform: DesktopPlatform.windows,
      list: list,
      customApps: [myGame],
      edits: edits,
      installed: installed,
      running: running,
    );

Map<String, DesktopAppEntry> byId(List<DesktopAppEntry> apps) => {for (final a in apps) a.id: a};

void main() {
  test("every app once: the user's, the list's, and installed apps the list lacks", () {
    final apps = byId(catalog().entries(const {}));
    expect(
      apps.keys,
      unorderedEquals(['uuid-1', 'Telegram', 'Discord', 'Chrome', 'Slack', r'folder:c:\program files\notepad++']),
    );
    expect(apps['Telegram']!.installed, isTrue);
    expect(apps['Chrome']!.installed, isTrue);
    expect(apps['Discord']!.installed, isFalse);
    expect(apps['uuid-1']!.origin, DesktopAppOrigin.custom);
    final notepad = apps[r'folder:c:\program files\notepad++']!;
    expect(notepad.origin, DesktopAppOrigin.installed);
    expect(notepad.name, 'Notepad++');
    expect(notepad.programs.map((p) => p.program), [const DesktopAppProgram('notepad++.exe', ProgramKind.name)]);
    expect(notepad.tags, isEmpty);
  });

  test('picked, edited and the box: whole, partly, or not', () {
    final apps = byId(
      catalog(
        edits: {
          'Telegram': edit('Telegram', added: const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)]),
          'uuid-1': edit('uuid-1', removed: [r'D:\Games\MyGame\updater.exe']),
          'Discord': edit('Discord', removed: ['Discord.exe']),
        },
      ).entries({'Telegram', 'uuid-1'}),
    );
    final telegram = apps['Telegram']!;
    expect(telegram.checked, isTrue);
    expect(telegram.edited, isTrue);
    expect(telegram.programs.last.added, isTrue);
    final game = apps['uuid-1']!;
    expect(game.checked, isNull);
    expect(game.edited, isFalse, reason: 'the user made it: never "edited"');
    expect(game.programs.last.ticked, isFalse);
    // an edit survives unpicking
    expect(apps['Discord']!.checked, isFalse);
    expect(apps['Discord']!.edited, isTrue);
  });

  test('running now: by program name, by path, or inside an installed folder', () {
    final apps = byId(
      catalog(
        running: {
          r'C:\Users\me\AppData\Roaming\Telegram Desktop\Telegram.exe',
          r'D:\Games\MyGame\mygame.exe',
          r'C:\Program Files\Notepad++\plugins\helper.exe',
        },
      ).entries(const {}),
    );
    expect(apps['Telegram']!.online, isTrue);
    expect(apps['uuid-1']!.online, isTrue);
    expect(apps[r'folder:c:\program files\notepad++']!.online, isFalse, reason: 'no root given');
    expect(apps['Chrome']!.online, isFalse);
  });

  test("an installed app's own tags, from its edit", () {
    const key = r'folder:c:\program files\notepad++';
    final apps = byId(
      catalog(
        edits: {
          key: edit(key, tags: ['developer']),
        },
      ).entries(const {}),
    );
    expect(apps[key]!.tags, ['developer']);
    expect(apps[key]!.edited, isFalse);
  });

  test("order: picked first; the user's, installed, not installed; edited first, then A to Z", () {
    final apps = sortDesktopApps(
      catalog(
        edits: {
          'Slack': edit('Slack', added: const [DesktopAppProgram('slack-helper.exe', ProgramKind.name)]),
        },
      ).entries({'Discord', 'Chrome'}),
    );
    expect(apps.map((a) => a.name), [
      'Google Chrome', // picked, installed
      'Discord', // picked, not installed
      'MyGame', // the user's
      'Notepad++', // installed (A to Z)
      'Telegram',
      'Slack', // not installed, edited first
    ]);
  });

  test('tag filter, counts and search', () {
    final apps = catalog().entries(const {});
    expect(desktopAppTagCounts(apps), {'messenger': 3, 'browser': 1});
    expect(apps.where(const TaggedApps('browser').matches).map((a) => a.id), ['Chrome']);
    expect(apps.where(const OtherApps().matches).map((a) => a.name), unorderedEquals(['MyGame', 'Notepad++']));
    expect(apps.where(const AllApps().matches), hasLength(apps.length));
    expect(searchDesktopApps(apps, 'TELE').map((a) => a.id), ['Telegram']);
    expect(searchDesktopApps(apps, 'updater').map((a) => a.id), ['uuid-1'], reason: 'programs are searched too');
    expect(searchDesktopApps(apps, 'xyz'), isEmpty);
    expect(searchDesktopApps(apps, '  '), hasLength(apps.length));
  });

  test('programsOf: what a pick sends, for every kind of app', () {
    final c = catalog(
      edits: {
        'uuid-1': edit('uuid-1', removed: [r'D:\Games\MyGame\updater.exe']),
      },
    );
    expect(c.programsOf('Telegram').map((p) => p.value), ['Telegram.exe', 'TelegramWidgetHelper.exe']);
    expect(c.programsOf('uuid-1').map((p) => p.value), [r'D:\Games\MyGame\mygame.exe']);
    expect(c.programsOf(r'folder:c:\program files\notepad++').map((p) => p.value), ['notepad++.exe']);
    expect(c.programsOf('Skype'), isEmpty);
  });

  test('running apps come first in their group, after the edited ones', () {
    final apps = sortDesktopApps(
      catalog(running: {r'C:\Users\me\AppData\Roaming\Telegram Desktop\telegram.exe'}).entries(const {}),
    );
    final installed = [
      for (final a in apps)
        if (a.origin != DesktopAppOrigin.custom && a.installed) a.name,
    ];
    expect(installed, ['Telegram', 'Google Chrome', 'Notepad++']);
  });

  test("an app the user made gets its icon from its program's path, or from a program running under its name", () {
    expect(byId(catalog().entries(const {}))['uuid-1']!.iconSource, r'D:\Games\MyGame\mygame.exe');
    final byName = CustomAppEntry(
      id: 'uuid-2',
      name: 'Chrome',
      platform: DesktopPlatform.windows,
      programs: const [DesktopAppProgram('chrome.exe', ProgramKind.name)],
      tags: const [],
      createdAt: DateTime.utc(2026, 12, 10),
    );
    DesktopAppEntry entry(Set<String> running) => byId(
      DesktopAppCatalog(platform: DesktopPlatform.windows, list: list, customApps: [byName], running: running)
          .entries(const {}),
    )['uuid-2']!;
    expect(entry(const {}).iconSource, isNull);
    const path = r'C:\Program Files\Google\Chrome\Application\chrome.exe';
    expect(entry(const {path}).iconSource, path);
  });

  test('a program inside a macOS app is located at the app', () {
    const chrome = '/Applications/Google Chrome.app';
    expect(DesktopAppCatalog.locationOf('$chrome/Contents/MacOS/Google Chrome'), chrome);
    expect(
      DesktopAppCatalog.locationOf(
        '$chrome/Contents/Frameworks/F.framework/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper',
      ),
      chrome,
    );
    expect(DesktopAppCatalog.locationOf('/usr/local/bin/aria2c'), '/usr/local/bin');
  });
}
