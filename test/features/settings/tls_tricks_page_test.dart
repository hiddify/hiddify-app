import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/settings/overview/sections/tls_tricks_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The SNI spoof method an iPhone's settings file brings to a desktop is the one the core sends there:
/// the page names it, and asks for no administrator rights (#3212).
void main() {
  Future<TranslationsEn> open(WidgetTester tester, String method) async {
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.reset);
    final t = (await tester.runAsync(() => AppLocale.en.build()))!;
    SharedPreferences.setMockInitialValues({'tls-spoof-sni': 'www.google.com', 'tls-spoof-method': method});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TlsTricksPage()),
      ),
    );
    await tester.pumpAndSettle();
    return t;
  }

  testWidgets('embed is shown with its own note', (tester) async {
    final t = await open(tester, 'embed');
    expect(find.text('embed'), findsOneWidget);
    expect(find.text(t.pages.settings.tlsTricks.spoof.embedInfo), findsOneWidget);
    expect(find.text(t.pages.settings.tlsTricks.spoof.needsAdmin), findsNothing);
  });

  testWidgets('a raw method still asks for the rights', (tester) async {
    final t = await open(tester, 'wrong-sequence');
    expect(find.text('embed'), findsNothing);
    expect(find.text(t.pages.settings.tlsTricks.spoof.embedInfo), findsNothing);
  });
}
