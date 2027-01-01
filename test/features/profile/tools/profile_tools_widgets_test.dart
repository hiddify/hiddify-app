import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hiddify/features/profile/tools/profile_tools_notifier.dart';
import 'package:hiddify/features/profile/tools/profile_tools_widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProfileEntity _remote(String id, {bool active = false, SubscriptionInfo? subInfo}) => ProfileEntity.remote(
  id: id,
  active: active,
  name: id,
  url: 'https://example.com/$id',
  lastUpdate: DateTime(2026),
  subInfo: subInfo,
);

Future<ProviderContainer> _pump(WidgetTester tester, Widget child, {AppLocale locale = AppLocale.en}) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => locale.build())]);
  addTearDown(container.dispose);
  await tester.runAsync(() => container.read(translationsProvider.future));
  await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return container;
}

void main() {
  testWidgets('tools bar shows search and filter chips with counts', (tester) async {
    final profiles = [_remote('a'), _remote('b')];
    await _pump(tester, ProfileListToolsBar(counts: profileFilterCounts(profiles, DateTime(2026))));
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('All (2)'), findsOneWidget);
    expect(find.text('Subscriptions (2)'), findsOneWidget);
    expect(find.text('Files (0)'), findsOneWidget);
  });

  testWidgets('tools bar in Persian', (tester) async {
    await _pump(tester, const ProfileListToolsBar(counts: {ProfileListFilter.all: 1}), locale: AppLocale.fa);
    expect(find.text('همه (1)'), findsOneWidget);
  });

  testWidgets('selection bar counts and disables actions with no selection', (tester) async {
    final profiles = [_remote('a'), _remote('b')];
    final container = await _pump(tester, ProfileSelectionBar(visible: profiles, all: profiles));
    container.read(profileSelectionProvider.notifier).start();
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('0 selected'), findsOneWidget);
    final delete = tester.widget<OutlinedButton>(
      find.ancestor(of: find.text('Delete'), matching: find.byType(OutlinedButton)),
    );
    expect(delete.onPressed, isNull);

    await tester.tap(find.text('All'));
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('2 selected'), findsOneWidget);
    expect(container.read(profileSelectionProvider).selectedIds, {'a', 'b'});

    await tester.tap(find.text('Invert'));
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('0 selected'), findsOneWidget);
  });

  testWidgets('bulk delete dialog names profiles and keeps the active one', (tester) async {
    final profiles = [_remote('activeOne', active: true), _remote('other')];
    await _pump(tester, BulkDeleteDialog(profiles: profiles));
    expect(find.textContaining('activeOne'), findsWidgets);
    expect(find.textContaining('will be kept'), findsOneWidget);
  });

  testWidgets('health badge shows for expired, hides for healthy', (tester) async {
    final expired = _remote(
      'old',
      subInfo: SubscriptionInfo(upload: 0, download: 0, total: 100, expire: DateTime(2020)),
    );
    await _pump(tester, ProfileHealthBadge(profile: expired));
    expect(find.text('Expired'), findsOneWidget);

    await _pump(tester, ProfileHealthBadge(profile: _remote('fine')));
    expect(find.text('Expired'), findsNothing);
  });

  testWidgets('empty state offers clearing the filters', (tester) async {
    final container = await _pump(tester, const ProfileListEmpty());
    container.read(profileListQueryProvider.notifier).setFilter(ProfileListFilter.expired);
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No profiles match'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
    expect(container.read(profileListQueryProvider).filter, ProfileListFilter.all);
  });
}
