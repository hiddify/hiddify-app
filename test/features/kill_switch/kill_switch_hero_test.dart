import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/fallback_localizations.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_page.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The kill switch's card on a phone in Persian: what it does stays on one line, in plain text.
void main() {
  // the app's own font: the test's default one draws every letter a full square wide
  setUpAll(() async {
    final loader = FontLoader(FontFamily.hiddify);
    for (final style in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Hiddify-$style.ttf'));
    }
    await loader.load();
  });

  for (final (on, scale) in [(false, 1.0), (true, 1.0), (false, .85), (true, .85)]) {
    testWidgets('the card says it in one line (on: $on, text size: $scale)', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({'kill-switch': on});
      final t = (await tester.runAsync(() => AppLocale.fa.build()))!;
      final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => t)]);
      addTearDown(container.dispose);
      await container.read(sharedPreferencesProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme(AppThemeMode.dark, FontFamily.hiddify).darkTheme(null),
            locale: AppLocale.fa.flutterLocale,
            supportedLocales: AppLocaleUtils.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: const KillSwitchPage(),
          ),
        ),
      );
      // the firewall check below the card keeps spinning, so the page never settles
      await tester.pump(const Duration(seconds: 1));

      final k = t.pages.killSwitch;
      final text = tester.renderObject<RenderParagraph>(find.text(on ? k.heroOn : k.heroOff));
      final width = text.getMaxIntrinsicWidth(double.infinity);
      expect(width, lessThanOrEqualTo(text.constraints.maxWidth));
      // no bolder and no larger than the page's other texts (#3181)
      final style = text.text.style!;
      expect(style.fontWeight, FontWeight.w400);
      expect(style.fontSize, lessThanOrEqualTo(14));
    });
  }
}
