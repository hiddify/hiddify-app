import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_list_page.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hiddify/gen/translations.g.dart';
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
        hiddifyAppListProvider.overrideWith((ref) async => list),
        installedDesktopAppsProvider.overrideWith(
          (ref) async => [
            scanned(
              r'folder:c:\program files\google\chrome',
              'Google Chrome',
              r'C:\Program Files\Google\Chrome\chrome.exe',
            ),
            scanned(r'folder:c:\program files\notepad++', 'Notepad++', r'C:\Program Files\Notepad++\notepad++.exe'),
          ],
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
        child: const MaterialApp(home: DesktopAppListPage()),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  List<String> names(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
      ((tile.title! as Row).children.first as Flexible).child is Text
          ? (((tile.title! as Row).children.first as Flexible).child as Text).data!
          : '',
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

  testWidgets('a pick keeps the row where it is', (tester) async {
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
    expect(find.text('TelegramWidgetHelper.exe'), findsOneWidget);
    expect(find.text('Any folder'), findsNWidgets(2));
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
}
