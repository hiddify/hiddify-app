import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/route_rules/widget/proxy_filter_editor.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The proxy filter's four modes: a segmented bar on a wide screen, two by two on a phone. A mode's
/// label never takes two lines in the bar (Persian "همهٔ پروکسی‌ها" did on a desktop window).
void main() {
  // a locale other than English loads its strings lazily: build them outside the fake clock of a test
  final built = <AppLocale, Translations>{};
  setUpAll(() async {
    for (final locale in [AppLocale.fa, AppLocale.ru, AppLocale.en]) {
      built[locale] = await locale.build();
    }
  });

  Future<Translations> show(WidgetTester tester, AppLocale locale, double width) async {
    final t = built[locale]!;
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => t)]);
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Directionality(
            textDirection: locale == AppLocale.fa ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(
              body: SingleChildScrollView(child: ProxyFilterEditor(value: "", onChanged: (_) {})),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return t;
  }

  for (final locale in [AppLocale.fa, AppLocale.ru, AppLocale.en]) {
    for (final width in [500.0, 600.0, 800.0]) {
      testWidgets('${locale.languageCode} at $width: every mode label is one line', (tester) async {
        final t = await show(tester, locale, width);
        expect(tester.takeException(), isNull);
        final modes = t.pages.settings.routing.routeRule.rule.proxyFilterModes;
        for (final label in [modes.all, modes.contains, modes.exact, modes.regex]) {
          final text = find.text(label);
          expect(text, findsOneWidget, reason: label);
          // one line is about the font size tall; a second line doubles it
          final size = tester.renderObject<RenderParagraph>(text).text.style?.fontSize ?? 14;
          expect(tester.getSize(text).height, lessThan(size * 1.8), reason: label);
        }
      });
    }
  }
}
