@TestOn('linux')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/sso/chromium_sign_in.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

/// A sign-in site and the HTTP proxy to it in one: the browser reaches `vpn.test` only through the proxy.
Future<HttpServer> _site(void Function(HttpRequest request) answer) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    answer(request);
    await request.response.close();
  });
  return server;
}

void main() {
  final executable = Platform.environment['HIDDIFY_CHROMIUM'] ?? ChromiumSignIn.find();
  final skip = executable == null ? 'no Chromium here' : null;
  const arguments = ['--headless=new', '--no-sandbox', '--disable-gpu'];

  Future<AuthBrowserResult?> signIn(HttpServer site, AuthBrowser request) =>
      ChromiumSignIn(request, proxyPort: site.port, arguments: arguments)
          .run(executable!)
          .timeout(const Duration(seconds: 60));

  test('the cookies of the last page, also those a script cannot read', () async {
    final site = await _site((request) {
      final response = request.response;
      if (request.uri.path == '/login') {
        response.headers.add('set-cookie', 'token=ab==; HttpOnly; Path=/');
        response.redirect(Uri.parse('http://vpn.test/done'));
      }
    });
    addTearDown(site.close);
    final result = await signIn(
      site,
      AuthBrowser(url: 'http://vpn.test/login', finalUrl: 'http://vpn.test/done', cookies: ['token']),
    );
    expect(result?.finalUrl, 'http://vpn.test/done');
    expect(result?.cookies, {'token': 'ab=='});
  }, skip: skip);

  test('the address of a callback nothing listens at', () async {
    final site = await _site((request) {
      request.response.redirect(Uri.parse('http://127.0.0.1:1/?id=7'));
    });
    addTearDown(site.close);
    final result = await signIn(
      site,
      AuthBrowser(url: 'http://vpn.test/login', callbackPrefixes: ['http://127.0.0.1:']),
    );
    expect(result?.finalUrl, 'http://127.0.0.1:1/?id=7');
  }, skip: skip);

  test('the response headers', () async {
    final site = await _site((request) {
      request.response.headers
        ..add('saml-username', 'alice')
        ..add('prelogin-cookie', 'c');
    });
    addTearDown(site.close);
    final result = await signIn(
      site,
      AuthBrowser(
        url: 'http://vpn.test/login',
        headers: ['saml-username'],
        alternativeHeaders: ['prelogin-cookie', 'portal-userauthcookie'],
      ),
    );
    expect(result?.headers, {'saml-username': 'alice', 'prelogin-cookie': 'c'});
  }, skip: skip);

  test('cancelled, it closes the browser and leaves no profile', () async {
    final site = await _site((_) {});
    addTearDown(site.close);
    final browser = ChromiumSignIn(
      AuthBrowser(url: 'http://vpn.test/login', cookies: ['token']),
      proxyPort: site.port,
      arguments: arguments,
    );
    Timer(const Duration(seconds: 3), browser.cancel);
    expect(await browser.run(executable!).timeout(const Duration(seconds: 60)), isNull);
    expect(Directory.systemTemp.listSync().where((entry) => entry.path.contains('hiddify-sign-in-')), isEmpty);
  }, skip: skip);
}
