import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The summary of an update run deletes the profiles as they were when it began: by then another
/// one may be active.
class _Repo implements ProfileRepository {
  _Repo(this.stored);
  final Map<String, ProfileEntity> stored;
  final deleted = <(String, bool)>[];
  ProfileFailure? failure;

  @override
  Stream<Either<ProfileFailure, List<ProfileEntity>>> watchAll({
    ProfilesSort sort = ProfilesSort.lastUpdate,
    SortMode sortMode = SortMode.ascending,
  }) => Stream.value(right(stored.values.toList()));

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id) => TaskEither.right(stored[id]);

  @override
  TaskEither<ProfileFailure, Unit> deleteById(String id) => TaskEither(() async {
    if (failure case final failure?) return left(failure);
    final isActive = stored[id]!.active;
    deleted.add((id, isActive));
    stored.remove(id);
    // as the DAO: another one becomes the active one
    final next = stored.values.firstOrNull;
    if (isActive && next != null) stored[next.id] = next.copyWith(active: true);
    return right(unit);
  });

  @override
  TaskEither<ProfileFailure, Unit> setUserOverride(String id, UserOverride userOverride) => TaskEither(() async {
    stored[id] = stored[id]!.copyWith(userOverride: userOverride);
    return right(unit);
  });

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getActiveProfile() =>
      TaskEither(() async => right(stored.values.where((p) => p.active).firstOrNull));

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Connection extends ConnectionNotifier {
  int aborted = 0;

  @override
  Stream<ConnectionStatus> build() => const Stream.empty();

  @override
  Future<void> abortConnection() async => aborted++;

  final reconnected = <ProfileEntity?>[];

  @override
  Future<void> reconnect(ProfileEntity? profile, {bool restart = false}) async => reconnected.add(profile);
}

/// Has not heard of the deletion yet: it still has the profile active before it.
class _Active extends ActiveProfile {
  _Active(this.before);
  final ProfileEntity? before;

  @override
  Stream<ProfileEntity?> build() => Stream.value(before);
}

class _Toasts implements InAppNotificationController {
  int success = 0;

  @override
  void showSuccessToast(String message, {ToastAction? action}) => success++;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Dialogs extends DialogNotifier {
  final failures = <PresentableError>[];

  @override
  void build() {}

  @override
  Future<void> showCustomAlertFromErr(PresentableError err) async => failures.add(err);
}

ProfileEntity _p(String id, {required bool active}) =>
    ProfileEntity.remote(id: id, active: active, name: id, url: 'u', lastUpdate: DateTime(2026));

void main() {
  late _Repo repo;
  late _Connection connection;
  late _Toasts toasts;
  late _Dialogs dialogs;
  late ProviderContainer container;

  Future<ProfilesNotifier> setUpWith(List<ProfileEntity> now) async {
    SharedPreferences.setMockInitialValues({});
    repo = _Repo({for (final p in now) p.id: p});
    connection = _Connection();
    toasts = _Toasts();
    dialogs = _Dialogs();
    container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        connectionNotifierProvider.overrideWith(() => connection),
        activeProfileProvider.overrideWith(() => _Active(now.where((p) => p.active).firstOrNull)),
        inAppNotificationControllerProvider.overrideWithValue(toasts),
        dialogNotifierProvider.overrideWith(() => dialogs),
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

  // #3211
  test('one profile that cannot be deleted tells why, not that it was deleted', () async {
    final notifier = await setUpWith([_p('A', active: false)]);
    repo.failure = const ProfileFailure.unexpected('disk I/O error');
    await notifier.deleteProfile(_p('A', active: false));
    expect(dialogs.failures, hasLength(1));
    expect(toasts.success, 0);

    repo.failure = null;
    await notifier.deleteProfile(_p('A', active: false));
    expect(dialogs.failures, hasLength(1));
    expect(toasts.success, 1);
  });

  test('a profile deleted meanwhile is left alone', () async {
    final notifier = await setUpWith([_p('B', active: true)]);
    await notifier.deleteProfiles([_p('A', active: true)]);
    expect(repo.deleted, isEmpty);
    expect(connection.aborted, 0);
  });

  // hiddify-app#3085: the hop kept the id of the deleted profile, and the core failed to open its config
  test('a hop that used the deleted active profile takes the one active now', () async {
    final notifier = await setUpWith([_p('A', active: true), _p('B', active: false)]);
    await container.read(ConfigOptions.unblockerProfileId.notifier).update('A');
    await container.read(ConfigOptions.extraSecurityProfileId.notifier).update('A');
    await notifier.deleteProfiles([_p('A', active: true)]);
    expect(container.read(ConfigOptions.unblockerProfileId), 'B');
    expect(container.read(ConfigOptions.extraSecurityProfileId), 'B');
  });

  // #3133
  test("the profiles whose own hop was the deleted one take the settings' hop", () async {
    const own = UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'A', keepTop: 7);
    final notifier = await setUpWith([
      _p('A', active: false),
      _p('B', active: true).copyWith(userOverride: own),
      _p('C', active: false).copyWith(userOverride: own.copyWith(chain: ChainStatus.off)),
      _p('D', active: false).copyWith(userOverride: own.copyWith(chainProfileId: 'B')),
    ]);
    await notifier.deleteProfiles([_p('A', active: false)]);
    expect(repo.stored['B']!.userOverride, const UserOverride(chain: ChainStatus.unblocker, keepTop: 7));
    expect(repo.stored['C']!.userOverride, const UserOverride(chain: ChainStatus.off, keepTop: 7));
    expect(repo.stored['D']!.userOverride!.chainProfileId, 'B');
    expect(connection.reconnected.single?.id, 'B', reason: 'the running chain lost its hop');
  });

  test('a hop that used the only profile has none after it is deleted', () async {
    final notifier = await setUpWith([_p('A', active: true)]);
    await container.read(ConfigOptions.unblockerProfileId.notifier).update('A');
    await notifier.deleteProfiles([_p('A', active: true)]);
    expect(container.read(ConfigOptions.unblockerProfileId), isNull);
  });
}
