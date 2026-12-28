import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/data/profile_credentials.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/widget/credentials_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Downloads [body] for every link, and saves what the caller makes of it.
class _Repo implements ProfileRepository {
  String body = '';
  String? saved;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #upsertRemote) throw UnimplementedError();
    return TaskEither<ProfileFailure, Unit>(() async {
      final complete = invocation.namedArguments[#completeContent] as CompleteContentCallback?;
      saved = complete == null ? body : await complete(body);
      return right(unit);
    });
  }
}

class _Dialogs extends DialogNotifier {
  final shown = <Widget>[];
  Credentials? answer;

  @override
  void build() {}

  @override
  Future<T?> show<T>(Widget child, {bool barrierDismissible = true}) async {
    shown.add(child);
    return answer as T?;
  }
}

class _Notifications extends InAppNotificationController {
  @override
  void showSuccessToast(String message, {ToastAction? action}) {}
}

String _config(List<String> tags) => jsonEncode({
  'endpoints': [
    for (final tag in tags)
      {
        'type': 'openvpn-client',
        'tag': tag,
        'servers': [
          {'server': '$tag.example.com', 'server_port': 1194},
        ],
      },
  ],
});

void main() {
  late _Repo repo;
  late _Dialogs dialogs;
  late ProviderContainer container;

  setUp(() async {
    repo = _Repo();
    dialogs = _Dialogs();
    container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        dialogNotifierProvider.overrideWith(() => dialogs),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        inAppNotificationControllerProvider.overrideWith((ref) => _Notifications()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(translationsProvider, (_, _) {});
    await container.read(translationsProvider.future);
    await container.read(profileRepositoryProvider.future);
    container.listen(addProfileNotifierProvider, (_, _) {});
  });

  Future<void> add(String body) async {
    repo.body = body;
    await container
        .read(addProfileNotifierProvider.notifier)
        .addManual(url: 'https://example.com/sub', userOverride: const UserOverride(name: 'a'));
    expect(container.read(addProfileNotifierProvider).hasError, isFalse);
  }

  // hiddify-app#3116
  test('a VPN config from a link is asked for its credentials once, its profile lines kept', () async {
    dialogs.answer = (username: 'u', password: 'p');
    await add('#profile-title: Example\n${_config(['a'])}');
    expect(dialogs.shown.single, isA<CredentialsDialog>().having((d) => d.message, 'message', contains('a.example.com')));
    expect(repo.saved, startsWith('#profile-title: Example\n{'));
    expect(ProfileCredentials.vpnJsonNeedsCredentials(repo.saved!), isFalse);
  });

  test('an .ovpn file from a link is asked for them too', () async {
    dialogs.answer = (username: 'u', password: 'p');
    await add('client\nremote vpn.example.com 1194\nauth-user-pass\n');
    expect(dialogs.shown, hasLength(1));
    expect(repo.saved, contains('<auth-user-pass>\nu\np\n</auth-user-pass>'));
  });

  test('cancelling adds the config as it came', () async {
    final body = _config(['a']);
    await add(body);
    expect(dialogs.shown, hasLength(1));
    expect(repo.saved, body);
  });

  test('several servers are not given one answer, and other content is not asked for', () async {
    dialogs.answer = (username: 'u', password: 'p');
    for (final body in [_config(['a', 'b']), 'vless://id@example.com:443#n']) {
      await add(body);
      expect(repo.saved, body);
    }
    expect(dialogs.shown, isEmpty);
  });
}
