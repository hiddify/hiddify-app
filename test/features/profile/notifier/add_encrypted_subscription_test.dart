import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/protection/password_dialog.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Downloads [body] for every link, and saves what the caller makes of it.
class _Repo implements ProfileRepository {
  String body = '';
  String? saved;
  bool? completedOnUpdate;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #upsertRemote) throw UnimplementedError();
    return TaskEither<ProfileFailure, Unit>(() async {
      final complete = invocation.namedArguments[#completeContent] as CompleteContentCallback?;
      if (invocation.namedArguments[#profileId] != null) completedOnUpdate = complete != null;
      try {
        saved = complete == null ? body : await complete(body);
      } on ProfileFailure catch (failure) {
        return left(failure);
      }
      return right(unit);
    });
  }
}

/// Opens the encodify texts of [locked] with their password and of [unlocked] as they are;
/// any other text is not encoded.
class _Core implements HiddifyCoreService {
  final locked = <String, ({String password, String content})>{};
  final unlocked = <String, String>{};
  final tried = <List<String>>[];

  @override
  Future<EncodifyDecodeResponse> encodifyDecode(String text, List<String> secrets) async {
    tried.add(secrets);
    if (unlocked[text] case final content?) {
      return EncodifyDecodeResponse(status: EncodifyStatus.ENCODIFY_DECODED, content: utf8.encode(content));
    }
    if (locked[text] case final entry?) {
      if (secrets.contains(entry.password)) {
        return EncodifyDecodeResponse(status: EncodifyStatus.ENCODIFY_DECODED, content: utf8.encode(entry.content));
      }
      return EncodifyDecodeResponse(status: EncodifyStatus.ENCODIFY_NEED_PASSWORD);
    }
    return EncodifyDecodeResponse(status: EncodifyStatus.ENCODIFY_NOT_ENCODED);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Dialogs extends DialogNotifier {
  final shown = <Widget>[];
  final answers = <Object?>[];

  @override
  void build() {}

  @override
  Future<T?> show<T>(Widget child, {bool barrierDismissible = true}) async {
    shown.add(child);
    return answers.removeAt(0) as T?;
  }
}

class _Notifications extends InAppNotificationController {
  @override
  void showSuccessToast(String message, {ToastAction? action}) {}

  @override
  void showErrorToast(String message) {}
}

class _Active extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

// hiddify-app#3185: a locked encodify text served by a subscription link was not asked for its
// password, as a pasted one is, and failed with a generic format error.
void main() {
  const lockedText = 'the letters of a locked profile';
  const config = 'vless://id@example.com:443#server';

  late _Repo repo;
  late _Core core;
  late _Dialogs dialogs;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'haptic_feedback': false});
    final preferences = await SharedPreferences.getInstance();
    repo = _Repo();
    core = _Core();
    dialogs = _Dialogs();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        profileRepositoryProvider.overrideWith((ref) => repo),
        hiddifyCoreServiceProvider.overrideWithValue(core),
        dialogNotifierProvider.overrideWith(() => dialogs),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        inAppNotificationControllerProvider.overrideWith((ref) => _Notifications()),
        activeProfileProvider.overrideWith(() => _Active()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(translationsProvider, (_, _) {});
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    await container.read(profileRepositoryProvider.future);
    container.listen(addProfileNotifierProvider, (_, _) {});
  });

  Future<void> add(String body) async {
    repo.body = body;
    await container
        .read(addProfileNotifierProvider.notifier)
        .addManual(url: 'https://example.com/sub', userOverride: const UserOverride(name: 'a'));
  }

  test('a locked body from a link asks for its password, again when it is wrong', () async {
    core.locked[lockedText] = (password: 'open', content: config);
    dialogs.answers.addAll(['wrong', 'open']);
    await add(lockedText);
    expect(container.read(addProfileNotifierProvider).hasError, isFalse);
    expect(repo.saved, config);
    expect(dialogs.shown, hasLength(2));
    expect(dialogs.shown.every((d) => d is PasswordDialog), isTrue);
    expect((dialogs.shown.first as PasswordDialog).error, isNull);
    expect((dialogs.shown.last as PasswordDialog).error, isNotNull);
  });

  test('cancelling the password cancels the add', () async {
    core.locked[lockedText] = (password: 'open', content: config);
    dialogs.answers.add(null);
    await add(lockedText);
    expect(repo.saved, isNull);
    expect(container.read(addProfileNotifierProvider).error, isA<ProfileCancelByUserFailure>());
  });

  test('an unlocked encodify body from a link is decoded without asking', () async {
    core.unlocked[lockedText] = config;
    await add(lockedText);
    expect(container.read(addProfileNotifierProvider).hasError, isFalse);
    expect(repo.saved, config);
    expect(dialogs.shown, isEmpty);
  });

  test('the headers of a locked body are kept around the decoded text', () async {
    core.locked[lockedText] = (password: 'open', content: config);
    dialogs.answers.add('open');
    await add('#profile-title: Locked\n$lockedText');
    expect(repo.saved, '#profile-title: Locked\n$config');
  });

  test('a plain subscription body is left as it came', () async {
    await add(config);
    expect(container.read(addProfileNotifierProvider).hasError, isFalse);
    expect(repo.saved, config);
    expect(dialogs.shown, isEmpty);
  });

  test('a manual update asks for the password again, a bulk update does not', () async {
    core.locked[lockedText] = (password: 'open', content: config);
    repo.body = lockedText;
    final profile =
        ProfileEntity.remote(id: 'a', active: false, name: 'a', url: 'https://example.com/sub', lastUpdate: DateTime(2026))
            as RemoteProfileEntity;
    final provider = updateProfileNotifierProvider('a');
    container.listen(provider, (_, _) {});
    container.listen(activeProfileProvider, (_, _) {});

    await container.read(provider.notifier).updateProfile(profile, isBulk: true);
    expect(repo.completedOnUpdate, isFalse);
    expect(dialogs.shown, isEmpty);

    dialogs.answers.add('open');
    await container.read(provider.notifier).updateProfile(profile);
    expect(repo.completedOnUpdate, isTrue);
    expect(repo.saved, config);
    expect(dialogs.shown.single, isA<PasswordDialog>());
  });
}
