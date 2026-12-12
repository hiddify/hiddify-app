import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves a fixed profile list (active/pinned first, as the real DAO orders them)
/// and records the order [ProfilesNotifier.reorder] saves.
class _Repo implements ProfileRepository {
  _Repo(this._profiles);
  final List<ProfileEntity> _profiles;
  List<String>? recorded;

  @override
  Stream<Either<ProfileFailure, List<ProfileEntity>>> watchAll({
    ProfilesSort sort = ProfilesSort.lastUpdate,
    SortMode sortMode = SortMode.ascending,
  }) => Stream.value(right(List.of(_profiles)));

  @override
  TaskEither<ProfileFailure, Unit> reorder(List<String> orderedIds) {
    recorded = orderedIds;
    return TaskEither.right(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProfileEntity _p(String id, {bool active = false, bool pinned = false}) =>
    ProfileEntity.remote(id: id, active: active, pinned: pinned, name: id, url: 'u', lastUpdate: DateTime(2026));

Future<List<String>?> _drag(List<ProfileEntity> profiles, int oldIndex, int newIndex) async {
  SharedPreferences.setMockInitialValues({});
  final repo = _Repo(profiles);
  final container = ProviderContainer(
    overrides: [
      profileRepositoryProvider.overrideWith((ref) => repo),
      translationsProvider.overrideWith((ref) => AppLocale.en.build()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sharedPreferencesProvider.future);
  await container.read(profileRepositoryProvider.future);
  container.listen(profilesNotifierProvider, (_, _) {});

  // what ReorderableListView.onReorderItem reports for this drag: newIndex is
  // already the dragged profile's final index in the full list
  await container.read(profilesNotifierProvider.notifier).reorder(oldIndex, newIndex);
  return repo.recorded;
}

void main() {
  final withPinned = [_p('active', active: true), _p('pin', pinned: true), _p('A'), _p('B'), _p('C')];

  test('dragging the last profile up moves it to the front of the movable profiles', () async {
    expect(await _drag(withPinned, 4, 2), ['active', 'pin', 'C', 'A', 'B']);
  });

  test('dragging the first movable profile to the bottom moves it last', () async {
    expect(await _drag(withPinned, 2, 4), ['active', 'pin', 'B', 'C', 'A']);
  });

  test('dragging above the movable profiles stops at their front', () async {
    expect(await _drag(withPinned, 4, 0), ['active', 'pin', 'C', 'A', 'B']);
  });

  test('dragging a pinned profile saves nothing', () async {
    expect(await _drag(withPinned, 1, 3), isNull);
  });

  test('with nothing pinned, indices are the list indices', () async {
    final plain = [_p('A'), _p('B'), _p('C'), _p('D')];
    expect(await _drag(plain, 2, 0), ['C', 'A', 'B', 'D']);
    expect(await _drag(plain, 0, 2), ['B', 'C', 'A', 'D']);
  });
}
