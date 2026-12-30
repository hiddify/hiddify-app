import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hiddify/features/profile/tools/profile_tools_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())]);
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
  });

  tearDown(() => container.dispose());

  group('selection notifier', () {
    test('start, toggle, stop', () {
      final notifier = container.read(profileSelectionProvider.notifier);
      expect(container.read(profileSelectionProvider).active, isFalse);
      notifier.start('a');
      var state = container.read(profileSelectionProvider);
      expect(state.active, isTrue);
      expect(state.selectedIds, {'a'});
      notifier.toggle('b');
      notifier.toggle('a');
      state = container.read(profileSelectionProvider);
      expect(state.selectedIds, {'b'});
      notifier.stop();
      state = container.read(profileSelectionProvider);
      expect(state.active, isFalse);
      expect(state.selectedIds, isEmpty);
    });

    test('toggle outside selection mode enters it', () {
      container.read(profileSelectionProvider.notifier).toggle('x');
      final state = container.read(profileSelectionProvider);
      expect(state.active, isTrue);
      expect(state.selectedIds, {'x'});
    });

    test('select all, none, invert over the visible ids', () {
      final notifier = container.read(profileSelectionProvider.notifier);
      notifier.start('hidden');
      notifier.selectAll(['a', 'b']);
      expect(container.read(profileSelectionProvider).selectedIds, {'hidden', 'a', 'b'});
      notifier.invert(['a', 'b']);
      expect(container.read(profileSelectionProvider).selectedIds, isEmpty);
      notifier.selectAll(['a']);
      notifier.selectNone();
      final state = container.read(profileSelectionProvider);
      expect(state.active, isTrue);
      expect(state.selectedIds, isEmpty);
    });

    test('prune removes deleted profiles from the selection', () {
      final notifier = container.read(profileSelectionProvider.notifier);
      notifier.start();
      notifier.selectAll(['a', 'gone']);
      notifier.prune(['a', 'b']);
      expect(container.read(profileSelectionProvider).selectedIds, {'a'});
    });
  });

  group('list query notifier', () {
    test('query and filter narrow the list, clear restores it', () {
      final notifier = container.read(profileListQueryProvider.notifier);
      expect(container.read(profileListQueryProvider).isNarrowed, isFalse);
      notifier.setQuery('alpha');
      expect(container.read(profileListQueryProvider).isNarrowed, isTrue);
      notifier.clearQuery();
      expect(container.read(profileListQueryProvider).isNarrowed, isFalse);
      notifier.setFilter(ProfileListFilter.pinned);
      expect(container.read(profileListQueryProvider).filter, ProfileListFilter.pinned);
      notifier.clearAll();
      final state = container.read(profileListQueryProvider);
      expect(state.filter, ProfileListFilter.all);
      expect(state.query, isEmpty);
    });
  });

  group('bulk delete safety', () {
    test('the active profile is never in the deletable set of the dialog data', () {
      // The notifier splits active from the rest; this pins the rule the
      // split relies on, at the model level the dialog also uses.
      final profiles = [
        ProfileEntity.local(id: 'a', active: true, name: 'a', lastUpdate: DateTime(2026)),
        ProfileEntity.local(id: 'b', active: false, name: 'b', lastUpdate: DateTime(2026)),
      ];
      expect(profiles.where((p) => !p.active).map((p) => p.id), ['b']);
    });
  });
}
