import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_controls.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The kill switch's row in the quick settings (#2984): like the settings row (#2959), no disc
/// around its icon that makes it look bigger than the chain rows' icons above it.
void main() {
  testWidgets('the quick settings row draws its icon without a disc, in line with the other rows', (tester) async {
    SharedPreferences.setMockInitialValues({'kill-switch': true});
    final t = await AppLocale.en.build();
    final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => t)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                // a chain row's leading: 22 px, shown at 1.15
                ListTile(
                  leading: Transform.scale(scale: 1.15, child: const SizedBox.square(dimension: 22)),
                  title: const Text('other'),
                ),
                const KillSwitchQuickRow(),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final row = find.byType(KillSwitchQuickRow);
    expect(find.descendant(of: row, matching: find.byType(AnimatedContainer)), findsNothing);
    expect(find.descendant(of: row, matching: find.byType(OverflowBox)), findsNothing);
    expect(tester.widget<Icon>(find.byIcon(Icons.public_off_rounded)).size, 20);
    expect(tester.getTopLeft(find.text(t.pages.killSwitch.title)).dx, tester.getTopLeft(find.text('other')).dx);
  });
}
