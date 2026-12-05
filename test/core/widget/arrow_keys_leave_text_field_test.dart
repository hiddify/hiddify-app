import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/widget/arrow_keys_leave_text_field.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late FocusNode field;
  late FocusNode above;
  late FocusNode below;
  late TextEditingController text;

  setUp(() {
    field = FocusNode(debugLabel: 'field');
    above = FocusNode(debugLabel: 'above');
    below = FocusNode(debugLabel: 'below');
    text = TextEditingController();
  });

  tearDown(() {
    field.dispose();
    above.dispose();
    below.dispose();
    text.dispose();
  });

  /// A button, a multiline field like the crash report's, and a button: the dialog's layout.
  Future<void> pump(WidgetTester tester, {required bool wrapped, String value = ''}) async {
    text.text = value;
    Widget app = MaterialApp(
      home: Scaffold(
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(focusNode: above, onPressed: () {}, child: const Text('above')),
            TextField(focusNode: field, controller: text, minLines: 3, maxLines: 6),
            TextButton(focusNode: below, onPressed: () {}, child: const Text('Continue')),
          ],
        ),
      ),
    );
    if (wrapped) app = ArrowKeysLeaveTextField(child: app);
    await tester.pumpWidget(app);
    field.requestFocus();
    await tester.pump();
    text.selection = TextSelection.collapsed(offset: value.length);
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  testWidgets('without it, the down arrow never leaves the field', (tester) async {
    await pump(tester, wrapped: false, value: 'hang');
    for (var i = 0; i < 3; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(field.hasFocus, isTrue);
    expect(below.hasFocus, isFalse);
  });

  testWidgets('the down arrow at the end reaches the button under the field', (tester) async {
    await pump(tester, wrapped: true, value: 'hang');
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(below.hasFocus, isTrue);
  });

  testWidgets('an empty field lets the focus go at once, both ways', (tester) async {
    await pump(tester, wrapped: true);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(above.hasFocus, isTrue);

    // back in, and on through it to the button, the way a remote walks the dialog
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(field.hasFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(below.hasFocus, isTrue);
  });

  testWidgets('the arrows move the caret while it can move', (tester) async {
    await pump(tester, wrapped: true, value: 'one\ntwo');
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(field.hasFocus, isTrue);
    expect(text.selection.baseOffset, 6);

    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(field.hasFocus, isTrue);
    expect(text.selection.baseOffset, 2);

    // on the first line, up goes to the start, and then out of the field
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(field.hasFocus, isTrue);
    expect(text.selection.baseOffset, 0);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(above.hasFocus, isTrue);
  });

  testWidgets('left at the start and right at the end leave sideways', (tester) async {
    text.text = 'ab';
    await tester.pumpWidget(
      ArrowKeysLeaveTextField(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                TextButton(focusNode: above, onPressed: () {}, child: const Text('left')),
                Expanded(
                  child: TextField(focusNode: field, controller: text),
                ),
                TextButton(focusNode: below, onPressed: () {}, child: const Text('right')),
              ],
            ),
          ),
        ),
      ),
    );
    field.requestFocus();
    await tester.pump();
    text.selection = const TextSelection.collapsed(offset: 1);
    await tester.pump();

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(field.hasFocus, isTrue);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(below.hasFocus, isTrue);

    // back into the field, through its text, and out on the other side
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(field.hasFocus, isTrue);
    text.selection = const TextSelection.collapsed(offset: 1);
    await tester.pump();
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(field.hasFocus, isTrue);
    expect(text.selection.baseOffset, 0);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(above.hasFocus, isTrue);
  });

  testWidgets("in a dialog like the crash report's, down reaches its buttons", (tester) async {
    await tester.pumpWidget(
      ArrowKeysLeaveTextField(
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Hiddify crashed last time'),
                  content: SingleChildScrollView(
                    child: TextField(focusNode: field, controller: text, minLines: 3, maxLines: 6),
                  ),
                  actions: [
                    TextButton(onPressed: () {}, child: const Text('Later')),
                    FilledButton(focusNode: below, onPressed: () {}, child: const Text('Continue')),
                  ],
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    field.requestFocus();
    await tester.enterText(find.byType(TextField), 'it hung after import');
    await tester.pump();

    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(field.hasFocus, isFalse);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(below.hasFocus, isTrue);
  });

  testWidgets('shift with an arrow keeps selecting in the field', (tester) async {
    await pump(tester, wrapped: true, value: 'hang');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(field.hasFocus, isTrue);
  });
}
