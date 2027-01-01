import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Holds every update until [finish] is called, and counts them.
class _Repo implements ProfileRepository {
  final pending = Completer<Either<ProfileFailure, Unit>>();
  var updates = 0;

  void finish(Either<ProfileFailure, Unit> result) => pending.complete(result);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #upsertRemote) throw UnimplementedError();
    return TaskEither<ProfileFailure, Unit>(() {
      updates++;
      return pending.future;
    });
  }
}

/// A subscription whose update brings the header `block-quic`.
class _StoredRepo implements ProfileRepository {
  _StoredRepo(this.profile);

  RemoteProfileEntity profile;

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id) => TaskEither(() async => right(profile));

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #upsertRemote) throw UnimplementedError();
    return TaskEither<ProfileFailure, Unit>(() async {
      profile = profile.copyWith(populatedHeaders: {'block-quic': 'off'});
      return right(unit);
    });
  }
}

class _Active extends ActiveProfile {
  _Active(this.profile);

  final ProfileEntity profile;

  @override
  Stream<ProfileEntity?> build() => Stream.value(profile);
}

class _Connection extends ConnectionNotifier {
  final reconnected = <ProfileEntity?>[];

  @override
  Stream<ConnectionStatus> build() => Stream.value(const ConnectionStatus.connected());

  @override
  Future<void> reconnect(ProfileEntity? profile, {bool restart = false}) async => reconnected.add(profile);
}

class _Dialogs extends DialogNotifier {
  final failures = <Object>[];

  @override
  void build() {}

  @override
  Future<void> showDownloadFailure(ProfileDownloadFailure failure, {String? action, ProfileEntity? gone}) async =>
      failures.add(failure);
}

class _Haptic extends HapticService {
  @override
  bool build() => false;

  @override
  Future<void> lightImpact() async {}
}

void main() {
  // #3211: a tap while "update all" had the profile showed nothing, whatever came of it
  test("the user's own update of a profile a bulk one has tells how it ended, once", () async {
    final repo = _Repo();
    final dialogs = _Dialogs();
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        dialogNotifierProvider.overrideWith(() => dialogs),
        hapticServiceProvider.overrideWith(_Haptic.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(profileRepositoryProvider.future);
    container.listen(translationsProvider, (_, _) {});
    await container.read(translationsProvider.future);
    final provider = updateProfileNotifierProvider('a');
    container.listen(provider, (_, _) {});
    final profile =
        ProfileEntity.remote(id: 'a', active: false, name: 'a', url: 'https://example.com/sub', lastUpdate: DateTime(2026))
            as RemoteProfileEntity;

    final bulk = container.read(provider.notifier).updateProfile(profile, isBulk: true);
    await pumpEventQueue();
    final own = container.read(provider.notifier).updateProfile(profile);
    repo.finish(left(const ProfileFailure.download(DownloadProblem.notFound)));
    await Future.wait([bulk, own]);
    expect(repo.updates, 1);
    expect(dialogs.failures, hasLength(1));

    // the next bulk update is silent again
    await container.read(provider.notifier).updateProfile(profile, isBulk: true);
    expect(dialogs.failures, hasLength(1));
  });

  test('an update of the active profile reconnects with the profile as updated', () async {
    final before =
        ProfileEntity.remote(id: 'a', active: true, name: 'a', url: 'https://example.com/sub', lastUpdate: DateTime(2026))
            as RemoteProfileEntity;
    final repo = _StoredRepo(before);
    final connection = _Connection();
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        activeProfileProvider.overrideWith(() => _Active(before)),
        connectionNotifierProvider.overrideWith(() => connection),
      ],
    );
    addTearDown(container.dispose);
    await container.read(profileRepositoryProvider.future);
    container
      ..listen(activeProfileProvider, (_, _) {})
      ..listen(connectionNotifierProvider, (_, _) {});
    final provider = updateProfileNotifierProvider('a');
    container.listen(provider, (_, _) {});

    await container.read(provider.notifier).updateProfile(before, isBulk: true);

    expect((connection.reconnected.single! as RemoteProfileEntity).populatedHeaders, {'block-quic': 'off'});
  });


  test('an update of a profile already being updated waits for that one and sees its outcome', () async {
    final repo = _Repo();
    final container = ProviderContainer(overrides: [profileRepositoryProvider.overrideWith((ref) => repo)]);
    addTearDown(container.dispose);
    await container.read(profileRepositoryProvider.future);
    final provider = updateProfileNotifierProvider('a');
    container.listen(provider, (_, _) {});
    final profile =
        ProfileEntity.remote(id: 'a', active: false, name: 'a', url: 'https://example.com/sub', lastUpdate: DateTime(2026))
            as RemoteProfileEntity;

    // the user's own update of the profile, then "update all" reaching it while it runs
    final first = container.read(provider.notifier).updateProfile(profile, isBulk: true);
    var secondDone = false;
    final second = container.read(provider.notifier).updateProfile(profile, isBulk: true).then((_) => secondDone = true);
    await Future<void>.delayed(Duration.zero);
    expect(secondDone, isFalse, reason: 'it returned while the update still ran, so it read a loading state');

    repo.finish(left(const ProfileFailure.download(DownloadProblem.notFound)));
    await first;
    await second;
    expect(container.read(provider), isA<AsyncError<Unit?>>());
    expect(repo.updates, 1);
  });
}
