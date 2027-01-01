import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/profile/data/http_proxy_link.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';

void main() {
  group('mayBeProxy', () {
    test('an http(s) link with a port and no path can be a proxy', () {
      expect(HttpProxyLink.mayBeProxy('http://1.2.3.4:8080'), isTrue);
      expect(HttpProxyLink.mayBeProxy('http://user:pass@1.2.3.4:8080#home'), isTrue);
      expect(HttpProxyLink.mayBeProxy('https://proxy.example.com:443/?sni=a.example.com'), isTrue);
      expect(HttpProxyLink.mayBeProxy('http://proxy.example.com:8080/?fm=%7B%7D'), isTrue, reason: 'a mask');
      expect(HttpProxyLink.mayBeProxy(' http://[::1]:3128/ '), isTrue);
      expect(HttpProxyLink.mayBeProxy('http://user:pass@1.2.3.4:80#home'), isTrue);
    });

    test('a link with a path, without a port, or of another scheme is not', () {
      expect(HttpProxyLink.mayBeProxy('https://example.com:2096/sub/abc'), isFalse);
      expect(HttpProxyLink.mayBeProxy('https://example.com/'), isFalse);
      expect(HttpProxyLink.mayBeProxy('http://example.com'), isFalse);
      expect(HttpProxyLink.mayBeProxy('socks://1.2.3.4:1080'), isFalse);
      expect(HttpProxyLink.mayBeProxy('vless://id@1.2.3.4:443'), isFalse);
    });

    test('a link whose query is not only proxy options is a subscription', () {
      // a panel's subscription that is down must show its own failure, not become a proxy
      expect(HttpProxyLink.mayBeProxy('https://panel.example.com:2096?token=abc'), isFalse);
      expect(HttpProxyLink.mayBeProxy('https://panel.example.com:2096/?sni=a.example.com&token=abc'), isFalse);
      expect(HttpProxyLink.mayBeProxy('https://proxy.example.com:443?allow_insecure=1&SNI=a.example.com'), isTrue);
    });
  });

  group('orAsProxy', () {
    const proxy = 'http://user:pass@1.2.3.4:8080#home';
    TaskEither<ProfileFailure, Unit> failing(ProfileFailure f) => TaskEither.left(f);
    final ok = TaskEither<ProfileFailure, Unit>.right(unit);

    test('a proxy link that can not be downloaded is added as a proxy', () async {
      var added = 0;
      final refused = failing(const ProfileFailure.download(DownloadProblem.refused));
      final result = await HttpProxyLink.orAsProxy(proxy, refused, () {
        added++;
        return ok;
      }).run();
      expect(result.isRight(), isTrue);
      expect(added, 1);
    });

    test('a server that answers with nothing is a proxy, one that answers with a page is not', () async {
      var added = 0;
      TaskEither<ProfileFailure, Unit> addProxy() {
        added++;
        return ok;
      }

      final empty = await HttpProxyLink.orAsProxy(
        proxy,
        failing(ProfileFailure.invalidConfig('empty', null, ReceivedSubscription.text(' \n'))),
        addProxy,
      ).run();
      expect(empty.isRight(), isTrue);
      expect(added, 1);

      final page = await HttpProxyLink.orAsProxy(
        proxy,
        failing(ProfileFailure.invalidConfig('html', null, ReceivedSubscription.text('<html></html>'))),
        addProxy,
      ).run();
      expect(page.isLeft(), isTrue);
      expect(added, 1);
    });

    test('a bad status from the proxy (400, 407) also means it is a proxy', () async {
      final result = await HttpProxyLink.orAsProxy(
        proxy,
        failing(const ProfileFailure.download(DownloadProblem.badStatus, statusCode: 407)),
        () => ok,
      ).run();
      expect(result.isRight(), isTrue);
    });

    test('a link that downloads stays a subscription', () async {
      var added = 0;
      final result = await HttpProxyLink.orAsProxy(proxy, ok, () {
        added++;
        return ok;
      }).run();
      expect(result.isRight(), isTrue);
      expect(added, 0);
    });

    test('the download failure is shown when the core does not take the link as a proxy', () async {
      const failure = ProfileFailure.download(DownloadProblem.timeout);
      final result = await HttpProxyLink.orAsProxy(
        proxy,
        failing(failure),
        () => failing(const ProfileFailure.invalidConfig('not a proxy')),
      ).run();
      expect(result.getLeft().toNullable(), failure);
    });

    test('a subscription link with a path, a web login, a bad config or a cancel is not tried as a proxy', () async {
      var added = 0;
      TaskEither<ProfileFailure, Unit> addProxy() {
        added++;
        return ok;
      }

      await HttpProxyLink.orAsProxy(
        'https://example.com:2096/sub/abc',
        failing(const ProfileFailure.download(DownloadProblem.notFound)),
        addProxy,
      ).run();
      final login = failing(const ProfileFailure.download(DownloadProblem.authRequired));
      await HttpProxyLink.orAsProxy(proxy, login, addProxy).run();
      for (final answer in [
        DownloadProblem.denied,
        DownloadProblem.notFound,
        DownloadProblem.serverError,
        DownloadProblem.tooManyRequests,
        DownloadProblem.tooLarge,
        DownloadProblem.noInternet,
        DownloadProblem.dns,
      ]) {
        await HttpProxyLink.orAsProxy(proxy, failing(ProfileFailure.download(answer)), addProxy).run();
      }
      await HttpProxyLink.orAsProxy(proxy, failing(const ProfileFailure.invalidConfig('x')), addProxy).run();
      await HttpProxyLink.orAsProxy(proxy, failing(const ProfileFailure.cancelByUser()), addProxy).run();
      expect(added, 0);
    });
  });

  group('couldNotDownload', () {
    test('a core that could not be asked says nothing about the link', () {
      expect(
        HttpProxyLink.couldNotDownload(
          const ProfileFailure.download(DownloadProblem.unknown, detail: ProfileParser.coreUnavailable),
        ),
        isFalse,
      );
      expect(HttpProxyLink.couldNotDownload(const ProfileFailure.download(DownloadProblem.unknown)), isTrue);
    });
  });
}
