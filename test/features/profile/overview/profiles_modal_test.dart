import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/overview/profiles_modal.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Profiles extends ProfilesNotifier {
  _Profiles(this.profiles);
  final List<ProfileEntity> profiles;
  final moves = <(int, int)>[];

  @override
  Stream<List<ProfileEntity>> build() => Stream.value(profiles);

  @override
  Future<void> reorder(int oldIndex, int newIndex) async => moves.add((oldIndex, newIndex));
}

ProfileEntity _p(String id, {bool active = false}) =>
    ProfileEntity.local(id: id, active: active, name: id, lastUpdate: DateTime(2026));

void main() {
  // OS lab: "My order" could be chosen on a phone, but its list, this sheet, had no handles
  testWidgets('the sheet moves a profile by its handle, not the active one', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final notifier = _Profiles([_p('active', active: true), _p('A'), _p('B')]);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        profilesNotifierProvider.overrideWith(() => notifier),
      ],
    );
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ProfilesModal())),
      ),
    );
    await tester.pumpAndSettle();

    final handles = find.byIcon(Icons.drag_handle_rounded);
    expect(handles, findsNWidgets(2));
    final drag = await tester.startGesture(tester.getCenter(handles.first));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 12));
      await tester.pump(const Duration(milliseconds: 50));
    }
    // #3158: the dragged card lay on a square, raised surface that showed around it
    final behindCard = tester.widgetList<Material>(
      find.ancestor(
        of: find.ancestor(of: find.text('A'), matching: find.byType(Card)),
        matching: find.byType(Material),
      ),
    );
    expect(behindCard, isNotEmpty);
    expect(behindCard.where((m) => m.elevation > 0), isEmpty);
    await drag.up();
    await tester.pumpAndSettle();
    expect(notifier.moves, [(1, 2)]);
  });

  // #3201: the buttons lay over the last profile, most when a narrow screen puts them on two rows
  testWidgets('the buttons do not cover the last profile', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        profilesNotifierProvider.overrideWith(() => _Profiles([for (var i = 0; i < 12; i++) _p('P$i')])),
      ],
    );
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ProfilesModal())),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.drag(find.byType(ReorderableListView), const Offset(0, -150));
      await tester.pumpAndSettle();
    }
    final last = tester.getRect(find.ancestor(of: find.text('P11'), matching: find.byType(Card)).first);
    final sort = tester.getRect(
      find.ancestor(of: find.byIcon(Icons.sort_rounded), matching: find.bySubtype<FilledButton>()),
    );
    expect(last.bottom, lessThanOrEqualTo(sort.top));
  });
}
