import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/overview/settings_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _FakeBottomSheets extends BottomSheetsNotifier {
  int addProfileCalls = 0;

  @override
  Future<void> showAddProfile({String? url, bool triggeredByDeepLink = false, bool paste = false}) async =>
      addProfileCalls++;
}

/// The Chain entry in Settings: a new install has no profile, and the entry must still be there
/// (issue 2743), telling the user to add a profile instead of disappearing.
void main() {
  late Translations t;
  late _FakeBottomSheets sheets;

  setUp(() async {
    t = await AppLocale.en.build();
    sheets = _FakeBottomSheets();
  });

  Future<GoRouter> show(WidgetTester tester, {required bool hasProfile}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: ChainSection()),
          routes: [
            GoRoute(name: 'chainOptions', path: 'chain-options', builder: (_, _) => const Text('chain page')),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => t),
          hasAnyProfileProvider.overrideWith((ref) => Stream.value(hasProfile)),
          bottomSheetsNotifierProvider.overrideWith(() => sheets),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('without a profile the entry is listed and opens the add-profile sheet', (tester) async {
    final router = await show(tester, hasProfile: false);
    expect(find.text(t.pages.settings.chain.title), findsOneWidget);
    expect(find.text(t.pages.settings.chain.needProfile), findsOneWidget);
    expect(find.text(t.pages.settings.chain.subtitle), findsNothing);

    await tester.tap(find.text(t.pages.settings.chain.title));
    await tester.pumpAndSettle();
    expect(sheets.addProfileCalls, 1);
    expect(router.state.matchedLocation, '/');
  });

  testWidgets('with a profile the entry opens the chain page', (tester) async {
    final router = await show(tester, hasProfile: true);
    expect(find.text(t.pages.settings.chain.subtitle), findsOneWidget);
    expect(find.text(t.pages.settings.chain.needProfile), findsNothing);

    await tester.tap(find.text(t.pages.settings.chain.title));
    await tester.pumpAndSettle();
    expect(sheets.addProfileCalls, 0);
    expect(router.state.matchedLocation, '/chain-options');
  });
}
