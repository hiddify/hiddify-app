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
  TextDirection? direction,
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
  textDirection: direction ?? (locale == 'fa' ? TextDirection.rtl : TextDirection.ltr),
  locale: Locale(locale), // as a Text widget passes the app's language
)..layout();

/// The tables of a TrueType file by their tag.
Map<String, ByteData> _tables(ByteData font) => {
  for (var i = 0, at = 12; i < font.getUint16(4); i++, at += 16)
    String.fromCharCodes([for (var c = 0; c < 4; c++) font.getUint8(at + c)]): ByteData.sublistView(
      font,
      font.getUint32(at + 8),
      font.getUint32(at + 8) + font.getUint32(at + 12),
    ),
};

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

  // In a word with Latin letters the digits stay Latin, wherever the letters are ("Hysteria2" was
  // "Hysteria۲", L95); a digit of its own, before a unit too, is Persian.
  test('the digits of a Latin word stay Latin in Persian text', () {
    for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w700]) {
      // left to right, as the app shows a version and an address: right to left, a dot ends the word
      double width(String text, {String locale = 'fa'}) =>
          _layout(text, locale: locale, weight: weight, direction: TextDirection.ltr).width;
      for (final word in ['Hysteria2', 'wifi2', 'qd09ykrx', '3x-ui', '6.2.2.b6', 'VLESS-443', '2001:db8::1']) {
        expect(width(word), closeTo(width(word, locale: 'en'), 0.01), reason: word);
      }
      for (final text in ['100 ms', '14.58 GB']) {
        expect(width(text), isNot(closeTo(width(text, locale: 'en'), 0.5)), reason: text);
      }
    }
  });

  // Skia on Windows draws a font whose "maxp" says it has instructions, and which has no "gasp",
  // without vertical antialiasing below 20 px: all small text was jagged there (L95).
  test('the font files tell Windows to smooth the text at every size', () async {
    for (final style in ['Regular', 'Medium', 'Bold']) {
      final tables = _tables(await rootBundle.load('assets/fonts/Hiddify-$style.ttf'));
      expect(tables['maxp']!.getUint16(26), 0, reason: '$style: maxSizeOfInstructions');
      final gasp = tables['gasp'];
      expect(gasp, isNotNull, reason: '$style has a gasp table');
      expect(gasp!.getUint16(0), 1, reason: '$style: version');
      expect(gasp.getUint16(2), 1, reason: '$style: one range');
      expect(gasp.getUint16(4), 0xFFFF, reason: '$style: every size');
      expect(gasp.getUint16(6) & 0x8, isNot(0), reason: '$style: symmetric smoothing');
    }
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
