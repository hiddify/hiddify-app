import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/widget/proxy_tile.dart';
import 'package:hiddify/features/proxy/widget/transfer_check.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // hiddify-app #3157: the row says whether the automatic speed check ran on the proxy
  Future<void> show(WidgetTester tester, TransferCheck? check) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          sharedPreferencesProvider.overrideWith((ref) => preferences),
          activeProfileProvider.overrideWithBuild((ref, notifier) => Stream.value(null)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ProxyTile(
              OutboundInfo(tag: 'p', tagDisplay: 'p', type: 'VLESS', urlTestDelay: 120, transferCheck: check),
              selected: false,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final at = Int64(DateTime(2026, 12, 29, 14, 5).millisecondsSinceEpoch);
  String tooltip(WidgetTester tester) => tester
      .widget<Tooltip>(find.descendant(of: find.byType(TransferCheckBadge), matching: find.byType(Tooltip)))
      .message!;

  testWidgets('a proxy that passed the check is marked, with the time it took', (tester) async {
    await show(tester, TransferCheck(passed: true, timeMs: 1240, at: at));
    expect(tooltip(tester), startsWith('Automatic speed check · Passed in 1.2 s · '));
    expect(tooltip(tester), contains('2:05'));
  });

  testWidgets('a proxy that failed the check is marked in the error color', (tester) async {
    await show(tester, TransferCheck(at: at));
    expect(tooltip(tester), startsWith('Automatic speed check · Failed · '));
    final icon = tester.widget<Icon>(find.byIcon(Icons.speed_rounded));
    expect(icon.color, Theme.of(tester.element(find.byType(ProxyTile))).colorScheme.error);
  });

  testWidgets('a proxy that was not checked has no mark', (tester) async {
    await show(tester, null);
    expect(find.byType(TransferCheckBadge), findsNothing);
  });
}
