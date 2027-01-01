import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/panel/widget/panel_prompts.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final t = AppLocale.en.buildSync();
  final text = t.pages.settings.panel;

  test('the port is taken only when the core says so of the port in use', () {
    final status = PanelStatusResponse(pageError: 'in use', pagePort: 12342, freePagePort: 12345);
    expect(pagePortTaken(status, 12342), isTrue);
    expect(pagePortTaken(status, 12345), isFalse, reason: 'changed meanwhile');
    expect(pagePortTaken(PanelStatusResponse(), 12342), isFalse);
    expect(pagePortTaken(null, 12342), isFalse);
  });

  testWidgets('the prompt tells why, proposes a free port and takes no port of this device', (tester) async {
    int? answer;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translationsProvider.overrideWith((ref) => t)],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => ref.watch(translationsProvider).hasValue
                ? TextButton(
                    onPressed: () async => answer = await showDialog<int>(
                      context: context,
                      builder: (_) =>
                          const PagePortDialog(port: 12342, taken: true, suggestion: 12345, used: {12342, 12343}),
                    ),
                    child: const Text('open'),
                  )
                : const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(text.pagePortTaken(port: 12342)), findsOneWidget);
    expect(find.text('12345'), findsOneWidget);

    bool canSave() => tester.widget<FilledButton>(find.byType(FilledButton)).onPressed != null;
    for (final (input, valid) in [('12343', false), ('0', false), ('', false), ('70000', false), ('12350', true)]) {
      await tester.enterText(find.byType(TextField), input);
      await tester.pump();
      expect(canSave(), valid, reason: input);
    }
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(answer, 12350);
  });
}
