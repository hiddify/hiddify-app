import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/connections/widget/connections_page.dart';

void main() {
  testWidgets('in a right-to-left text each arrow stands next to its own number', (tester) async {
    const mib = 1024 * 1024;
    final text = 'اتصال  ·  ${trafficTotals(10 * mib, 39 * mib)}';
    final painter = TextPainter(
      text: TextSpan(text: text),
      textDirection: TextDirection.rtl,
    )..layout();
    double left(String part) {
      final at = text.indexOf(part);
      return painter.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + 1)).first.left;
    }

    expect(
      [left('↑'), left('10'), left('↓'), left('39')],
      [
        for (final x in [left('↑'), left('10'), left('↓'), left('39')]..sort()) x,
      ],
    );
  });
}
