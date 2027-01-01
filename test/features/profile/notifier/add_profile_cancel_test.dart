import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Downloads until the add is cancelled, or [finish].
class _Repo implements ProfileRepository {
  final downloads = <({CancelToken? cancel, Completer<void> finish})>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #upsertRemote) throw UnimplementedError();
    return TaskEither<ProfileFailure, Unit>(() async {
      final cancel = invocation.namedArguments[#cancelToken] as CancelToken?;
      final finish = Completer<void>();
      downloads.add((cancel: cancel, finish: finish));
      await Future.any([finish.future, ?cancel?.whenCancel]);
      return cancel?.isCancelled ?? false ? left(const ProfileFailure.cancelByUser()) : right(unit);
    });
  }
}

class _Notifications extends InAppNotificationController {
  int saved = 0;

  @override
  void showSuccessToast(String message, {ToastAction? action}) => saved++;
}

void main() {
  // #3211: Cancel closed the loading view, and the profile was still downloaded and added
  test('cancelling a link typed by hand ends its download, and leaves the next add alone', () async {
    final repo = _Repo();
    final notifications = _Notifications();
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        inAppNotificationControllerProvider.overrideWith((ref) => notifications),
      ],
    );
    addTearDown(container.dispose);
    container.listen(translationsProvider, (_, _) {});
    await container.read(translationsProvider.future);
    await container.read(profileRepositoryProvider.future);
    container.listen(addProfileNotifierProvider, (_, _) {});
    Future<void> add(String url) => container
        .read(addProfileNotifierProvider.notifier)
        .addManual(url: url, userOverride: const UserOverride(name: 'a'));

    final first = add('https://example.com/1');
    await pumpEventQueue();
    // the Cancel button of the loading view
    container.invalidate(addProfileNotifierProvider);
    await pumpEventQueue();
    expect(repo.downloads.single.cancel?.isCancelled, isTrue);

    final second = add('https://example.com/2');
    await first.timeout(const Duration(seconds: 5));
    await pumpEventQueue();
    expect(container.read(addProfileNotifierProvider).isLoading, isTrue, reason: 'the second one still runs');
    expect(notifications.saved, 0);

    repo.downloads.last.finish.complete();
    await second;
    expect(container.read(addProfileNotifierProvider).hasValue, isTrue);
    expect(notifications.saved, 1);
  });
}
