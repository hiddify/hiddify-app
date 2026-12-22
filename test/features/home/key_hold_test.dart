import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/home/widget/key_hold.dart';
import 'package:material_ui/material_ui.dart';

/// With the kill switch's hold-to-stop, a TV remote or a keyboard could not stop the VPN: its key
/// only ever pressed the button, which shows the hint.
void main() {
  final log = <String>[];

  Future<void> pump(WidgetTester tester, {required bool enabled}) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            KeyHold(
              enabled: enabled,
              onHoldStart: () => log.add('start'),
              onHoldEnd: () => log.add('end'),
              onHoldCancel: () => log.add('cancel'),
              child: InkWell(autofocus: true, onTap: () => log.add('tap'), child: const Text('button')),
            ),
            TextButton(onPressed: () {}, child: const Text('other')),
          ],
        ),
      ),
    ),
  );

  setUp(log.clear);

  for (final key in [LogicalKeyboardKey.select, LogicalKeyboardKey.enter]) {
    testWidgets('holding ${key.debugName} is a hold, not taps', (tester) async {
      await pump(tester, enabled: true);
      await tester.pump();
      await tester.sendKeyDownEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyRepeatEvent(key);
      expect(log, ['start']);
      await tester.sendKeyUpEvent(key);
      expect(log, ['start', 'end']);
    });
  }

  testWidgets('the key still down after the hold did its work does not press the button', (tester) async {
    await pump(tester, enabled: true);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    // stopped: the button now connects, and the key is still down
    await pump(tester, enabled: false);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    expect(log, isNot(contains('tap')));
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log.last, 'tap', reason: 'the next press is a press again');
  });

  testWidgets('the focus moving away lets go', (tester) async {
    await pump(tester, enabled: true);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    Focus.of(tester.element(find.text('other'))).requestFocus();
    await tester.pump();
    expect(log, ['start', 'cancel']);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    expect(log, ['start', 'cancel']);
  });

  testWidgets('without a hold the key taps', (tester) async {
    await pump(tester, enabled: false);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log, ['tap']);
  });
}
