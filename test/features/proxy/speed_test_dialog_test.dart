import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/proxy/widget/upload_test_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;

  Future<Translations> show(WidgetTester tester, {required int count, int Function(SpeedTestDirection)? untested}) async {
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
        child: MaterialApp(
          home: SpeedTestDialog(count: count, untested: untested),
        ),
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

  testWidgets('the ones not tested yet are offered, and counted, once some are tested', (tester) async {
    final text = (await show(
      tester,
      count: 64,
      untested: (direction) => direction == SpeedTestDirection.upload ? 44 : 64,
    )).pages.proxies.speedTest;
    final offer = find.text(text.untested(n: 44));
    await tester.tap(offer);
    await tester.pumpAndSettle();
    expect(find.text('${text.all} 44'), findsOneWidget);
    // nothing was tested in the other direction: there is no such choice, and all are tested
    await tester.tap(find.text(text.download));
    await tester.pumpAndSettle();
    expect(find.text(text.which), findsNothing);
    expect(find.text('${text.all} 64'), findsOneWidget);
  });

  testWidgets('a test of one proxy does not ask how many at once', (tester) async {
    final text = (await show(tester, count: 1)).pages.proxies.speedTest;
    expect(find.text(text.parallel), findsNothing);
  });
}
