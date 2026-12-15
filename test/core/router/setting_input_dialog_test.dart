import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_input_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // the dialog's result, and whether it has closed
  late String? result;
  late bool closed;

  Future<Translations> open(WidgetTester tester, {required bool Function(String) validator}) async {
    closed = false;
    result = null;
    final container = ProviderContainer(
      overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())],
    );
    addTearDown(container.dispose);
    final t = await container.read(translationsProvider.future);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<String>(
                  context: context,
                  builder: (_) => SettingInputDialog<String>(title: 'Name', initialValue: '', validator: validator),
                );
                closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return t;
  }

  Future<void> ok(WidgetTester tester) async {
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('a refused value keeps the dialog open and says so', (tester) async {
    final t = await open(tester, validator: (value) => value == 'good');
    await tester.enterText(find.byType(TextFormField), 'bad');
    await ok(tester);

    expect(closed, isFalse);
    expect(find.text(t.common.invalidValue), findsOneWidget);

    // typing again clears the message, and a valid value closes the dialog with it
    await tester.enterText(find.byType(TextFormField), 'good');
    await tester.pump();
    expect(find.text(t.common.invalidValue), findsNothing);
    await ok(tester);

    expect(closed, isTrue);
    expect(result, 'good');
  });
}
