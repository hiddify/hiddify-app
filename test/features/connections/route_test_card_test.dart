import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/installed_apps_list.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connections/model/route_test_query.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/features/connections/widget/app_picker_dialog.dart';
import 'package:hiddify/features/connections/widget/route_test_card.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Result extends RouteTestNotifier {
  _Result(this.response);

  final RouteTestResponse response;

  @override
  RouteTestState? build() => RouteTestState(const RouteTestQuery(target: 'example.com'), AsyncData(response));
}

class _Connections extends ConnectionsNotifier {
  @override
  Stream<ConnectionList?> build() => Stream.value(
    ConnectionList(
      connections: [
        Connection(id: '1', process: r'C:\Browser\browser.exe'),
        Connection(id: '2', process: '/usr/bin/curl'),
      ],
    ),
  );
}

class _Core extends Fake implements HiddifyCoreService {
  final asked = <RouteTestQuery>[];
  ({String configPath, SingboxConfigOption options})? offline;

  @override
  TaskEither<String, RouteTestResponse> testRoute(
    RouteTestQuery query, {
    ({String configPath, SingboxConfigOption options})? offline,
  }) => TaskEither(() async {
    asked.add(query);
    this.offline = offline;
    return right(RouteTestResponse(ruleIndex: -1, outbound: 'select', domain: query.target));
  });
}

class _ActiveProfile extends ActiveProfile {
  _ActiveProfile(this.profile);

  final ProfileEntity? profile;

  @override
  Stream<ProfileEntity?> build() => Stream.value(profile);
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}

class _Connected extends Notifier<bool> {
  @override
  bool build() => true;

  void end() => state = false;
}

final _connected = NotifierProvider<_Connected, bool>(_Connected.new);

void main() {
  Future<ProviderContainer> pump(WidgetTester tester, {
    RouteTestNotifier Function()? test,
    _Core? core,
    ProfileEntity? profile,
  }) async {
    SharedPreferences.setMockInitialValues({'service-mode': 'proxy', 'mixed-port': 23456});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        appOutsideVpnProvider.overrideWithValue((_) => false),
        connectionsNotifierProvider.overrideWith(_Connections.new),
        rulesNotifierProvider.overrideWith(_NoRules.new),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        serviceRunningProvider.overrideWith((ref) => ref.watch(_connected)),
        activeProfileProvider.overrideWith(() => _ActiveProfile(profile)),
        profilePathResolverProvider.overrideWithValue(ProfilePathResolver(Directory('/app'))),
        if (test != null) routeTestNotifierProvider.overrideWith(test),
        if (core != null) hiddifyCoreServiceProvider.overrideWithValue(core),
      ],
    );
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    container.listen(activeProfileProvider, (_, _) {}); // the app always has a listener
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: rootNavKey,
          home: const Scaffold(body: SingleChildScrollView(child: RouteTestCard())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Finder fieldOf(String label) => find.widgetWithText(TextField, label);

  // #3079: "Other traffic" set to Block is a last rule with no condition, so it has no text
  testWidgets('names the rule that blocks the other traffic', (tester) async {
    await pump(tester, test: () => _Result(RouteTestResponse(ruleIndex: 9, action: 'reject', error: 'rejected')));
    expect(find.text('[9] Other traffic => reject'), findsOneWidget);
    expect(find.text('Blocked'), findsOneWidget);
    expect(find.text('Route of example.com'), findsOneWidget);
  });

  testWidgets('shows a rule by its own text', (tester) async {
    await pump(
      tester,
      test: () =>
          _Result(RouteTestResponse(ruleIndex: 4, rule: 'domain_suffix=a.example', action: 'reject', error: 'rejected')),
    );
    expect(find.text('[4] domain_suffix=a.example => reject'), findsOneWidget);
  });

  // #3091
  testWidgets('tests what its fields say, on a phone', (tester) async {
    tester.view.physicalSize = const Size(360, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final core = _Core();
    final container = await pump(tester, core: core);
    final notifier = container.read(routeTestNotifierProvider.notifier)..open();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test'));
    expect(core.asked, isEmpty, reason: 'nothing to test yet');

    await tester.enterText(fieldOf('Site'), 'example.com ');
    await tester.enterText(fieldOf('IP address (optional)'), '203.0.113.7');
    await tester.enterText(fieldOf('App (optional)'), 'chrome.exe');
    await tester.enterText(fieldOf('Port'), '8443');
    await tester.enterText(fieldOf('Port'), '84430');
    await tester.tap(find.text('UDP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test'));
    await tester.pumpAndSettle();
    const asked = RouteTestQuery(
      target: 'example.com',
      address: '203.0.113.7',
      process: 'chrome.exe',
      port: 8443,
      network: 'udp',
    );
    expect(core.asked, [asked]);
    expect(find.text('Route of example.com'), findsOneWidget);

    // the search box tests another site from the same app; the address was the first site's
    await notifier.testSite('example.org');
    await tester.pumpAndSettle();
    expect(core.asked.last, asked.copyWith(target: 'example.org', address: ''));
    expect(find.text('example.org'), findsOneWidget);
    expect(find.text('203.0.113.7').hitTestable(), findsNothing);

    // a change of a field takes the old result away
    await tester.enterText(fieldOf('App (optional)'), '');
    await tester.pumpAndSettle();
    expect(find.text('Route of example.org'), findsNothing);
  });

  // #3199, #3217
  testWidgets('puts an IP address from the search box in its own field', (tester) async {
    final core = _Core();
    final container = await pump(tester, core: core);
    final notifier = container.read(routeTestNotifierProvider.notifier);
    String textOf(String label) => tester.widget<TextField>(fieldOf(label)).controller!.text;

    // in this order: each test also replaces what the one before left in the other field
    for (final (typed, site, address, port) in [
      ('example.com', 'example.com', '', 0),
      (' 203.0.113.7 ', '', '203.0.113.7', 0),
      ('203.0.113.7:8443', '', '203.0.113.7', 8443),
      ('2001:db8::7', '', '2001:db8::7', 0),
      ('https://203.0.113.7:8443/a', 'https://203.0.113.7:8443/a', '', 0),
      ('[2001:db8::8]', '', '2001:db8::8', 0),
      ('[2001:db8::8]:443', '', '2001:db8::8', 443),
      ('203.0.113.0/24', '203.0.113.0/24', '', 0),
      ('example.com:8443', 'example.com', '', 8443),
      ('example.com:70000', 'example.com:70000', '', 0),
      ('example.com:0', 'example.com:0', '', 0),
    ]) {
      await notifier.testSite(typed);
      await tester.pumpAndSettle();
      expect(core.asked.last, RouteTestQuery(target: site, address: address, port: port), reason: typed);
      expect((textOf('Site'), textOf('IP address (optional)')), (site, address), reason: typed);
      expect(textOf('Port'), port == 0 ? '' : '$port', reason: typed);
      expect(find.text('Route of ${site.isEmpty ? address : site}'), findsOneWidget);
    }

    // the app, the port and the network stay
    const from = RouteTestQuery(target: 'example.com', process: 'curl', port: 8443, network: 'udp');
    notifier.edit(from);
    await notifier.testSite('203.0.113.7');
    await tester.pumpAndSettle();
    expect(core.asked.last, from.copyWith(target: '', address: '203.0.113.7'));
  });

  // #3217
  testWidgets('a port from the search box is of that search only', (tester) async {
    final core = _Core();
    final container = await pump(tester, core: core);
    final notifier = container.read(routeTestNotifierProvider.notifier);
    Future<int> portAfter(String typed) async {
      await notifier.testSite(typed);
      await tester.pumpAndSettle();
      return core.asked.last.port;
    }

    // the same address with another port, from the card
    expect(await portAfter('203.0.113.7:445'), 445);
    await tester.enterText(fieldOf('Port'), '80');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test'));
    await tester.pumpAndSettle();
    expect(core.asked.last, const RouteTestQuery(address: '203.0.113.7', port: 80));

    // 80 is the user's now: it comes back after searches with a port of their own
    expect(await portAfter('example.com:8443'), 8443);
    await tester.enterText(fieldOf('App (optional)'), 'curl');
    await tester.pumpAndSettle();
    expect(await portAfter('example.org:8444'), 8444);
    expect(await portAfter('example.com'), 80);
    expect(await portAfter('example.org'), 80);

    // nothing stays after the card was closed
    await portAfter('example.com:8443');
    notifier.close();
    await tester.pumpAndSettle();
    expect(await portAfter('example.com'), 0);
  });

  testWidgets('picks the app from a list with a search', (tester) async {
    final container = await pump(tester, core: _Core());
    container.read(routeTestNotifierProvider.notifier).open();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Choose an app'));
    await tester.pumpAndSettle();
    expect(find.text('browser.exe'), findsOneWidget);
    expect(find.text('curl'), findsOneWidget);
    await tester.enterText(find.descendant(of: find.byType(AppPickerDialog), matching: find.byType(TextField)), 'BROW');
    await tester.pumpAndSettle();
    expect(find.text('curl'), findsNothing);
    await tester.tap(find.text('browser.exe'));
    await tester.pumpAndSettle();
    expect(find.byType(AppPickerDialog), findsNothing);
    expect(container.read(routeTestNotifierProvider)?.query.process, 'browser.exe');
    expect(find.text('browser.exe'), findsOneWidget);
  });

  testWidgets('while not connected, tests what a connect would start with', (tester) async {
    final core = _Core();
    final container = await pump(
      tester,
      core: core,
      profile: ProfileEntity.local(id: 'p1', active: true, name: 'p', lastUpdate: DateTime(2026)),
    );
    final notifier = container.read(routeTestNotifierProvider.notifier);
    await notifier.testSite('example.com');
    await tester.pumpAndSettle();
    expect(core.offline, isNull, reason: 'the running core knows its own config');
    expect(find.text('Route of example.com'), findsOneWidget);

    // the result was the running core's
    container.read(_connected.notifier).end();
    await tester.pumpAndSettle();
    expect(find.text('Route of example.com'), findsNothing);
    expect(find.text('example.com'), findsOneWidget);

    await notifier.test();
    expect(container.read(routeTestNotifierProvider)?.result?.error, isNull);
    expect(core.offline?.configPath, File('/app/configs/p1.json').path);
    expect(core.offline?.options.mixedPort, 23456);
  });

  testWidgets('while not connected and with no profile, asks for one', (tester) async {
    final core = _Core();
    final container = await pump(tester, core: core);
    container.read(_connected.notifier).end();
    await container.read(routeTestNotifierProvider.notifier).testSite('example.com');
    await tester.pumpAndSettle();
    expect(core.asked, isEmpty);
    expect(find.text('Could not test: Choose a profile'), findsOneWidget);
  });

  testWidgets('says what a test before connecting left out', (tester) async {
    await pump(
      tester,
      test: () => _Result(
        RouteTestResponse(
          domain: 'example.com',
          destination: 'example.com:443',
          ruleIndex: -1,
          outbound: 'select',
          offline: true,
          missingRuleSets: ['geosite-a', 'geoip-b'],
        ),
      ),
    );
    expect(find.textContaining('DNS was not asked'), findsOneWidget);
    expect(find.textContaining('geosite-a, geoip-b'), findsOneWidget);
  });

  testWidgets('a result that comes after the card was closed does not open it again', (tester) async {
    final container = await pump(tester, core: _Core());
    final notifier = container.read(routeTestNotifierProvider.notifier);
    final test = notifier.testSite('example.com');
    notifier.close();
    await test;
    expect(container.read(routeTestNotifierProvider), isNull);
  });
}
