import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';

const telegram = DesktopAppProgram('Telegram.exe', ProgramKind.name);
const helper = DesktopAppProgram('TelegramWidgetHelper.exe', ProgramKind.name);
const beta = DesktopAppProgram('Telegram Beta.exe', ProgramKind.name);

void main() {
  const listApp = DesktopAppEntry(
    id: 'Telegram',
    name: 'Telegram',
    origin: DesktopAppOrigin.list,
    picked: true,
    tags: ['messenger'],
    programs: [
      DesktopAppProgramEntry(telegram),
      DesktopAppProgramEntry(helper, ticked: false),
      DesktopAppProgramEntry(beta, added: true),
    ],
  );

  test("an app of the list: its own programs, the user's additions and unticks", () {
    final d = DesktopAppDraft.of(listApp);
    expect(d.own, [telegram, helper]);
    expect(d.added, [beta]);
    expect(d.removed, {'TelegramWidgetHelper.exe'});
    expect(d.tagsEditable, isFalse);
    expect(d.canReset, isTrue);
    expect(d.canDelete(beta), isTrue);
    expect(d.canDelete(telegram), isFalse, reason: "the list's programs are unticked, never deleted");
    expect(d.programs.map((p) => (p.program.value, p.added, p.ticked)), [
      ('Telegram.exe', false, true),
      ('TelegramWidgetHelper.exe', false, false),
      ('Telegram Beta.exe', true, true),
    ]);
  });

  test('reset goes back to the list; toggle, add and delete', () {
    var d = DesktopAppDraft.of(listApp).reset();
    expect(d.added, isEmpty);
    expect(d.removed, isEmpty);
    expect(d.canReset, isFalse);
    d = d.toggle('Telegram.exe');
    expect(d.removed, {'Telegram.exe'});
    expect(d.picked, isTrue);
    // adding a program the app already has ticks it again instead of adding it twice
    d = d.add(const [telegram, beta]);
    expect(d.removed, isEmpty);
    expect(d.added, [beta]);
    d = d.delete(beta);
    expect(d.added, isEmpty);
  });

  test("the user's own app: every program is theirs, tags editable, nothing to reset", () {
    final d = DesktopAppDraft.custom('MyGame', const [DesktopAppProgram(r'D:\Games\mygame.exe', ProgramKind.path)]);
    expect(d.isNew, isTrue);
    expect(d.tagsEditable, isTrue);
    expect(d.canReset, isFalse);
    expect(d.programs.single.added, isFalse, reason: 'no "Added" mark on the user\'s own app');
    expect(d.canDelete(d.added.single), isTrue);
    expect(d.toggleTag('gaming').tags, ['gaming']);
    expect(d.toggleTag('gaming').toggleTag('gaming').tags, isEmpty);
    expect(d.toggle(r'D:\Games\mygame.exe').canSave, isFalse, reason: 'nothing ticked: nothing to save');
  });

  test('the boxes show what a pick sends, as in the list', () {
    final unpicked = DesktopAppDraft.of(
      const DesktopAppEntry(
        id: 'Telegram',
        name: 'Telegram',
        origin: DesktopAppOrigin.list,
        programs: [DesktopAppProgramEntry(telegram), DesktopAppProgramEntry(helper)],
      ),
    );
    expect(unpicked.programs.every((p) => !p.ticked), isTrue, reason: 'not picked: nothing is sent');
    // ticking one program of an unpicked app picks it with only that program
    var d = unpicked.toggle('TelegramWidgetHelper.exe');
    expect(d.picked, isTrue);
    expect(d.programs.map((p) => p.ticked), [false, true]);
    // unticking the last ticked program unpicks it
    d = d.toggle('TelegramWidgetHelper.exe');
    expect(d.picked, isFalse);
    expect(d.removed, isEmpty, reason: 'picked again, it is picked whole');
    expect(d.canSave, isTrue, reason: 'an existing app can be saved unpicked');
  });
}
