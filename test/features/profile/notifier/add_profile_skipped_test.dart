import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Adds every content, and says the core left [skipped] out of it.
class _Repo implements ProfileRepository {
  SkippedLinks? skipped;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #addLocal) throw UnimplementedError();
    return TaskEither<ProfileFailure, String>(() async {
      if (skipped case final skipped?) (invocation.namedArguments[#onSkipped] as SkippedLinksCallback)(skipped);
      return right('id');
    });
  }
}

class _Notifications extends InAppNotificationController {
  final shown = <(String, String)>[];
  final actions = <ToastAction?>[];

  @override
  void showSuccessToast(String message, {ToastAction? action}) => shown.add(('success', message));

  @override
  void showInfoToast(String message, {ToastAction? action}) {
    shown.add(('info', message));
    actions.add(action);
  }
}

void main() {
  // some configs of a subscription were missing from the profile with no word about it (hiddify-app#3016)
  test('an added profile some links of which could not be read says so, the next one does not', () async {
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

    repo.skipped = (
      count: 3,
      reason: 'vless:// unknown transport type: x',
      links: [
        for (var i = 1; i <= 3; i++) (file: null, number: i, name: '', reason: 'vless:// unknown transport type: x'),
      ],
    );
    await container.read(addProfileNotifierProvider.notifier).addConfig('content', name: 'a');
    // a core that does not list them: no button, so the toast has the reason
    repo.skipped = (count: 3, reason: 'vless:// unknown transport type: x', links: []);
    await container.read(addProfileNotifierProvider.notifier).addConfig('content', name: 'c');
    repo.skipped = null;
    await container.read(addProfileNotifierProvider.notifier).addConfig('content', name: 'b');

    expect(notifications.shown, [
      ('info', 'Profile saved\nConfigs that couldn’t be read: 3'),
      ('info', 'Profile saved\nConfigs that couldn’t be read: 3\nvless:// unknown transport type: x'),
      ('success', 'Profile saved'),
    ]);
    // the button that lists each of them (hiddify-core#284)
    expect(notifications.actions.map((action) => action?.label), ['Details', null]);
  });
}
