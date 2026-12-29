import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/credentials/ovpn_prompt.dart';
import 'package:hiddify/features/profile/sso/browser_sign_in_dialog.dart';
import 'package:hiddify/features/profile/widget/auth_challenge_dialog.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/features/proxy/model/proxy_failure.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _Main extends MainOutboundsNotifier {
  _Main(this._stream);
  final Stream<OutboundGroupList> _stream;

  @override
  Stream<OutboundGroupList> build() => _stream;
}

class _Repo implements ProxyRepository {
  final answers = <(String, String, Map<String, String>)>[];
  final pages = <(String, String, AuthBrowserResult)>[];

  @override
  TaskEither<ProxyFailure, Unit> answerAuthChallenge(
    String tag,
    String id,
    Map<String, String> values, {
    AuthBrowserResult? browser,
  }) => TaskEither(() async {
    if (browser != null) {
      pages.add((tag, id, browser));
      return right(unit);
    }
        answers.add((tag, id, values));
        return right(unit);
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Answers each dialog as the test says.
class _Dialogs extends DialogNotifier {
  final shown = <AuthChallengeDialog>[];
  final answers = <Completer<Map<String, String>?>>[];

  @override
  Future<T?> show<T>(Widget child, {bool barrierDismissible = true}) async {
    expect(barrierDismissible, isFalse, reason: 'a tap beside it would lose the login');
    shown.add(child as AuthChallengeDialog);
    final answer = Completer<Map<String, String>?>();
    answers.add(answer);
    unawaited(child.withdrawn!.then((_) => answer.complete(null)));
    return await answers.last.future as T?;
  }
}

class _BrowserDialogs extends DialogNotifier {
  final shown = <BrowserSignInDialog>[];
  final result = AuthBrowserResult(finalUrl: 'https://vpn/done');

  @override
  Future<T?> show<T>(Widget child, {bool barrierDismissible = true}) async {
    shown.add(child as BrowserSignInDialog);
    return result as T;
  }
}

const _dynamic = 'authentication failed: dynamic challenge required: ';

OutboundInfo _asking(String id, {String error = '${_dynamic}Enter the code (Password)'}) => OutboundInfo(
  tag: 'office',
  type: 'OpenConnect',
  error: error,
  authChallenge: AuthChallenge(
    id: id,
    message: 'Enter the code',
    fields: [AuthField(key: 'k', name: 'password', kind: 'password')],
  ),
);

OutboundGroupList _list(OutboundInfo proxy) => OutboundGroupList(
  items: [
    OutboundGroup(tag: 'select', items: [proxy]),
  ],
);

void main() {
  test('what a server needs from the user', () {
    expect(OvpnNeed.of(_asking('1')), isA<OvpnAnswerNeed>());
    expect(OvpnNeed.of(_asking('1', error: '')), isA<OvpnAnswerNeed>(), reason: 'OpenVPN waits with no error');
    expect(
      OvpnNeed.of(_asking('1', error: 'authentication failed: rejected')),
      isA<OvpnCredentialsNeed>(),
      reason: 'the password of the profile is wrong: it is corrected there',
    );
    expect(OvpnNeed.of(OutboundInfo(tag: 'office', type: 'OpenConnect', error: '${_dynamic}browser')), isNull);
    expect(OvpnNeed.of(OutboundInfo(tag: 'office', type: 'OpenConnect')), isNull);
  });

  test('a code is asked for once a form, given to the login, and asked for again when it was wrong', () async {
    final lists = StreamController<OutboundGroupList>();
    final repo = _Repo();
    final dialogs = _Dialogs();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        serviceRunningProvider.overrideWithValue(true),
        mainOutboundsNotifierProvider.overrideWith(() => _Main(lists.stream)),
        proxyRepositoryProvider.overrideWithValue(repo),
        dialogNotifierProvider.overrideWith(() => dialogs),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(lists.close);
    await container.read(translationsProvider.future);
    container.listen(ovpnPromptProvider, (_, _) {});

    lists.add(_list(_asking('1')));
    await pumpEventQueue();
    lists.add(_list(_asking('1', error: '${_dynamic}Enter the code')));
    await pumpEventQueue();
    expect(dialogs.shown.map((d) => d.challenge.id), ['1']);

    dialogs.answers[0].complete({'k': '000000'});
    await pumpEventQueue();
    expect(repo.answers, hasLength(1));
    final (tag, id, values) = repo.answers.single;
    expect((tag, id), ('office', '1'));
    expect(values, {'k': '000000'});

    // the same text again, in a new form
    lists.add(_list(_asking('2')));
    await pumpEventQueue();
    expect(dialogs.shown.map((d) => d.challenge.id), ['1', '2']);
    dialogs.answers[1].complete(null);
    await pumpEventQueue();
    lists.add(_list(_asking('2')));
    await pumpEventQueue();
    expect(dialogs.shown, hasLength(2), reason: 'the user cancelled it');
    expect(repo.answers, hasLength(1));

    // a new login while the dialog of the last one is open: its form takes the place
    lists.add(_list(_asking('3')));
    await pumpEventQueue();
    lists.add(_list(OutboundInfo(tag: 'other')));
    await pumpEventQueue();
    expect(dialogs.answers[2].isCompleted, isFalse, reason: 'another proxy is in use now, this one still waits');
    lists.add(_list(_asking('4')));
    await pumpEventQueue();
    expect(dialogs.answers[2].isCompleted, isTrue);
    expect(dialogs.shown.last.challenge.id, '4');
    expect(repo.answers, hasLength(1));
  });

  test('a sign-in on a web page is shown, and its result given to the login', () async {
    final lists = StreamController<OutboundGroupList>();
    final repo = _Repo();
    final dialogs = _BrowserDialogs();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        serviceRunningProvider.overrideWithValue(true),
        mainOutboundsNotifierProvider.overrideWith(() => _Main(lists.stream)),
        proxyRepositoryProvider.overrideWithValue(repo),
        dialogNotifierProvider.overrideWith(() => dialogs),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(lists.close);
    await container.read(translationsProvider.future);
    container.listen(ovpnPromptProvider, (_, _) {});

    lists.add(
      _list(
        OutboundInfo(
          tag: 'office',
          type: 'OpenConnect',
          error: '${_dynamic}sign in with a browser',
          authChallenge: AuthChallenge(id: '9', browser: AuthBrowser(url: 'https://vpn/saml')),
        ),
      ),
    );
    await pumpEventQueue();
    expect(dialogs.shown.single.request.url, 'https://vpn/saml');
    expect(repo.answers, isEmpty);
    expect(repo.pages.single, ('office', '9', dialogs.result));
  });

  test('a VPN that the proxy in use goes through is asked for too', () async {
    final lists = StreamController<OutboundGroupList>();
    final repo = _Repo();
    final dialogs = _Dialogs();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        serviceRunningProvider.overrideWithValue(true),
        mainOutboundsNotifierProvider.overrideWith(() => _Main(lists.stream)),
        proxyRepositoryProvider.overrideWithValue(repo),
        dialogNotifierProvider.overrideWith(() => dialogs),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(lists.close);
    await container.read(translationsProvider.future);
    container.listen(ovpnPromptProvider, (_, _) {});

    lists.add(_list(OutboundInfo(tag: 'proxy'))..detours.add(_asking('1')));
    await pumpEventQueue();
    expect(dialogs.shown.single.challenge.id, '1');
    // its login is gone
    lists.add(_list(OutboundInfo(tag: 'proxy'))..detours.add(OutboundInfo(tag: 'office')));
    await pumpEventQueue();
    expect(dialogs.answers.single.isCompleted, isTrue);
  });
}
