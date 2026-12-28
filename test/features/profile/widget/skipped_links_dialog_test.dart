import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/profile/widget/skipped_links_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // hiddify-core#284: only the first reason was shown
  testWidgets('every config that could not be read is listed with its number, name and reason', (tester) async {
    final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())]);
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    const SkippedLinks skipped = (
      count: 5,
      reason: 'vless:// parse fm: unexpected end of JSON input',
      links: [
        (file: null, number: 45, name: 'پترنیها 2', reason: 'vless:// parse fm: unexpected end of JSON input'),
        (file: 'b.txt', number: 7, name: '', reason: 'hysteria2:// unknown obfs type: x'),
        (file: null, number: 0, name: 'wg', reason: 'not supported: wireguard'),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SkippedLinksDialog(skipped: skipped))),
      ),
    );
    await tester.pump();
    expect(find.text('Configs that couldn’t be read: 5'), findsOneWidget);
    expect(find.text('#45 پترنیها 2'), findsOneWidget);
    expect(find.text('vless:// parse fm: unexpected end of JSON input'), findsOneWidget);
    expect(find.text('b.txt #7'), findsOneWidget);
    expect(find.text('hysteria2:// unknown obfs type: x'), findsOneWidget);
    expect(find.text('not supported: wireguard'), findsOneWidget);
    expect(find.text('wg'), findsOneWidget);
    expect(find.textContaining('#0'), findsNothing);
    expect(find.text('+2'), findsOneWidget);
  });
}
