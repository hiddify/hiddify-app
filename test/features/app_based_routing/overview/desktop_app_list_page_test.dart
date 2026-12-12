import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_list_page.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_sheet.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  ],
);

DesktopApp scanned(String key, String name, String exe) => DesktopApp(
  keys: [key],
  name: name,
  roots: const {},
  exePaths: {exe},
  matchNames: const {},
  sources: const {DesktopAppSource.startMenu},
  iconSource: null,
);

void main() {
  late Db db;
  late DesktopAppDataSource source;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = Db(NativeDatabase.memory());
    source = DesktopAppDao(db);
    container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        hiddifyAppListProvider.overrideWith((ref) => Future.value(list)),
        installedDesktopAppsProvider.overrideWith(
          (ref) => Future.value([
            scanned(
              r'folder:c:\program files\google\chrome',
              'Google Chrome',
              r'C:\Program Files\Google\Chrome\chrome.exe',
            ),
            scanned(r'folder:c:\program files\notepad++', 'Notepad++', r'C:\Program Files\Notepad++\notepad++.exe'),
          ]),
        ),
        runningDesktopProgramsProvider.overrideWith(
          (ref) => Stream.value({r'C:\Program Files\Google\Chrome\chrome.exe'}),
        ),
        desktopAppDataSourceProvider.overrideWithValue(source),
      ],
    );
    await container.read(sharedPreferencesProvider.future);
    await container.read(translationsProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(navigatorKey: rootNavKey, home: const DesktopAppListPage()),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  List<String> names(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
      if (tile.title case Row(children: [Flexible(child: Text(:final data?)), ...])) data,
  ];

  Checkbox boxOf(WidgetTester tester, String name) => tester.widget<Checkbox>(
    find.descendant(of: find.widgetWithText(ListTile, name), matching: find.byType(Checkbox)).first,
  );

  testWidgets('every app once, picked first, with its badges', (tester) async {
    await tester.runAsync(() => source.setPicked(AppProxyMode.exclude, ['Discord'], picked: true));
    await pumpPage(tester);
    // picked; then installed (A to Z); then not installed
    expect(names(tester), ['Discord', 'Google Chrome', 'Notepad++', 'Telegram']);
    expect(boxOf(tester, 'Discord').value, isTrue);
    expect(find.byIcon(Icons.download_rounded), findsNWidgets(2), reason: 'Discord and Telegram are not installed');
    expect(find.text('Telegram.exe +1'), findsOneWidget);
  });

  testWidgets('a pick keeps the row where it is until the page opens again', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Telegram'), matching: find.byType(Checkbox)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(names(tester).last, 'Telegram');
    expect(boxOf(tester, 'Telegram').value, isTrue);
    expect(await tester.runAsync(() => source.watchPicks(AppProxyMode.exclude).first), hasLength(1));
  });

  testWidgets('an opened row lists its programs; unticking one leaves the app partly picked', (tester) async {
    await tester.runAsync(() => source.setPicked(AppProxyMode.exclude, ['Telegram'], picked: true));
    await pumpPage(tester);
    await tester.tap(find.text('Telegram.exe +1'));
    await tester.pumpAndSettle();
    expect(find.text('Helpers'), findsOneWidget);
    expect(find.text('TelegramWidgetHelper.exe'), findsOneWidget);
    expect(find.text('Any folder'), findsNothing); // names match in any folder: no line for it
    final helperBox = find.descendant(
      of: find.ancestor(of: find.text('TelegramWidgetHelper.exe'), matching: find.byType(Row)).at(1),
      matching: find.byType(Checkbox),
    );
    await tester.tap(helperBox);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(boxOf(tester, 'Telegram').value, isNull);
    expect(find.text('· edited'), findsOneWidget);
  });

  testWidgets('the tag filter: one tag, or the apps with none', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('All apps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browsers'));
    await tester.pumpAndSettle();
    expect(names(tester), ['Google Chrome']);
    await tester.tap(find.text('Browsers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other apps'));
    await tester.pumpAndSettle();
    expect(names(tester), ['Notepad++']);
  });

  testWidgets('a search with no results says so', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'tele');
    await tester.pumpAndSettle();
    expect(names(tester), ['Telegram']);
    await tester.enterText(find.byType(TextFormField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('No apps match “xyz”'), findsOneWidget);
  });

  testWidgets('Ctrl+F opens the search and Esc closes it', (tester) async {
    await pumpPage(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
  });

  test("a letter circle's color comes from the name alone, the same every time", () {
    expect(DesktopAppAvatar.letterColor('Notepad++'), DesktopAppAvatar.letterColor('Notepad++'));
    final colors = {
      for (final n in ['Notepad++', 'MyGame', 'WinRAR', 'OldTool', 'node', 'Bale', 'Signal'])
        DesktopAppAvatar.letterColor(n),
    };
    expect(colors.length, greaterThan(2), reason: 'names spread over the colors');
  });

  testWidgets('not installed: full color with a badge; no icon: a letter circle', (tester) async {
    await pumpPage(tester);
    expect(find.byType(Opacity), findsNothing);
    final notepad = find.descendant(of: find.widgetWithText(ListTile, 'Notepad++'), matching: find.text('N'));
    expect(notepad, findsOneWidget);
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  Finder sheet() => find.byType(DesktopAppSheet);

  testWidgets("a row opens its sheet; unticking a program there edits the app at once", (tester) async {
    await tester.runAsync(() => source.setPicked(AppProxyMode.exclude, ['Telegram'], picked: true));
    await pumpPage(tester);
    await tester.tap(find.text('Telegram'));
    await tester.pumpAndSettle();
    expect(sheet(), findsOneWidget);
    expect(find.descendant(of: sheet(), matching: find.text('From Hiddify’s app list')), findsOneWidget);
    expect(find.descendant(of: sheet(), matching: find.byIcon(Icons.undo_rounded)), findsNothing);
    final helperBox = find.descendant(
      of: find.widgetWithText(ListTile, 'TelegramWidgetHelper.exe'),
      matching: find.byType(Checkbox),
    );
    await tester.tap(helperBox);
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet(), matching: find.text('edited')), findsOneWidget);
    expect(find.descendant(of: sheet(), matching: find.byIcon(Icons.undo_rounded)), findsOneWidget);
    expect(find.descendant(of: sheet(), matching: find.text('Save')), findsNothing);
    await settle(tester);
    final edits = await tester.runAsync(() => source.watchEdits().first);
    expect(edits!.single.appId, 'Telegram');
    expect(edits.single.removed, ['TelegramWidgetHelper.exe']);
    // closing asks nothing: the change is already kept
    await tester.tapAt(const Offset(8, 8));
    await settle(tester);
    expect(sheet(), findsNothing);
    expect(find.text('· edited'), findsOneWidget);
  });

  testWidgets("the user's own app: Delete asks in place, then deletes it", (tester) async {
    await tester.runAsync(
      () => source.saveCustomApp(
        CustomAppEntry(
          id: 'uuid-1',
          name: 'MyGame',
          platform: currentDesktopPlatform!,
          programs: const [DesktopAppProgram(r'D:\Games\mygame.exe', ProgramKind.path)],
          tags: const [],
          createdAt: DateTime.utc(2026, 12, 8),
        ),
      ),
    );
    await pumpPage(tester);
    await tester.tap(find.text('MyGame'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet(), matching: find.text('Made by you')), findsOneWidget);
    await tester.tap(find.descendant(of: sheet(), matching: find.text('Delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this app?'), findsOneWidget);
    // Cancel brings the header back
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this app?'), findsNothing);
    await tester.tap(find.descendant(of: sheet(), matching: find.text('Delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: sheet(), matching: find.widgetWithText(FilledButton, 'Delete')));
    await settle(tester);
    expect(sheet(), findsNothing);
    expect(await tester.runAsync(() => source.watchCustomApps(currentDesktopPlatform!).first), isEmpty);
    expect(find.text('MyGame'), findsNothing);
  });

  testWidgets("New app: Add app saves it as the user's own, picked, with its tags", (tester) async {
    await pumpPage(tester);
    await tester.runAsync(
      () async => unawaited(
        container
            .read(bottomSheetsNotifierProvider.notifier)
            .showDesktopApp(
              mode: AppProxyMode.exclude,
              draft: DesktopAppDraft.custom('mygame', const [DesktopAppProgram('mygame.exe', ProgramKind.name)]),
              note: 'Named after mygame.exe',
            ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Named after mygame.exe'), findsOneWidget);
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browsers'));
    await tester.pumpAndSettle();
    // the pill closes its menu; a tap outside would close the sheet too
    await tester.tap(find.descendant(of: sheet(), matching: find.byIcon(Icons.sell_outlined)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add app'));
    await settle(tester);
    final custom = await tester.runAsync(() => source.watchCustomApps(currentDesktopPlatform!).first);
    expect(custom!.single.name, 'mygame');
    expect(custom.single.tags, ['browser']);
    expect(await tester.runAsync(() => source.watchPicks(AppProxyMode.exclude).first), hasLength(1));
    await settle(tester);
    expect(names(tester).first, 'mygame', reason: 'an app added while the page is open goes to the top');
  });

  testWidgets('New app: the name can be changed; closing before Add app asks, then discards', (tester) async {
    await pumpPage(tester);
    await tester.runAsync(
      () async => unawaited(
        container
            .read(bottomSheetsNotifierProvider.notifier)
            .showDesktopApp(
              mode: AppProxyMode.exclude,
              draft: DesktopAppDraft.custom('mygame', const [DesktopAppProgram('mygame.exe', ProgramKind.name)]),
            ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    // the dialog's OK closes it through go_router, which this page test has none of: answer as OK would
    tester.state<NavigatorState>(find.byType(Navigator).first).pop('My Game');
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet(), matching: find.text('My Game')), findsOneWidget);
    // a tap outside asks instead of closing
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(sheet(), findsOneWidget);
    expect(find.text('Discard this new app?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Add app'), findsOneWidget);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await settle(tester);
    expect(sheet(), findsNothing);
    expect(await tester.runAsync(() => source.watchCustomApps(currentDesktopPlatform!).first), isEmpty);
  });

  testWidgets('a search with no results offers New app', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'New app'), findsOneWidget);
  });
}
