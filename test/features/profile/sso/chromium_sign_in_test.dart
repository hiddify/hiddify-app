// a browser that starts for the first time, on a busy computer, may take longer than the 30 seconds of a test
@Timeout(Duration(seconds: 90))
@TestOn('linux')
library;

import 'dart:async';
import 'dart:convert';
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

  Future<AuthBrowserResult?> signIn(HttpServer site, AuthBrowser request) => ChromiumSignIn(
    request,
    proxyPort: site.port,
    arguments: arguments,
  ).run(executable!).timeout(const Duration(seconds: 60));

  test('the snap of Chromium gets its profile where the app can read it too', () async {
    final home = await Directory.systemTemp.createTemp('home-');
    addTearDown(() => home.delete(recursive: true));
    Future<String> parent(String executable) async =>
        (await ChromiumSignIn.profileParent(executable, home: home.path)).path;
    final common = '${home.path}/snap/chromium/common';
    expect(await parent('/snap/bin/chromium'), common);
    expect(Directory(common).existsSync(), isTrue);

    final script = File(
      '${home.path}/chromium-browser',
    )..writeAsStringSync('#!/bin/sh\nif ! [ -x /snap/bin/chromium ]; then exit 1; fi\nexec /snap/bin/chromium "\$@"\n');
    expect(await parent(script.path), common);
    final chrome = File('${home.path}/google-chrome')..writeAsStringSync('#!/bin/bash\nexec "\$HERE/chrome" "\$@"\n');
    expect(await parent(chrome.path), Directory.systemTemp.path);
  });

  test('the browser does not wait for the keyring of the desktop', () async {
    final folder = await Directory.systemTemp.createTemp('browser-');
    addTearDown(() => folder.delete(recursive: true));
    final browser = File('${folder.path}/chrome')
      ..writeAsStringSync('#!/bin/sh\nprintf "%s\\n" "\$@" > "${folder.path}/arguments"\n');
    await Process.run('chmod', ['755', browser.path]);
    expect(await ChromiumSignIn(AuthBrowser(url: 'http://vpn.test/'), proxyPort: 1).run(browser.path), isNull);
    expect(File('${folder.path}/arguments').readAsLinesSync(), contains('--password-store=basic'));
  });

  // on a busy computer Chrome did not send `Page.frameNavigated` for one of twelve sign-ins
  test('the last page is seen also when the browser does not tell that it went there', () async {
    final folder = await Directory.systemTemp.createTemp('browser-');
    addTearDown(() => folder.delete(recursive: true));
    final devTools = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => devTools.close(force: true));
    var page = 'about:blank';
    devTools.transform(WebSocketTransformer()).listen((socket) {
      void send(Map<String, dynamic> message) => socket.add(jsonEncode(message));
      socket.listen((text) {
        final {'id': int id, 'method': String method} = jsonDecode(text as String) as Map<String, dynamic>;
        if (method == 'Page.navigate') page = 'http://vpn.test/done';
        final target = {'type': 'page', 'url': page};
        send({
          'id': id,
          'result': switch (method) {
            'Target.getTargets' => {
              'targetInfos': [target],
            },
            'Storage.getCookies' => {
              'cookies': [
                {'name': 'token', 'value': 'ab==', 'domain': 'vpn.test', 'path': '/'},
              ],
            },
            _ => const <String, dynamic>{},
          },
        });
        if (method == 'Target.setAutoAttach') {
          send({
            'method': 'Target.attachedToTarget',
            'params': {'sessionId': 's', 'targetInfo': target},
          });
        }
        if (method == 'Browser.close') File('${folder.path}/closed').createSync();
      });
    });
    final browser = File('${folder.path}/chrome')
      ..writeAsStringSync(
        '#!/bin/sh\nfor a in "\$@"; do case "\$a" in --user-data-dir=*) profile="\${a#*=}";; esac; done\n'
        'printf "${devTools.port}\\n/devtools" > "\$profile/DevToolsActivePort"\n'
        'while [ ! -e "${folder.path}/closed" ]; do sleep 0.1; done\n',
      );
    await Process.run('chmod', ['755', browser.path]);
    final signIn = ChromiumSignIn(
      AuthBrowser(url: 'http://vpn.test/login', finalUrl: 'http://vpn.test/done', cookies: ['token']),
      proxyPort: 1,
    );
    final result = await signIn.run(browser.path).timeout(const Duration(seconds: 20));
    expect(result?.finalUrl, 'http://vpn.test/done');
    expect(result?.cookies, {'token': 'ab=='});
  });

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
    Set<String> profiles() => {
      for (final entry in Directory.systemTemp.listSync())
        if (entry.path.contains('hiddify-sign-in-')) entry.path,
    };
    final before = profiles(); // of a test that failed
    Timer(const Duration(seconds: 3), browser.cancel);
    expect(await browser.run(executable!).timeout(const Duration(seconds: 60)), isNull);
    expect(profiles().difference(before), isEmpty);
  }, skip: skip);
}
