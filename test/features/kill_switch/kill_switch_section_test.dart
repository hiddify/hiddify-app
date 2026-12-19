import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The kill switch's row in the settings (#2942): its icon is as big as the other rows' icons, and
/// its text stays in line with theirs (#2797), off and on.
void main() {
  for (final on in [false, true]) {
    testWidgets('the icon is 24 and the title in line with the other rows (on: $on)', (tester) async {
      SharedPreferences.setMockInitialValues({'kill-switch': on});
      final t = await AppLocale.en.build();
      final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => t)]);
      addTearDown(container.dispose);
      await container.read(sharedPreferencesProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  ListTile(leading: Icon(Icons.layers_rounded), title: Text('other')),
                  KillSwitchSection(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final glyph = tester.widget<Icon>(find.byIcon(Icons.public_off_rounded));
      expect(glyph.size, 24);
      expect(tester.getSize(find.byIcon(Icons.public_off_rounded)), tester.getSize(find.byIcon(Icons.layers_rounded)));
      expect(tester.getTopLeft(find.text(t.pages.killSwitch.title)).dx, tester.getTopLeft(find.text('other')).dx);
      expect(
        tester.getCenter(find.byIcon(Icons.public_off_rounded)).dx,
        tester.getCenter(find.byIcon(Icons.layers_rounded)).dx,
      );
    });
  }
}
