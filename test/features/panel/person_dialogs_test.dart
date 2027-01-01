import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/panel/widget/person_dialogs.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The fields take what is typed, right after they open, and the buttons wait for something to save.
void main() {
  late _People people;

  Future<Object? Function()> open(WidgetTester tester, Widget dialog) async {
    people = _People();
    Object? answer;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          panelUsersNotifierProvider.overrideWith(() => people),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => ref.watch(translationsProvider).hasValue
                ? TextButton(
                    onPressed: () async => answer = await showDialog<Object>(context: context, builder: (_) => dialog),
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
    expect(tester.testTextInput.hasAnyClients, isTrue, reason: 'the field has the focus');
    return () => answer;
  }

  for (final name in ['سارا', 'Sara', 'Daniel']) {
    testWidgets('a person is added by name alone: $name', (tester) async {
      final answer = await open(tester, const PersonDialog());
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      tester.testTextInput.enterText(name);
      await tester.pump();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect((answer() as SingboxPanelUser?)?.name, name);
      expect(people.saved!.password.length, 16);
    });
  }

  testWidgets('a refusal of the core is shown, and the dialog stays', (tester) async {
    await open(tester, const PersonDialog());
    people.refusal = 'panel: two users are named "Sara"';
    tester.testTextInput.enterText('Sara');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('two users are named "Sara"'), findsOneWidget);
  });

  testWidgets('the internet address is read from what is pasted', (tester) async {
    final answer = await open(tester, const InternetAddressDialog(address: ''));
    tester.testTextInput.enterText('https://home.example.com:8443/');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(answer(), 'home.example.com');
  });
}

class _People extends PanelUsersNotifier {
  SingboxPanelUser? saved;
  String? refusal;

  @override
  Future<List<SingboxPanelUser>> build() async => const [];

  @override
  Future<SingboxPanelUser> save({String id = '', required String name, required String password}) async {
    if (refusal case final refusal?) throw _Refused(refusal);
    return saved = SingboxPanelUser(id: 'new', name: name, password: password);
  }
}

class _Refused implements Exception {
  const _Refused(this.message);
  final String message;
  @override
  String toString() => message;
}
