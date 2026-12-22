import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The summary of an update run deletes the profiles as they were when it began: by then another
/// one may be active.
class _Repo implements ProfileRepository {
  _Repo(this.stored);
  final Map<String, ProfileEntity> stored;
  final deleted = <(String, bool)>[];

  @override
  Stream<Either<ProfileFailure, List<ProfileEntity>>> watchAll({
    ProfilesSort sort = ProfilesSort.lastUpdate,
    SortMode sortMode = SortMode.ascending,
  }) => Stream.value(right(stored.values.toList()));

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id) => TaskEither.right(stored[id]);

  @override
  TaskEither<ProfileFailure, Unit> deleteById(String id, bool isActive) => TaskEither(() async {
    deleted.add((id, isActive));
    stored.remove(id);
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Connection extends ConnectionNotifier {
  int aborted = 0;

  @override
  Stream<ConnectionStatus> build() => const Stream.empty();

  @override
  Future<void> abortConnection() async => aborted++;
}

class _Active extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

class _Toasts implements InAppNotificationController {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

ProfileEntity _p(String id, {required bool active}) =>
    ProfileEntity.remote(id: id, active: active, name: id, url: 'u', lastUpdate: DateTime(2026));

void main() {
  late _Repo repo;
  late _Connection connection;

  Future<ProfilesNotifier> setUpWith(List<ProfileEntity> now) async {
    SharedPreferences.setMockInitialValues({});
    repo = _Repo({for (final p in now) p.id: p});
    connection = _Connection();
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        connectionNotifierProvider.overrideWith(() => connection),
        activeProfileProvider.overrideWith(_Active.new),
        inAppNotificationControllerProvider.overrideWithValue(_Toasts()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(profileRepositoryProvider.future);
    await container.read(translationsProvider.future);
    container.listen(profilesNotifierProvider, (_, _) {});
    container.listen(activeProfileProvider, (_, _) {});
    container.listen(connectionNotifierProvider, (_, _) {});
    return container.read(profilesNotifierProvider.notifier);
  }

  test("deleting a profile that was active does not disconnect the one active now", () async {
    final notifier = await setUpWith([_p('A', active: false), _p('B', active: true)]);
    await notifier.deleteProfiles([_p('A', active: true)]);
    expect(repo.deleted, [('A', false)]);
    expect(connection.aborted, 0);
  });

  test('deleting a profile made active since disconnects it and lets another one be active', () async {
    final notifier = await setUpWith([_p('A', active: true), _p('B', active: false)]);
    await notifier.deleteProfiles([_p('A', active: false)]);
    expect(repo.deleted, [('A', true)]);
    expect(connection.aborted, 1);
  });

  test('a profile deleted meanwhile is left alone', () async {
    final notifier = await setUpWith([_p('B', active: true)]);
    await notifier.deleteProfiles([_p('A', active: true)]);
    expect(repo.deleted, isEmpty);
    expect(connection.aborted, 0);
  });
}
