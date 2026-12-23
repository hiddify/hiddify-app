import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/bottom_sheets/widgets/quick_settings_modal.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Combining the internet connections in the quick settings: not there by default, added from
/// Customize, and then one tap away.
void main() {
  testWidgets('the combine row is added from Customize and turns the setting on and off', (tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // only a plain row beside it
    SharedPreferences.setMockInitialValues({'quick_settings_items': 'ipv6'});
    final t = await AppLocale.en.build();
    final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => t)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: QuickSettingsModal())),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.text(t.pages.settings.routing.combineNetworks);
    expect(row, findsNothing);

    await tester.tap(find.text(t.pages.home.quickSettingsCustomize));
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.pages.home.quickSettingsEditDone));
    await tester.pumpAndSettle();

    expect(container.read(Preferences.quickSettingsItems), ['combine', 'ipv6']);
    expect(row, findsOneWidget);
    expect(container.read(ConfigOptions.combineNetworks), isFalse);

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(container.read(ConfigOptions.combineNetworks), isTrue);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(container.read(ConfigOptions.combineNetworks), isFalse);
  });

  test('the combine row is not shown by default', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    expect(container.read(Preferences.quickSettingsItems), isNot(contains('combine')));
  });
}
