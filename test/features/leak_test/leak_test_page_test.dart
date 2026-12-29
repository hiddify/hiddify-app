import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/features/leak_test/notifier/leak_test_notifier.dart';
import 'package:hiddify/features/leak_test/widget/leak_test_page.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/service_check/service_check_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Connection extends ConnectionNotifier {
  @override
  Stream<ConnectionStatus> build() => Stream.value(const Connected());
}

class _Active extends ActiveProxyNotifier {
  @override
  AsyncValue<OutboundInfo> build() => AsyncData(OutboundInfo());

  void exit(String ip, {bool fromCache = false}) =>
      state = AsyncData(OutboundInfo(ipinfo: IpInfo(ip: ip, fromCache: fromCache)));
}

class _LeakTest extends LeakTestNotifier {
  int runs = 0;
  String zone = 'America/New_York';

  @override
  Future<RegionHints> readHints() async => RegionHints(const [RegionHint(RegionSource.timeZone, 'us')], timeZone: zone);

  @override
  Future<void> run() async {
    runs++;
    state = LeakTestState(
      report: LeakTestReport(
        exit: const [IpGeo(ip: '192.0.2.1', countryCode: 'us', timeZone: 'America/Los_Angeles')],
        region: await readHints(),
      ),
    );
  }
}

void main() {
  late _LeakTest leakTest;
  late _Active active;

  Future<void> show(WidgetTester tester, {bool? suggest = true}) async {
    SharedPreferences.setMockInitialValues({'suggest-exit-time-zone': ?suggest});
    tester.view.physicalSize = const Size(412, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        connectionNotifierProvider.overrideWith(_Connection.new),
        leakTestNotifierProvider.overrideWith(() => leakTest = _LeakTest()),
        activeProxyNotifierProvider.overrideWith(() => active = _Active()),
        serviceCheckProvider.overrideWith((ref, tag) => Stream.value(ServiceCheckReport(done: true))),
      ],
    );
    addTearDown(container.dispose);
    container.listen(activeProxyNotifierProvider, (_, _) {}); // the app always has a listener
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    expect(container.read(ConfigOptions.suggestExitTimeZone), suggest ?? false);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [ConnectionButtonTheme.light]),
          home: const LeakTestPage(),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets("suggests the exit's time zone, until the user sets it in the system's settings", (tester) async {
    await show(tester);
    final card = find.text('What else sites see');
    expect(card, findsOneWidget);
    final suggestion = find.textContaining('America/Los_Angeles time zone');
    if (suggestion.evaluate().isEmpty) {
      await tester.tap(card);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(suggestion, findsOneWidget);
    expect(find.textContaining('sites can tell you use a proxy'), findsNothing, reason: 'the same country');

    leakTest.zone = 'America/Los_Angeles';
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(seconds: 1));
    expect(suggestion, findsNothing);
    expect(leakTest.runs, 1, reason: 'nothing is measured again');
  });

  testWidgets('runs again once the exit of the connection changes', (tester) async {
    await show(tester);
    expect(leakTest.runs, 1);
    Future<void> exit(String ip, {int seconds = 4, bool fromCache = false}) async {
      active.exit(ip, fromCache: fromCache);
      await tester.pump();
      await tester.pump(Duration(seconds: seconds));
    }

    await exit('192.0.2.9', fromCache: true);
    await exit('192.0.2.1');
    expect(leakTest.runs, 1, reason: 'the exit the first run tested');
    // through two servers to a third
    await exit('192.0.2.2', seconds: 1);
    await exit('', seconds: 1);
    await exit('192.0.2.3');
    expect(leakTest.runs, 2);
    // there and back
    await exit('192.0.2.4', seconds: 1);
    await exit('192.0.2.3');
    expect(leakTest.runs, 2);
  });

  testWidgets('does neither until the user turns it on', (tester) async {
    await show(tester, suggest: null);
    if (find.text('Languages').evaluate().isEmpty) {
      await tester.tap(find.text('What else sites see'));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Languages'), findsOneWidget, reason: 'the card is open');
    expect(find.textContaining('America/Los_Angeles time zone'), findsNothing);
    for (final ip in ['192.0.2.1', '192.0.2.2']) {
      active.exit(ip);
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
    }
    expect(leakTest.runs, 1);
  });
}
