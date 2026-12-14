import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_backup.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_backup.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';

void main() {
  final backup = DesktopAppBackup(
    picks: const {
      AppProxyMode.exclude: ['Telegram', 'uuid-1'],
      AppProxyMode.include: ['Chrome'],
    },
    custom: [
      CustomAppEntry(
        id: 'uuid-1',
        name: 'MyGame',
        platform: DesktopPlatform.windows,
        programs: const [DesktopAppProgram(r'D:\Games\mygame.exe', ProgramKind.path)],
        tags: const ['gaming'],
        createdAt: DateTime.utc(2026, 12, 8),
      ),
    ],
    edits: [
      AppEditEntry(
        appId: 'Telegram',
        added: const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)],
        removed: const ['TelegramWidgetHelper.exe'],
        editedAt: DateTime.utc(2026, 12, 8),
      ),
    ],
  );

  test('Export then Import gives back the picks, the apps and the edits', () {
    final back = DesktopAppBackup.decode(backup.encode());
    expect(back.picks[AppProxyMode.exclude], ['Telegram', 'uuid-1']);
    expect(back.picks[AppProxyMode.include], ['Chrome']);
    final game = back.custom.single;
    expect((game.id, game.name, game.platform), ('uuid-1', 'MyGame', DesktopPlatform.windows));
    expect(game.programs, const [DesktopAppProgram(r'D:\Games\mygame.exe', ProgramKind.path)]);
    expect(game.tags, ['gaming']);
    final edit = back.edits.single;
    expect(edit.added, const [DesktopAppProgram('Telegram Beta.exe', ProgramKind.name)]);
    expect(edit.removed, ['TelegramWidgetHelper.exe']);
    expect(edit.tags, isNull);
  });

  test("Android's reader takes a desktop file without failing, and finds nothing to pick", () {
    final android = PerAppProxyBackup.fromJson((jsonDecode(backup.encode()) as Map).cast());
    expect(android.include.selected, isEmpty);
    expect(android.exclude.selected, isEmpty);
  });

  test('a file without desktop apps (an Android Export) is refused', () {
    expect(
      () => DesktopAppBackup.decode(jsonEncode(const PerAppProxyBackup().toJson())),
      throwsA(isA<FormatException>()),
    );
    expect(() => DesktopAppBackup.decode('not json'), throwsA(isA<FormatException>()));
  });
}
