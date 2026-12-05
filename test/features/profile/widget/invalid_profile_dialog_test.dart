import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hiddify/features/profile/widget/invalid_profile_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // hiddify-app#2689: the dialog says what was received instead of a config, and its details show
  // the headers and the content the server sent
  testWidgets('a web page at the link: says so, and the details show its headers and content', (tester) async {
    final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())]);
    addTearDown(container.dispose);
    final t = await container.read(translationsProvider.future);
    const reason = 'unable to determine config format: the content is a web page (HTML), not a subscription';
    final received = ReceivedSubscription(
      body: utf8.encode('<html><body>Please sign in</body></html>'),
      headers: {'content-type': 'text/html', 'server': 'nginx'},
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: InvalidProfileDialog(
              failure: const ProfileFailure.invalidConfig(reason) as ProfileInvalidConfigFailure,
              received: received,
              action: t.pages.profiles.msg.add.failure,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(t.errors.profiles.content.html.title), findsOneWidget);
    expect(find.text(reason), findsOneWidget);
    expect(find.textContaining('Please sign in'), findsNothing, reason: 'folded away until asked');

    await tester.tap(find.text(t.errors.download.details));
    await tester.pumpAndSettle();
    expect(find.text('content-type: text/html\nserver: nginx'), findsOneWidget);
    expect(find.text('<html><body>Please sign in</body></html>'), findsOneWidget);
    expect(find.text(t.errors.profiles.content.copy), findsOneWidget);
  });
}
