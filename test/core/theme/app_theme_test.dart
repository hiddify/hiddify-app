import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/locale_extensions.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // every language uses the app's font (Roboto's Latin, Shabnam's Persian), then the flag font (Iran's
  // as the lion and sun), also for a style with a font of its own (monospace)
  for (final locale in [AppLocale.en, AppLocale.fa]) {
    test('every text style of the ${locale.languageCode} theme falls back to the app font', () {
      final theme = AppTheme(AppThemeMode.light, locale.preferredFontFamily);
      final styles = [
        ...theme.lightTheme(null).textTheme.toStyles(),
        ...theme.darkTheme(null).textTheme.toStyles(),
        ...theme.lightTheme(null).primaryTextTheme.toStyles(),
      ];
      for (final style in styles) {
        expect(style.fontFamily, FontFamily.hiddify);
        expect(style.fontFamilyFallback, [FontFamily.hiddify, FontFamily.emoji]);
      }
      final cupertino = theme.cupertinoThemeData(false, null, null).textTheme;
      expect(cupertino.textStyle.fontFamilyFallback, contains(FontFamily.emoji));
      expect(cupertino.navTitleTextStyle.fontFamilyFallback, contains(FontFamily.emoji));
    });
  }

  test('every language has the same font', () {
    for (final locale in AppLocale.values) {
      expect(locale.preferredFontFamily, FontFamily.hiddify);
    }
  });
}

extension on TextTheme {
  List<TextStyle> toStyles() => [
    displayLarge!,
    displayMedium!,
    displaySmall!,
    headlineLarge!,
    headlineMedium!,
    headlineSmall!,
    titleLarge!,
    titleMedium!,
    titleSmall!,
    bodyLarge!,
    bodyMedium!,
    bodySmall!,
    labelLarge!,
    labelMedium!,
    labelSmall!,
  ];
}
