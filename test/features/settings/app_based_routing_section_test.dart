import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/settings/overview/sections/routing_options_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

const list = HiddifyAppList(
  platform: DesktopPlatform.windows,
  version: 1,
  apps: [
    HiddifyApp(id: 'Telegram', name: 'Telegram', processNames: ['Telegram.exe']),
    HiddifyApp(id: 'Discord', name: 'Discord', processNames: ['Discord.exe']),
  ],
);

void main() {
  late Directory dir;
  late Db db;
  late DesktopAppDataSource source;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('app_routing_section_test');
    db = Db(NativeDatabase.memory());
    source = DesktopAppDao(db);
  });
  tearDown(() async {
    await db.close();
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // the rules file may still be open on Windows; the system cleans its temp folder
    }
  });

  Future<void> show(WidgetTester tester, {required String serviceMode}) async {
    SharedPreferences.setMockInitialValues({'per_app_proxy_enabled': true, 'service-mode': serviceMode});
    final container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        hiddifyAppListProvider.overrideWith((ref) => Future.value(list)),
        installedDesktopAppsProvider.overrideWith((ref) => Future.value(const [])),
        runningDesktopProgramsProvider.overrideWith((ref) => Stream.value(const {})),
        desktopAppDataSourceProvider.overrideWithValue(source),
      ],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() async {
      await container.read(appDirectoriesProvider.future);
      await container.read(sharedPreferencesProvider.future);
      await container.read(translationsProvider.future);
    });
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const RoutingOptionsPage(routeRule: null),
          routes: [GoRoute(path: 'app-list', name: 'appList', builder: (context, state) => const Text('app list'))],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    // the database answers on real time
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('on desktop the section shows the picked apps and opens the list', (tester) async {
    await tester.runAsync(() => source.setPicked(AppProxyMode.exclude, ['Telegram', 'Discord'], picked: true));
    await show(tester, serviceMode: 'vpn');
    expect(find.text('App-based routing'), findsOneWidget);
    // the logos stand for the apps (letter circles here: the test list has no icons), as on Android
    expect(find.text('T'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);
    expect(find.text('apps'), findsOneWidget);
    await tester.tap(find.text('apps'));
    await tester.pumpAndSettle();
    expect(find.text('app list'), findsOneWidget);
  });

  testWidgets('outside VPN mode a warning takes turns with the name; in VPN mode it never shows', (tester) async {
    await show(tester, serviceMode: 'system-proxy');
    expect(find.text('App-based routing'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Outside VPN mode, only apps that use the proxy'), findsOneWidget);
    expect(find.byIcon(Icons.remove_moderator_outlined), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('App-based routing'), findsOneWidget);
  });

  testWidgets('in VPN mode no warning', (tester) async {
    await show(tester, serviceMode: 'vpn');
    await tester.pump(const Duration(seconds: 4));
    expect(find.byIcon(Icons.remove_moderator_outlined), findsNothing);
  });

  testWidgets("on desktop the switch turns it on and off without Android's package list", (tester) async {
    await show(tester, serviceMode: 'vpn');
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Proxy only'), findsNothing);
    await tester.tap(find.text('App-based routing'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Proxy only'), findsOneWidget);
    await tester.tap(find.text('Proxy only'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    // let the switch's and the rows' animations end
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
