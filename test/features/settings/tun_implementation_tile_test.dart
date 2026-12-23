import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/features/settings/widget/tun_implementation_tile.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Interface implements CoreInterface {
  _Interface(this.killSwitchBySystem);

  @override
  final bool killSwitchBySystem;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Core implements HiddifyCoreService {
  _Core(this.core);

  @override
  final CoreInterface core;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// System and Mixed cannot run under Apple's kill switch, so they are not offered with it (#3048).
void main() {
  late Translations t;
  late ProviderContainer container;

  setUp(() async => t = await AppLocale.en.build());

  Future<ChoicePreferenceWidget<TunImplementation>> show(
    WidgetTester tester, {
    required bool killSwitch,
    required bool bySystem,
    TunImplementation stored = TunImplementation.system,
  }) async {
    SharedPreferences.setMockInitialValues({'kill-switch': killSwitch, 'tun-implementation': stored.name});
    final preferences = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        hiddifyCoreServiceProvider.overrideWithValue(_Core(_Interface(bySystem))),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: TunImplementationTile())),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget(find.byType(ChoicePreferenceWidget<TunImplementation>));
  }

  testWidgets('under it, the others are offered with the reason, and the stored choice is kept', (tester) async {
    final tile = await show(tester, killSwitch: true, bySystem: true);
    expect(tile.choices, [TunImplementation.sing15, TunImplementation.gvisor]);
    expect(find.text('Sing 15\n${t.pages.settings.inbound.tunNotWithKillSwitch}'), findsOneWidget);
    expect(container.read(ConfigOptions.tunImplementation), TunImplementation.system);
  });

  testWidgets('a choice that works with it stays', (tester) async {
    final tile = await show(tester, killSwitch: true, bySystem: true, stored: TunImplementation.gvisor);
    expect(tile.selected, TunImplementation.gvisor);
  });

  testWidgets('all are offered with it off, or where the kill switch is not by the system', (tester) async {
    for (final (killSwitch, bySystem) in [(false, true), (true, false)]) {
      final tile = await show(tester, killSwitch: killSwitch, bySystem: bySystem);
      expect(tile.choices, TunImplementation.values);
      expect(find.text('System'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
