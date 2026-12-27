import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/model/ping_text.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<String> bare(AppLocale locale) async =>
      pingText(await locale.build(), 140).replaceAll(RegExp('[\u2068\u2069]'), '');

  test('the unit is written in the language of the app', () async {
    expect(await bare(AppLocale.en), '140 ms');
    expect(await bare(AppLocale.fa), '140 میلی‌ثانیه');
  });

  // where the number is drawn against its unit, in a right-to-left paragraph
  Future<(double, double)> numberAndUnit(AppLocale locale) async {
    final text = pingText(await locale.build(), 140);
    final painter = TextPainter(
      text: TextSpan(text: text),
      textDirection: TextDirection.rtl,
    )..layout();
    final number = text.indexOf('140');
    double left(int start, int end) =>
        painter.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: end)).first.left;
    return (left(number, number + 3), left(number + 4, number + 6));
  }

  testWidgets('Persian: the number is read first, from the right', (tester) async {
    final (number, unit) = (await tester.runAsync(() => numberAndUnit(AppLocale.fa)))!;
    expect(number, greaterThan(unit));
  });

  testWidgets('a right-to-left language with a Latin unit keeps "140 ms", not "ms 140"', (tester) async {
    final (number, unit) = (await tester.runAsync(() => numberAndUnit(AppLocale.ur)))!;
    expect(number, lessThan(unit));
  });

  testWidgets('Persian: the digits stay Persian, with the number bold as on the home page', (tester) async {
    final loader = FontLoader(FontFamily.hiddify);
    for (final style in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Hiddify-$style.ttf'));
    }
    await tester.runAsync(loader.load);
    final text = pingText((await tester.runAsync(() => AppLocale.fa.build()))!, 140);

    double numberWidth(String number) {
      final [before, after] = text.split('140');
      final painter = TextPainter(
        text: TextSpan(
          style: const TextStyle(fontFamily: FontFamily.hiddify, fontSize: 20),
          children: [
            TextSpan(text: before),
            TextSpan(
              text: number,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: after),
          ],
        ),
        textDirection: TextDirection.rtl,
        locale: const Locale('fa'),
      )..layout();
      final box = painter
          .getBoxesForSelection(TextSelection(baseOffset: before.length, extentOffset: before.length + number.length))
          .first;
      return box.right - box.left;
    }

    expect(numberWidth('140'), closeTo(numberWidth('۱۴۰'), 0.01));
  });
}
