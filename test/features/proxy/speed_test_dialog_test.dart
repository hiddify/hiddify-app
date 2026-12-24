import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/proxy/widget/upload_test_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;

  Future<Translations> show(WidgetTester tester, {required int count}) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: SpeedTestDialog(count: count)),
      ),
    );
    return t;
  }

  testWidgets('how many proxies are measured at once is chosen, explained and kept', (tester) async {
    final text = (await show(tester, count: 64)).pages.proxies.speedTest;
    expect(container.read(ConfigOptions.speedTestParallel), 1);
    Color? note() => tester.widget<Text>(find.text(text.parallelNote)).style?.color;
    final plain = note();
    final three = find.text('3');
    await tester.ensureVisible(three);
    await tester.tap(three);
    await tester.pumpAndSettle();
    // several at once: the explanation stands out
    expect(note(), isNot(plain));
    await tester.tap(find.text(text.start));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(container.read(ConfigOptions.speedTestParallel), 3);
  });

  testWidgets('a test of one proxy does not ask how many at once', (tester) async {
    final text = (await show(tester, count: 1)).pages.proxies.speedTest;
    expect(find.text(text.parallel), findsNothing);
  });
}
