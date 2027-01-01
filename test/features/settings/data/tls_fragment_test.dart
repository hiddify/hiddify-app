import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/overview/sections/tls_tricks_page.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the fragmented packets the user picks reach the core', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    Map<String, dynamic> tricks() =>
        container.read(ConfigOptions.singboxConfigOptions).toJson()['tls-tricks'] as Map<String, dynamic>;

    expect(tricks()['fragment-packets'], 'tlshello');

    for (final packets in ConfigOptions.fragmentPacketChoices.reversed) {
      await container.read(ConfigOptions.fragmentPackets.notifier).update(packets);
      expect(tricks()['fragment-packets'], packets);
    }
  });

  testWidgets('the page offers to cut only up to the server name', (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'enable-tls-fragment': true});
    final t = (await tester.runAsync(() => AppLocale.en.build()))!;
    final container = ProviderContainer(
      overrides: [rulesNotifierProvider.overrideWith(_NoRules.new), translationsProvider.overrideWith((ref) => t)],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    final router = GoRouter(
      navigatorKey: rootNavKey,
      routes: [GoRoute(path: '/', builder: (_, _) => const TlsTricksPage())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.pages.settings.tlsTricks.packets));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.pages.settings.tlsTricks.packetsSni));
    await tester.pumpAndSettle();
    expect(container.read(ConfigOptions.fragmentPackets), 'sni');
    expect(find.text(t.pages.settings.tlsTricks.packetsSni), findsOneWidget);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
