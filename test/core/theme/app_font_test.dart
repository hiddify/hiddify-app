import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';

// The app's font (assets/fonts/Hiddify-*.ttf, tool/fonts/build_app_font.py) draws Latin and Persian
// in one font, with the flag font after it. Before it, English used the system font and Persian used
// Shabnam: each had its own line height, so in English the rows of a profile's and a proxy's name
// sat apart differently than in Persian (L23).

const _size = 20.0;
const _de = '\u{1F1E9}\u{1F1EA}';
const _ir = '\u{1F1EE}\u{1F1F7}';

TextPainter _layout(
  String text, {
  String locale = 'en',
  FontWeight weight = FontWeight.w400,
  List<FontFeature>? features,
}) => TextPainter(
  text: TextSpan(
    text: text,
    locale: Locale(locale),
    style: TextStyle(
      fontFamily: FontFamily.hiddify,
      fontFamilyFallback: const [FontFamily.hiddify, FontFamily.emoji],
      fontSize: _size,
      fontWeight: weight,
      fontFeatures: features,
    ),
  ),
  textDirection: locale == 'fa' ? TextDirection.rtl : TextDirection.ltr,
  locale: Locale(locale), // as a Text widget passes the app's language
)..layout();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader(FontFamily.hiddify);
    for (final style in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Hiddify-$style.ttf'));
    }
    await loader.load();
    await (FontLoader(FontFamily.emoji)..addFont(rootBundle.load('assets/fonts/Emoji.ttf'))).load();
  });

  // Shabnam's line box: ascent 1900 + descent 900 at 2048 units
  const lineHeight = _size * 2800 / 2048;

  for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w700]) {
    test('English, Persian and flags make lines of the same height (weight ${weight.value})', () {
      for (final (text, locale) in [
        ('Germany 1', 'en'),
        ('$_de Germany 1', 'en'),
        ('Germany $_de', 'en'),
        ('سرور آلمان ۱', 'fa'),
        ('$_ir ایران', 'fa'),
        ('Сервер $_de', 'en'),
      ]) {
        expect(_layout(text, locale: locale, weight: weight).height, closeTo(lineHeight, 1), reason: text);
      }
    });
  }

  test('two regional indicators draw as one flag, in Latin and in Persian text', () {
    final flag = _layout(_de).width;
    expect(flag, closeTo(_size * 2550 / 2048, 0.5)); // the flag font's flag glyph
    final space = _layout(' ').width;
    expect(_layout('$_de Germany').width, closeTo(flag + space + _layout('Germany').width, 0.5));
    expect(_layout('$_ir ایران', locale: 'fa').width, closeTo(flag + space + _layout('ایران', locale: 'fa').width, 0.5));
  });

  test('Latin digits turn Persian in Persian text only', () {
    // Persian ۱ and ۲ are narrower than Roboto's 1 and 2
    expect(_layout('12', locale: 'fa').width, closeTo(_layout('۱۲', locale: 'fa').width, 0.01));
    expect(_layout('12').width, isNot(closeTo(_layout('۱۲').width, 0.5)));
  });

  // Roboto's figure lookups run before the Persian one: tabular figures turned 6 and 8 into
  // six.tnum and eight.tnum, which stayed Latin in Persian text (L43, the proxies page's counts)
  for (final feature in const [FontFeature.tabularFigures(), FontFeature.proportionalFigures()]) {
    test('every Latin digit turns Persian in Persian text with $feature', () {
      for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w700]) {
        for (final (latin, persian) in [for (var i = 0; i < 10; i++) ('$i', String.fromCharCode(0x06F0 + i))]) {
          expect(
            _layout(latin, locale: 'fa', weight: weight, features: [feature]).width,
            closeTo(_layout(persian, locale: 'fa', weight: weight).width, 0.01),
            reason: '$latin, weight ${weight.value}',
          );
        }
      }
    });
  }
}
