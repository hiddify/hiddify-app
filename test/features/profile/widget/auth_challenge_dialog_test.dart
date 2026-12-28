import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/widget/auth_challenge_dialog.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<List<Map<String, String>?>> _open(
  WidgetTester tester,
  AuthChallenge challenge, {
  Future<void>? withdrawn,
}) async {
  final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())]);
  addTearDown(container.dispose);
  await container.read(translationsProvider.future);
  final popped = <Map<String, String>?>[];
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => popped.add(
              await showDialog<Map<String, String>>(
                context: context,
                builder: (_) =>
                    AuthChallengeDialog(title: 'Sign in', name: 'office', challenge: challenge, withdrawn: withdrawn),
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
  return popped;
}

void main() {
  testWidgets('the form of the server is shown and answered by the keys of its fields', (tester) async {
    final popped = await _open(
      tester,
      AuthChallenge(
        id: '2',
        message: 'Please enter your OTP password.',
        error: 'Wrong code',
        fields: [
          AuthField(key: 'main:username:0', name: 'username', label: 'Username:', kind: 'text', value: 'alice'),
          AuthField(key: 'main:password:1', name: 'password', label: 'Password:', kind: 'password'),
          AuthField(
            key: 'main:group:2',
            name: 'group',
            label: 'GROUP:',
            kind: 'select',
            value: 'staff',
            options: [
              AuthChoice(value: 'staff', label: 'Staff'),
              AuthChoice(value: 'guest'),
            ],
          ),
        ],
      ),
    );
    expect(find.text('Please enter your OTP password.'), findsOneWidget);
    expect(find.text('Wrong code'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Staff'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.text('Staff'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('guest').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(popped, [
      {'main:username:0': 'alice', 'main:password:1': '123456', 'main:group:2': 'guest'},
    ]);
  });

  testWidgets('a field may stay empty: the server says what it wants', (tester) async {
    final popped = await _open(
      tester,
      AuthChallenge(
        id: '1',
        fields: [
          AuthField(key: 'c', name: 'password', label: 'Code:', kind: 'password'),
          AuthField(key: 'd', name: 'domain', label: 'Domain:', kind: 'text'),
        ],
      ),
    );
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(popped, [
      {'c': '123456', 'd': ''},
    ]);
  });

  testWidgets('it closes when the login it asks for is gone', (tester) async {
    final withdrawn = Completer<void>();
    final popped = await _open(tester, AuthChallenge(id: '1', message: 'Code?'), withdrawn: withdrawn.future);
    withdrawn.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AuthChallengeDialog), findsNothing);
    expect(popped, [null]);
  });

  testWidgets('a form with only a message is gone on with, and cancelling answers nothing', (tester) async {
    final challenge = AuthChallenge(id: '1', message: 'Approve the sign-in on your phone');
    var popped = await _open(tester, challenge);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(popped, [<String, String>{}]);

    popped = await _open(tester, challenge);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(popped, [null]);
  });
}
