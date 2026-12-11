import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_rules.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';

void main() {
  const list = HiddifyAppList(
    platform: DesktopPlatform.windows,
    version: 1,
    apps: [
      HiddifyApp(id: 'Telegram', name: 'Telegram', processNames: ['Telegram.exe', 'TelegramWidgetHelper.exe']),
      HiddifyApp(id: 'Discord', name: 'Discord', processNames: ['Discord.exe']),
    ],
  );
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
  AppEditEntry edit(String id, {List<DesktopAppProgram> added = const [], List<String> removed = const []}) =>
      AppEditEntry(appId: id, added: added, removed: removed, editedAt: DateTime.utc(2026, 12, 7));

  (DesktopAppCatalog, Set<String>) state({
    Set<String> picked = const {},
    Map<String, AppEditEntry> edits = const {},
    DesktopPlatform platform = DesktopPlatform.windows,
    HiddifyAppList appList = list,
  }) => (
    DesktopAppCatalog(
      platform: platform,
      list: appList,
      edits: edits,
      customApps: [myGame],
      installed: const [
        DesktopApp(
          keys: [r'folder:c:\program files\notepad++'],
          name: 'Notepad++',
          roots: {},
          exePaths: {r'C:\Program Files\Notepad++\notepad++.exe'},
          matchNames: {},
          sources: {DesktopAppSource.startMenu},
          iconSource: null,
        ),
      ],
    ),
    picked,
  );
  List<Rule> build(AppProxyMode? mode, (DesktopAppCatalog, Set<String>) s) => desktopAppRules(mode, s.$1, s.$2);

  test('Include: the picked apps to the proxy, then everything else direct', () {
    final rules = build(AppProxyMode.include, state(picked: {'Telegram'}));
    expect(rules.map((r) => r.outbound), [...List.filled(rules.length - 1, Outbound.proxy), Outbound.direct]);
    expect(rules.first.processNames, isNotEmpty);
    expect(rules.last.portRanges, ['0:65535']);
    // nothing picked: everything direct
    expect(build(AppProxyMode.include, state()).single.portRanges, ['0:65535']);
  });

  test('nothing picked or App-based routing off: no rules', () {
    expect(build(AppProxyMode.exclude, state()), isEmpty);
    expect(build(null, state(picked: {'Telegram'})), isEmpty);
  });

  test('Exclude: names and paths in separate direct rules, first in order', () {
    final rules = build(
      AppProxyMode.exclude,
      state(picked: {'Telegram', 'uuid-1', r'folder:c:\program files\notepad++'}),
    );
    expect(rules, hasLength(2));
    for (final r in rules) {
      expect(r.outbound, Outbound.direct);
      expect(r.enabled, isTrue);
      expect(r.listOrder, 0);
    }
    expect(rules[0].processNames, unorderedEquals(['Telegram.exe', 'TelegramWidgetHelper.exe', 'notepad++.exe']));
    expect(rules[0].processPaths, isEmpty);
    expect(rules[1].processPaths, [r'D:\Games\MyGame\mygame.exe', r'D:\Games\MyGame\updater.exe']);
    expect(rules[1].processNames, isEmpty);
  });

  test("the user's edits: added programs in, unticked ones out, for any kind of app", () {
    final rules = build(
      AppProxyMode.exclude,
      state(
        picked: {'Telegram', 'uuid-1'},
        edits: {
          'Telegram': edit(
            'Telegram',
            added: const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)],
            removed: ['TelegramWidgetHelper.exe'],
          ),
          'uuid-1': edit('uuid-1', removed: [r'D:\Games\MyGame\updater.exe']),
        },
      ),
    );
    expect(rules[0].processNames, ['Telegram.exe', 'Telegram Beta.exe']);
    expect(rules[1].processPaths, [r'D:\Games\MyGame\mygame.exe']);
  });

  test('an edit of an unpicked app adds nothing', () {
    final rules = build(
      AppProxyMode.exclude,
      state(
        picked: {'Discord'},
        edits: {
          'Telegram': edit('Telegram', added: const [DesktopAppProgram('x.exe', ProgramKind.name)]),
        },
      ),
    );
    expect(rules.single.processNames, ['Discord.exe']);
  });

  test('a picked id that is nowhere (gone from list, custom app and scan) adds nothing', () {
    expect(build(AppProxyMode.exclude, state(picked: {'Skype'})), isEmpty);
  });

  test('Linux: Flatpak ids in their own rule', () {
    const linux = HiddifyAppList(
      platform: DesktopPlatform.linux,
      version: 1,
      apps: [
        HiddifyApp(
          id: 'Telegram',
          name: 'Telegram',
          processNames: ['telegram-desktop'],
          flatpakIds: ['org.telegram.desktop'],
        ),
      ],
    );
    final rules = build(
      AppProxyMode.exclude,
      state(picked: {'Telegram'}, platform: DesktopPlatform.linux, appList: linux),
    );
    expect(rules, hasLength(2));
    expect(rules[0].processNames, ['telegram-desktop']);
    expect(rules[1].packageNames, ['org.telegram.desktop']);
  });

  test("iOS: a picked app's sites and IP ranges, and the ones the user added, one rule per kind", () {
    final ios = HiddifyAppList.parse(
      '{"format":1,"platform":"ios","version":1,"apps":[{"id":"telegram","name":"Telegram",'
      '"domains":["t.me"],"domainSuffixes":["telegram.org"],"ipCidrs":["149.154.160.0/20"]}]}',
      DesktopPlatform.ios,
    );
    final rules = build(
      AppProxyMode.exclude,
      state(
        picked: {'telegram'},
        platform: DesktopPlatform.ios,
        appList: ios,
        edits: {
          'telegram': edit('telegram', added: const [DesktopAppProgram('web.telegram.org', ProgramKind.domainSuffix)]),
        },
      ),
    );
    expect(
      [for (final r in rules) r.name],
      ['App-based routing: domain', 'App-based routing: domainSuffix', 'App-based routing: ipCidr'],
    );
    expect(rules[0].domains, ['t.me']);
    expect(rules[1].domainSuffixes, ['telegram.org', 'web.telegram.org']);
    expect(rules[2].ipCidrs, ['149.154.160.0/20']);
    expect(rules.every((r) => r.outbound == Outbound.direct), isTrue);
  });
}
