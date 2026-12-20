import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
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

void main() {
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
