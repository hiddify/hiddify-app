import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/locale_extensions.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // a flag emoji draws with the app's flag font (Iran's lion and sun) on every platform, not the
  // system's emoji font, whatever the language's font
  for (final locale in [AppLocale.en, AppLocale.fa]) {
    test('every text style of the ${locale.languageCode} theme falls back to the flag font', () {
      final theme = AppTheme(AppThemeMode.light, locale.preferredFontFamily);
      final styles = [
        ...theme.lightTheme(null).textTheme.toStyles(),
        ...theme.darkTheme(null).textTheme.toStyles(),
        ...theme.lightTheme(null).primaryTextTheme.toStyles(),
      ];
      for (final style in styles) {
        expect(style.fontFamilyFallback, contains(FontFamily.emoji));
      }
      final cupertino = theme.cupertinoThemeData(false, null, null).textTheme;
      expect(cupertino.textStyle.fontFamilyFallback, contains(FontFamily.emoji));
      expect(cupertino.navTitleTextStyle.fontFamilyFallback, contains(FontFamily.emoji));
    });
  }

  test('only Persian has a font of its own; the flag font is never the main font', () {
    expect(AppLocale.fa.preferredFontFamily, FontFamily.shabnam);
    expect(AppLocale.en.preferredFontFamily, isNot(FontFamily.emoji));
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
