import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/features/profile/details/json_editor.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('JSON digits keep their code font in the tree and text editors', (tester) async {
    const data = {'key123': '0123456789', 'port': 10443, 'label': 'فارسی ۱۲۳'};
    dynamic edited;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Shabnam'),
        home: Scaffold(
          body: JsonEditor(json: jsonEncode(data), onChanged: (value) => edited = value),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final text in ['key123', '0123456789', '10443', 'فارسی ۱۲۳']) {
      expect(tester.widget<Text>(find.text(text)).style?.fontFamily, 'monospace');
    }

    await tester.tap(find.byTooltip('Change editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    final field = find.byType(EditableText);
    final editor = tester.widget<EditableText>(field);
    expect(editor.style.fontFamily, 'monospace');
    expect(jsonDecode(editor.controller.text), data);

    final updated = {...data, 'port': 20443};
    await tester.enterText(field, jsonEncode(updated));
    await tester.pump(const Duration(milliseconds: 501));
    expect(edited, updated);
  });

  testWidgets('a text of digits stays a text, and a number a number', (tester) async {
    dynamic edited;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JsonEditor(json: '{"short_id": "01234567", "port": 443}', onChanged: (value) => edited = value),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // only looked at
    await tester.tap(find.text('01234567'));
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 501));
    expect(edited, {'short_id': '01234567', 'port': 443});
    await tester.tap(find.text('443'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '8443');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 501));
    expect(edited, {'short_id': '01234567', 'port': 8443});
  });

  testWidgets('what was typed last is there at once when it is asked for', (tester) async {
    dynamic edited;
    final controller = JsonEditorController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JsonEditor(controller: controller, json: '{"note": "old"}', onChanged: (value) => edited = value),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('old'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'new');
    var fine = tester.runAsync(controller.flush);
    await tester.pump();
    expect(await fine, isTrue);
    expect(edited, {'note': 'new'});

    await tester.tap(find.byTooltip('Change editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '{"note": ');
    fine = tester.runAsync(controller.flush);
    await tester.pump();
    expect(await fine, isFalse, reason: 'no JSON');
    expect(edited, {'note': 'new'});
  });

  // Done did nothing from then on, whatever was edited after the mistake
  testWidgets('a typing mistake is gone with the text it was in', (tester) async {
    dynamic edited;
    final controller = JsonEditorController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JsonEditor(controller: controller, json: '{"note": "old"}', onChanged: (value) => edited = value),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> show(String editor) async {
      await tester.tap(find.byTooltip('Change editor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(editor).last);
      await tester.pumpAndSettle();
    }

    Future<bool?> flush() async {
      final fine = tester.runAsync(controller.flush);
      await tester.pump();
      return fine;
    }

    // the switch comes before the editor has read what was typed, or after
    for (final wait in [Duration.zero, const Duration(milliseconds: 501)]) {
      await show('Text');
      await tester.enterText(find.byType(EditableText), '{"note": "old",,}');
      await tester.pump(wait);
      await show('Tree');
      expect(await flush(), isTrue);
    }
    await tester.tap(find.text('old'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'new');
    expect(await flush(), isTrue);
    expect(edited, {'note': 'new'});

    await show('Text');
    await tester.enterText(find.byType(EditableText), '{"note": ');
    await tester.pump(const Duration(milliseconds: 501));
    await tester.tap(find.byTooltip('Format'));
    await tester.pumpAndSettle();
    expect(await flush(), isTrue);
    expect(edited, {'note': 'new'});
  });

  final appTheme = AppTheme(AppThemeMode.system, null);
  for (final (name, theme) in [('light', appTheme.lightTheme(null)), ('dark', appTheme.darkTheme(null))]) {
    testWidgets('the header and the search field are readable in the $name theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: JsonEditor(json: '{"key": "value"}', onChanged: (_) {}),
          ),
        ),
      );

      final search = find.byType(EditableText);
      final searchBox = tester.widget<ColoredBox>(
        find.ancestor(of: search, matching: find.byType(ColoredBox)).first,
      );
      expect(_contrast(tester.widget<EditableText>(search).style.color!, searchBox.color), greaterThan(4.5));

      final title = find.text('Config Editor:  ');
      final header = tester.widget<DecoratedBox>(
        find.ancestor(of: title, matching: find.byType(DecoratedBox)).first,
      );
      final titleColor = DefaultTextStyle.of(tester.element(title)).style.color!;
      expect(_contrast(titleColor, (header.decoration as BoxDecoration).color!), greaterThan(4.5));
    });
  }

  testWidgets('the text editor opens from the phone header after a search', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JsonEditor(json: '{"key": "value"}', onChanged: (_) {}),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'key');
    await tester.pump(const Duration(milliseconds: 501));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Change editor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Format').hitTestable(), findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, contains('"key": "value"'));
  });

  testWidgets('a choice in the editor menu counts when the screen widened while it was open', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JsonEditor(json: '{"key": "value"}', onChanged: (_) {}),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Change editor'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(900, 400);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Format'), findsOneWidget);
  });

  testWidgets('on a phone the search has its own row, and keeps its text when the screen widens', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JsonEditor(json: '{"key": "value"}', onChanged: (_) {}),
        ),
      ),
    );

    await tester.enterText(find.byType(EditableText), 'key');
    await tester.pump(const Duration(milliseconds: 501));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('1 results'), findsOneWidget);
    for (final tooltip in ['Next', 'Previous', 'Expand All', 'Collapse All', 'Copy']) {
      expect(find.byTooltip(tooltip).hitTestable(), findsOneWidget, reason: tooltip);
    }

    tester.view.physicalSize = const Size(900, 400);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'key');
    expect(tester.getCenter(find.byTooltip('Next')).dy, tester.getCenter(find.byTooltip('Copy')).dy);
  });
}

/// The WCAG contrast ratio of two opaque colors.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}
