import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_contribution.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';

void main() {
  const myGame = DesktopAppEntry(
    id: 'uuid-1',
    name: 'MyGame',
    origin: DesktopAppOrigin.custom,
    tags: ['gaming'],
    programs: [
      DesktopAppProgramEntry(DesktopAppProgram(r'D:\Users\Ali\Games\mygame.exe', ProgramKind.path)),
      DesktopAppProgramEntry(DesktopAppProgram(r'D:\Users\Ali\Games\updater.exe', ProgramKind.path), ticked: false),
    ],
  );
  const notepad = DesktopAppEntry(
    id: r'folder:c:\program files\notepad++',
    name: 'Notepad++',
    origin: DesktopAppOrigin.installed,
    picked: true,
    programs: [DesktopAppProgramEntry(DesktopAppProgram('notepad++.exe', ProgramKind.name))],
  );
  const winrar = DesktopAppEntry(
    id: r'folder:c:\program files\winrar',
    name: 'WinRAR',
    origin: DesktopAppOrigin.installed,
    programs: [DesktopAppProgramEntry(DesktopAppProgram('WinRAR.exe', ProgramKind.name))],
  );
  const telegram = DesktopAppEntry(
    id: 'Telegram',
    name: 'Telegram',
    origin: DesktopAppOrigin.list,
    edited: true,
    programs: [
      DesktopAppProgramEntry(DesktopAppProgram('Telegram.exe', ProgramKind.name)),
      DesktopAppProgramEntry(DesktopAppProgram('TelegramWidgetHelper.exe', ProgramKind.name), ticked: false),
      DesktopAppProgramEntry(DesktopAppProgram('Telegram Beta.exe', ProgramKind.name), added: true),
    ],
  );
  const chrome = DesktopAppEntry(id: 'Chrome', name: 'Google Chrome', origin: DesktopAppOrigin.list);
  final c = DesktopAppContribution.of(DesktopPlatform.windows, const [myGame, notepad, winrar, telegram, chrome]);

  test('new apps, edited ones, and what starts ticked', () {
    expect(c.newApps.map((a) => a.name), ['MyGame', 'Notepad++', 'WinRAR']);
    expect(c.edited.map((a) => a.name), ['Telegram']);
    expect(c.tickedAtFirst(winrar), isFalse, reason: 'an installed app nobody picked is offered unticked');
    expect(c.count, 3);
  });

  test('the issue carries program file names only, never a folder', () {
    final body = c.issueBody({'uuid-1', 'Telegram'});
    expect(body, contains('"mygame.exe"'));
    expect(body, isNot(contains('updater.exe')), reason: 'unticked programs stay out');
    expect(body, isNot(contains('Ali')), reason: 'folders hold the user\u2019s names');
    expect(body, contains('"added": [\n        "Telegram Beta.exe"'));
    expect(body, contains('"removed": [\n        "TelegramWidgetHelper.exe"'));
    expect(body, isNot(contains('Notepad')), reason: 'unticked apps stay out');
    final url = c.issueUrl({'uuid-1', 'Telegram'});
    expect(url.host, 'github.com');
    expect(url.path, '/hiddify/app-geo/issues/new');
    expect(url.queryParameters['title'], 'windows | 2 apps');
  });

  test('a list too long for a link goes through the clipboard', () {
    expect(c.fitsUrl({'uuid-1', 'Telegram'}), isTrue);
    final many = DesktopAppContribution.of(DesktopPlatform.windows, [
      for (var i = 0; i < 400; i++)
        DesktopAppEntry(
          id: 'app$i',
          name: 'Application number $i',
          origin: DesktopAppOrigin.custom,
          programs: [DesktopAppProgramEntry(DesktopAppProgram('application-number-$i.exe', ProgramKind.name))],
        ),
    ]);
    final all = {for (var i = 0; i < 400; i++) 'app$i'};
    expect(many.fitsUrl(all), isFalse);
    final short = many.issueUrl(all, pasteBody: true);
    expect(short.toString().length, lessThan(DesktopAppContribution.maxUrlLength));
    expect(short.queryParameters['body'], contains('clipboard'));
    expect(short.queryParameters['title'], 'windows | 400 apps');
  });
}
