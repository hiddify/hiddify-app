import 'dart:async';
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
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/protection/password_dialog.dart';
import 'package:hiddify/features/profile/widget/several_links_dialog.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Remote = ({String url, String? name, bool activate, bool asks});

/// Adds every profile but the links of [failing].
class _Repo implements ProfileRepository {
  final remotes = <_Remote>[];
  final locals = <String>[];
  Set<String> failing = {};

  /// What the user answers for the password of a locked subscription, when one is asked for.
  bool locked = false;
  final passwords = <String?>[];

  /// The first download goes on until it completes, and then ends as cancelled.
  Completer<void>? cancelled;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final args = invocation.namedArguments;
    switch (invocation.memberName) {
      case #upsertRemote:
        final url = invocation.positionalArguments.first as String;
        return TaskEither<ProfileFailure, Unit>(() async {
          if (cancelled case final wait? when remotes.isEmpty) {
            remotes.add((url: url, name: null, activate: true, asks: false));
            await wait.future;
            return left(const ProfileFailure.cancelByUser());
          }
          if (failing.contains(url)) return left(const ProfileFailure.invalidConfig('bad'));
          if (locked) {
            final ask = args[#askPassword] as OpeningPasswordCallback;
            passwords
              ..add(await ask(wrong: false))
              ..add(await ask(wrong: true));
          }
          remotes.add((
            url: url,
            name: (args[#userOverride] as UserOverride?)?.name,
            activate: args[#activate] as bool,
            asks: args[#onDuplicate] != null,
          ));
          return right(unit);
        });
      case #addLocal:
        return TaskEither<ProfileFailure, String>(() async {
          locals.add(invocation.positionalArguments.first as String);
          return right('id');
        });
      default:
        throw UnimplementedError();
    }
  }
}

/// Decodes the texts of [encoded]; any other one is not encoded.
class _Core implements HiddifyCoreService {
  final encoded = <String, String>{};

  @override
  Future<EncodifyDecodeResponse> encodifyDecode(String text, List<String> secrets) async => switch (encoded[text]) {
    final content? => EncodifyDecodeResponse(status: EncodifyStatus.ENCODIFY_DECODED, content: utf8.encode(content)),
    null => EncodifyDecodeResponse(status: EncodifyStatus.ENCODIFY_NOT_ENCODED),
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Dialogs extends DialogNotifier {
  final errors = <String?>[];

  @override
  void build() {}

  @override
  Future<T?> show<T>(Widget child, {bool barrierDismissible = true}) async {
    if (child is PasswordDialog) {
      passwordErrors.add(child.error);
      return 'typed' as T;
    }
    asked.add((child as SeveralLinksDialog).hosts);
    return choice as T?;
  }

  final passwordErrors = <String?>[];
  final asked = <List<String>>[];
  SeveralLinksChoice? choice;

  @override
  Future<void> showCustomAlertFromErr(({String type, String? message}) err) async => errors.add(err.message);
}

class _Notifications extends InAppNotificationController {
  final shown = <(String, String)>[];

  @override
  void showSuccessToast(String message, {ToastAction? action}) => shown.add(('success', message));

  @override
  void showInfoToast(String message, {ToastAction? action}) => shown.add(('info', message));

  @override
  void showErrorToast(String message) => shown.add(('error', message));
}

// hiddify-app#3156
void main() {
  const a = 'https://a.com/sub/1?token=x';
  const b = 'https://b.com/sub/2';
  const c = 'https://c.com/sub/3';

  late _Repo repo;
  late _Core core;
  late _Dialogs dialogs;
  late _Notifications notifications;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    repo = _Repo();
    core = _Core();
    dialogs = _Dialogs();
    notifications = _Notifications();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        profileRepositoryProvider.overrideWith((ref) => repo),
        hiddifyCoreServiceProvider.overrideWithValue(core),
        dialogNotifierProvider.overrideWith(() => dialogs),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        inAppNotificationControllerProvider.overrideWith((ref) => notifications),
      ],
    );
    addTearDown(container.dispose);
    container.listen(translationsProvider, (_, _) {});
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    await container.read(profileRepositoryProvider.future);
    container.listen(addProfileNotifierProvider, (_, _) {});
  });

  AddProfileNotifier notifier() => container.read(addProfileNotifierProvider.notifier);
  Iterable<String> urls() => repo.remotes.map((r) => r.url);

  test('each link of a list is a profile of its own, the first one active', () async {
    for (final text in ['$a      $b $c', '   $a\r\n\r\n      $b\n$a\n$c\n']) {
      repo.remotes.clear();
      notifications.shown.clear();
      await notifier().addClipboard(text);
      expect(urls(), [a, b, c]);
      expect(repo.remotes.map((r) => r.activate), [true, false, false]);
      expect(repo.remotes.any((r) => r.asks), isFalse);
      expect(notifications.shown, [('success', 'Profile saved')]);
    }
    expect(repo.locals, isEmpty);
  });

  // hiddify-app#3185
  test('a link whose content is locked asks for its password, again after a wrong one', () async {
    repo.locked = true;
    await notifier().addClipboard(a);
    expect(repo.passwords, ['typed', 'typed']);
    expect(dialogs.passwordErrors, [null, 'The password is wrong. Try again.']);
    expect(notifications.shown, [('success', 'Profile saved')]);
  });

  test('import links keep their names', () async {
    await notifier().addClipboard('hiddify://import/$a#One clash://install-config?url=${Uri.encodeComponent(b)}&name=Two');
    expect(repo.remotes.map((r) => (r.url, r.name)), [(a, 'One'), (b, 'Two')]);
  });

  test('a link that fails does not stop the others and is named without its token', () async {
    repo.failing = {a};
    await notifier().addClipboard('$a $b $c');
    expect(repo.remotes.map((r) => (r.url, r.activate)), [(b, true), (c, false)]);
    expect(notifications.shown.last, ('error', '2 added\n1 failed: 1. a.com'));
    expect(dialogs.errors, isEmpty);

    // the next add does not tell it again
    await notifier().addClipboard(c);
    expect(notifications.shown.last, ('success', 'Profile saved'));
  });

  test('when every link fails the add fails', () async {
    repo.failing = {a, b};
    await notifier().addClipboard('$a $b');
    expect(container.read(addProfileNotifierProvider).hasError, isTrue);
    expect(dialogs.errors, hasLength(1));
    expect(notifications.shown, isEmpty);
  });

  test('Cancel ends the add of all the links', () async {
    repo.cancelled = Completer();
    final add = notifier().addClipboard('$a $b $c');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    // as the sheet's Cancel does
    container.invalidate(addProfileNotifierProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    repo.cancelled!.complete();
    await add;
    expect(urls(), [a]);
    expect(notifications.shown, isEmpty);
    expect(dialogs.errors, isEmpty);
  });

  test('a link after a name on the same line may be of the name: the user is asked', () async {
    const text = '$b#My VPN https://t.me/channel';
    await notifier().addClipboard(text);
    expect(dialogs.asked, [
      ['b.com', 't.me'],
    ]);
    expect(repo.remotes, isEmpty, reason: 'cancelled');

    dialogs.choice = SeveralLinksChoice.one;
    await notifier().addClipboard(text);
    expect(repo.remotes, hasLength(1));

    repo.remotes.clear();
    dialogs.choice = SeveralLinksChoice.all;
    await notifier().addClipboard(text);
    expect(repo.remotes, hasLength(2));

    // on lines of their own they are two
    dialogs.asked.clear();
    await notifier().addClipboard('$a#One\n$b#Two');
    expect(dialogs.asked, isEmpty);
  });

  test('a config that names a file of the device says that it is not used', () async {
    await notifier().addClipboard('{"outbounds": [{"type": "ssh", "private_key_path": "/k"}]}');
    expect(notifications.shown.single.$1, 'info');
    expect(notifications.shown.single.$2, contains('private_key_path'));
  });

  test('too many links add nothing and say why', () async {
    String links(int count) => [for (var i = 0; i < count; i++) 'https://a.com/$i'].join(' ');
    await notifier().addClipboard(links(AddProfileNotifier.maxLinks + 1));
    expect(repo.remotes, isEmpty);
    expect(repo.locals, isEmpty);
    expect(dialogs.errors.single, 'Too many links: 21\nAdd up to 20 at a time.');

    await notifier().addClipboard(links(AddProfileNotifier.maxLinks));
    expect(repo.remotes, hasLength(20));
  });

  test('a file and an encoded text with a list are read the same way', () async {
    core.encoded['disguise'] = '$b\n$c';
    repo.failing = {c};
    await notifier().addFiles([
      (name: 'a.txt', bytes: utf8.encode('$a\n$b $c')),
      (name: 'b.txt', bytes: utf8.encode('disguise')),
      (name: 'c.txt', bytes: utf8.encode('vless://id@d.com:443')),
    ]);
    expect(urls(), [a, b, b]);
    expect(repo.locals, ['vless://id@d.com:443']);
    expect(notifications.shown.last, ('error', '4 added\n2 failed: 3. c.com, 2. c.com'));
  });

  test('one link is one profile, and asks when it is there already', () async {
    await notifier().addClipboard(' \u200f$a#My name\u200e\n');
    expect(repo.remotes.single, (url: '$a#My%20name', name: null, activate: true, asks: true));
  });

  test('anything else is one local profile of the text as it is', () async {
    final texts = [
      '$a\n$b\nvless://id@c.com:443#s',
      'http://a.com:8080\nhttp://b.com:8080',
      '{"outbounds": [{"type": "direct"}], "url": "$a $b"}',
      'proxy-providers:\n  a:\n    url: $a\n  b:\n    url: $b',
      '#profile-title: A\n$a\n$b',
    ];
    for (final text in texts) {
      await notifier().addClipboard(text);
    }
    await notifier().addClipboard(base64Encode(utf8.encode(texts.first)));
    expect(repo.locals, [...texts, texts.first]);
    expect(repo.remotes, isEmpty);
  });
}
