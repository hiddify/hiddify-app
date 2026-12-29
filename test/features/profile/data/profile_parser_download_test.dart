import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/gen/translations.g.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

/// Every download of a subscription is made in the core; nothing is downloaded here.
void main() {
  late Directory dir;
  late String tempFilePath;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('profile_download');
    tempFilePath = '${dir.path}/profile.tmp';
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  const link = 'https://panel.example/sub?token=secret';

  ProfileParser parser(CoreFetch coreFetch, {SubscriptionIdentity? identity}) => ProfileParser(
    userAgent: 'HiddifyTest/1',
    coreFetch: coreFetch,
    identity: identity == null ? null : () async => identity,
  );

  const panelIdentity = SubscriptionIdentity(userAgent: 'Custom/2', hwidBase: 'UE42LJXu4DbiCaBv');
  final hwid = hwidForHost('UE42LJXu4DbiCaBv', 'panel.example');

  FetchUrlResponse coreResponse({int status = 200, String body = 'vless://core'}) => FetchUrlResponse(
    statusCode: status,
    headers: [HttpHeader(name: 'profile-title', value: 'core')],
    body: body.codeUnits,
  );

  Future<String> addRemote(ProfileParser parser, String link) async {
    final result = await parser.addRemote(id: '1', url: link, tempFilePath: tempFilePath, userOverride: null).run();
    return result.match((failure) => throw failure, (entry) => entry.name.value);
  }

  Future<ProfileFailure> failure(CoreFetch coreFetch, String link, {DownloadRetryCallback? onRetry}) async {
    final result = await parser(
      coreFetch,
    ).addRemote(id: '1', url: link, tempFilePath: tempFilePath, userOverride: null, onRetry: onRetry).run();
    return result.match((failure) => failure, (_) => throw StateError('expected a failure'));
  }

  test('the core downloads it, with the app user agent', () async {
    String? sentUserAgent;
    final name = await addRemote(
      parser((link, identity, {required cancel}) async {
        sentUserAgent = identity.userAgent;
        return coreResponse();
      }),
      link,
    );
    expect(name, 'core');
    expect(sentUserAgent, 'HiddifyTest/1');
    expect(File(tempFilePath).readAsStringSync(), 'vless://core');
  });

  test('a core response other than 2xx is the failure, with its status', () async {
    var retried = false;
    final err = await failure(
      (link, identity, {required cancel}) async => coreResponse(status: 403),
      link,
      onRetry: (_, _, _) => retried = true,
    );
    final download = err as ProfileDownloadFailure;
    expect(download.problem, DownloadProblem.denied);
    expect(download.statusCode, 403);
    expect(download.detail, 'core: HTTP 403');
    // a refusal will not pass
    expect(retried, isFalse);
  });

  test('a failure that may pass is tried twice, telling of the first', () async {
    final retries = <(DownloadProblem, int, int)>[];
    var coreCalls = 0;
    final err = await failure(
      (link, identity, {required cancel}) async {
        coreCalls++;
        return coreResponse(status: 503);
      },
      link,
      onRetry: (failure, next, of) => retries.add((failure.problem, next, of)),
    );
    expect(coreCalls, 2);
    expect(retries, [(DownloadProblem.serverError, 2, 2)]);
    expect((err as ProfileDownloadFailure).problem, DownloadProblem.serverError);
  });

  test('a network problem of the core is told with its detail, without the link', () async {
    final err = await failure(
      (link, identity, {required cancel}) async => FetchUrlResponse(
        error: FetchUrlError.FETCH_URL_ERROR_RESET,
        errorDetail: 'direct: reset connection reset by peer; fragment: reset connection reset by peer',
      ),
      link,
    );
    final download = err as ProfileDownloadFailure;
    expect(download.problem, DownloadProblem.reset);
    expect(download.statusCode, isNull);
    expect(download.detail, contains('fragment: reset'));
    expect(download.detail, isNot(contains('secret')));
  });

  test('a core that cannot be asked is an unknown problem', () async {
    final err = await failure((link, identity, {required cancel}) => Future.error(StateError('core failed')), link);
    final download = err as ProfileDownloadFailure;
    expect(download.problem, DownloadProblem.unknown);
    expect(download.detail, 'core: unavailable');
  });

  test('the dialog says what happened, what to do, and the details', () {
    final t = AppLocale.en.buildSync();
    final shown = const ProfileFailure.download(
      DownloadProblem.serverError,
      statusCode: 502,
      detail: 'core: HTTP 502',
    ).present(t);
    expect(shown.type, t.errors.download.serverError.title);
    expect(shown.message, contains('502'));
    expect(shown.message, startsWith(t.errors.download.serverError.why(code: 502)));
    for (final tip in t.errors.download.serverError.tips) {
      expect(shown.message, contains('• $tip'));
    }
    expect(shown.message, endsWith('${t.errors.download.details}:\ncore: HTTP 502'));
  });

  test('cancelling stops the core download', () async {
    final token = CancelToken();
    final coreCancelled = Completer<void>();
    final result = parser((link, identity, {required cancel}) async {
      await cancel;
      coreCancelled.complete();
      throw StateError('cancelled');
    }).addRemote(id: '1', url: link, tempFilePath: tempFilePath, userOverride: null, cancelToken: token).run();
    token.cancel();
    (await result).match(
      (failure) => expect(failure, isA<ProfileCancelByUserFailure>()),
      (_) => fail('expected a cancel'),
    );
    expect(coreCancelled.isCompleted, isTrue);
  });

  test('the core is given the user agent and device headers of the settings', () async {
    SubscriptionIdentity? sent;
    await addRemote(
      parser((link, identity, {required cancel}) async {
        sent = identity;
        return coreResponse();
      }, identity: panelIdentity),
      link,
    );
    expect(sent?.userAgent, 'Custom/2');
    expect(sent?.headersFor(link), {'x-hwid': hwid});
  });

  test('a link inside a subscription is downloaded in the core with them too', () async {
    SubscriptionIdentity? sent;
    String? sentLink;
    final text = await parser((link, identity, {required cancel}) async {
      sent = identity;
      sentLink = link;
      return coreResponse(body: 'vless://inner');
    }, identity: panelIdentity).expandLinks(link, CancelToken());
    expect(text, 'vless://inner');
    expect(sentLink, link);
    expect(sent?.userAgent, 'Custom/2');
  });

  // hiddify-app#3156
  test('an indented inner link is downloaded, without the spaces', () async {
    String? sentLink;
    final text = await parser((link, identity, {required cancel}) async {
      sentLink = link;
      return coreResponse(body: 'vless://inner');
    }).expandLinks('vless://kept\n   $link  ', CancelToken());
    expect(text, 'vless://kept\nvless://inner');
    expect(sentLink, link);
  });

  test('an inner link that fails is dropped', () async {
    final text = await parser(
      (link, identity, {required cancel}) async => coreResponse(status: 404),
    ).expandLinks('vless://kept\n$link', CancelToken());
    expect(text, 'vless://kept\n');
  });
}
