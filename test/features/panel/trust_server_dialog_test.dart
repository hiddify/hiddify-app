import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/panel/widget/trust_server_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A server whose key is another one than before must not look like one that is new.
void main() {
  for (final changed in [false, true]) {
    testWidgets('changed: $changed', (tester) async {
      final t = AppLocale.en.buildSync();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [translationsProvider.overrideWith((ref) => t)],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) => ref.watch(translationsProvider).hasValue
                  ? TrustServerDialog(host: '192.168.1.5', certificateKey: 'ab' * 32, changed: changed)
                  : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final warning = find.text(t.pages.profiles.credentials.trustChangedMsg(name: '192.168.1.5'));
      expect(warning, changed ? findsOneWidget : findsNothing);
      expect(find.byIcon(Icons.gpp_maybe_rounded), changed ? findsOneWidget : findsNothing);
    });
  }
}
