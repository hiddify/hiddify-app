import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:hiddify/features/profile/sso/sign_in_watch.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:path/path.dart' as p;

/// Shows the sign-in page in the Chrome, Edge or Chromium of the computer, for Windows and Linux, where the
/// app has no web view. The browser starts with an empty profile of its own, which is deleted after it, so the
/// app sees nothing of the user's browsing. It is followed over the DevTools protocol, the only way to
/// read the cookies and response headers that answer the server.
class ChromiumSignIn {
  ChromiumSignIn(this.request, {required this.proxyPort, this.arguments = const []});

  final AuthBrowser request;

  /// The core's SignInProxy.
  final int proxyPort;

  /// More arguments of the browser (the test's).
  final List<String> arguments;

  late final _watch = SignInWatch(request);
  final _result = Completer<AuthBrowserResult?>();

  /// The DevTools session of each tab.
  final _tabs = <String>{};
  WebSocket? _socket;
  var _lastId = 0;
  final _replies = <int, Completer<Map<String, dynamic>>>{};
  bool _opened = false;

  /// The browser to use; null when none is installed.
  static String? find() {
    final candidates = Platform.isWindows
        ? [
            for (final root in ['ProgramFiles(x86)', 'ProgramFiles', 'LOCALAPPDATA'])
              if (Platform.environment[root] case final folder?)
                for (final path in [
                  r'Microsoft\Edge\Application\msedge.exe',
                  r'Google\Chrome\Application\chrome.exe',
                  r'Chromium\Application\chrome.exe',
                  r'BraveSoftware\Brave-Browser\Application\brave.exe',
                ])
                  p.join(folder, path),
          ]
        : [
            for (final name in [
              'google-chrome',
              'google-chrome-stable',
              'chromium',
              'chromium-browser',
              'microsoft-edge',
              'microsoft-edge-stable',
              'brave-browser',
            ])
              for (final folder in (Platform.environment['PATH'] ?? '').split(':'))
                if (folder.isNotEmpty) p.join(folder, name),
          ];
    return candidates.where((path) => File(path).existsSync()).firstOrNull;
  }

  /// Where the folder of the browser's empty profile goes: the system's temporary folder, but for the snap
  /// of Chromium, Ubuntu's own. A snap has a `/tmp` of its own, so the app never saw the port its DevTools
  /// listen on; the snap's folder in the user's home both can use.
  static Future<Directory> profileParent(String executable, {String? home}) async {
    final userHome = home ?? Platform.environment['HOME'];
    final snap = Platform.isLinux && userHome != null ? await _snapOf(executable) : null;
    if (snap == null) return Directory.systemTemp;
    return Directory(p.join(userHome!, 'snap', snap, 'common')).create(recursive: true);
  }

  /// The name of the snap [executable] starts; null when it is none.
  static Future<String?> _snapOf(String executable) async {
    final inSnap = RegExp(r'^/snap/bin/([\w-]+)$');
    if (inSnap.firstMatch(executable)?[1] case final name?) return name;
    // Ubuntu's package chromium-browser is a script that starts the snap; the browsers themselves are large
    final file = File(executable);
    if (await file.length() > 65536) return null;
    final script = utf8.decode(await file.readAsBytes(), allowMalformed: true);
    if (!script.startsWith('#!')) return null;
    return RegExp(r'/snap/bin/([\w-]+)').firstMatch(script)?[1];
  }

  /// Closes the browser; [run] then answers null.
  void cancel() => _finish(null);

  void _finish(AuthBrowserResult? result) {
    if (!_result.isCompleted) _result.complete(result);
  }

  /// Opens [executable] and waits for the sign-in: null when the user closed the browser, or [cancel].
  Future<AuthBrowserResult?> run(String executable) async {
    final profile = await (await profileParent(executable)).createTemp('hiddify-sign-in-');
    Process? process;
    Timer? poll;
    try {
      process = await Process.start(executable, [
        '--user-data-dir=${profile.path}',
        '--remote-debugging-port=0',
        '--proxy-server=http://127.0.0.1:$proxyPort',
        '--no-first-run',
        '--no-default-browser-check',
        '--disable-extensions',
        '--disable-sync',
        // on Linux it waits for the desktop's keyring otherwise, before the first page: one that is locked, as after
        // an automatic login, asks for a password, and one that does not answer kept the page empty
        '--password-store=basic',
        '--new-window',
        ...arguments,
        'about:blank',
      ]);
      unawaited(process.stdout.drain<void>());
      unawaited(process.stderr.drain<void>());
      unawaited(process.exitCode.then((_) => _finish(null)));
      final address = await _devTools(File(p.join(profile.path, 'DevToolsActivePort')));
      if (address == null) return null;
      final socket = _socket = await WebSocket.connect(
        address,
        // the address is this computer's: never through a proxy of the environment
        customClient: HttpClient()..findProxy = (_) => 'DIRECT',
      );
      socket.listen(_onMessage, onDone: () => _finish(null), onError: (_) => _finish(null));
      // each tab, those the page opens too
      await _send('Target.setAutoAttach', {'autoAttach': true, 'waitForDebuggerOnStart': false, 'flatten': true});
      if (_watch.wantsCookies) {
        poll = Timer.periodic(const Duration(milliseconds: 500), (_) => _readCookies());
      }
      return await _result.future;
    } finally {
      poll?.cancel();
      await _close(process);
      await _delete(profile);
    }
  }

  /// The address the browser writes to [file] once it listens; null when the sign-in ended before.
  Future<String?> _devTools(File file) async {
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (!_result.isCompleted) {
      final lines = file.existsSync() ? await file.readAsLines() : const <String>[];
      if (lines.length > 1) return 'ws://127.0.0.1:${lines[0]}${lines[1]}';
      if (DateTime.now().isAfter(deadline)) throw TimeoutException('the browser did not start');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return null;
  }

  Future<Map<String, dynamic>> _send(String method, [Map<String, dynamic> params = const {}, String? session]) {
    final id = ++_lastId;
    final reply = _replies[id] = Completer<Map<String, dynamic>>();
    _socket?.add(jsonEncode({'id': id, 'method': method, 'params': params, 'sessionId': ?session}));
    return reply.future;
  }

  void _onMessage(dynamic text) {
    final message = jsonDecode(text as String) as Map<String, dynamic>;
    if (message['id'] case final int id) {
      _replies.remove(id)?.complete(message['result'] as Map<String, dynamic>? ?? const {});
      return;
    }
    final params = message['params'] as Map<String, dynamic>? ?? const {};
    switch (message['method']) {
      case 'Target.attachedToTarget':
        unawaited(_onTab(params['sessionId'] as String, params['targetInfo'] as Map<String, dynamic>));
      case 'Target.detachedFromTarget':
        // on a Mac or with a background app the browser stays after its last tab
        if (_tabs.remove(params['sessionId']) && _tabs.isEmpty) _finish(null);
      case 'Network.requestWillBeSent' when params['type'] == 'Document':
        _onHeaders(params['redirectResponse']);
        final result = _watch.onNavigation((params['request'] as Map<String, dynamic>)['url'] as String);
        if (result != null) _finish(result);
      case 'Network.responseReceived' when params['type'] == 'Document':
        _onHeaders(params['response']);
    }
  }

  Future<void> _onTab(String session, Map<String, dynamic> target) async {
    if (target['type'] != 'page') return;
    _tabs.add(session);
    final first = !_opened;
    _opened = true;
    // before the page is opened, as its first response may be the answer
    await _send('Network.enable', const {}, session);
    if (first) unawaited(_send('Page.navigate', {'url': request.url}, session));
  }

  void _onHeaders(Object? response) {
    if (response is! Map<String, dynamic>) return;
    final headers = response['headers'] as Map<String, dynamic>;
    final result = _watch.onHeaders({for (final header in headers.entries) header.key: '${header.value}'});
    if (result != null) _finish(result);
  }

  /// Asks which pages are open too, each time: on a busy computer the browser never tells some of the navigations
  /// (`Page.frameNavigated`), and a user who had signed in waited for good.
  Future<void> _readCookies() async {
    final targets = await _send('Target.getTargets');
    final reply = await _send('Storage.getCookies');
    final of = _watch.cookiesOf;
    final cookies = <String, String>{};
    for (final cookie in (reply['cookies'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      final domain = cookie['domain'] as String;
      // with a leading dot the cookie is for the subdomains too
      final matches = domain.startsWith('.') ? '.${of.host}'.endsWith(domain) : of.host == domain;
      if (matches && _covers(cookie['path'] as String, of.path)) {
        cookies[cookie['name'] as String] = cookie['value'] as String;
      }
    }
    for (final target in (targets['targetInfos'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      if (target['type'] != 'page') continue;
      final result = _watch.onCookies(target['url'] as String, cookies);
      if (result != null) return _finish(result);
    }
  }

  /// Whether a cookie for [path] is sent to [page] (RFC 6265, 5.1.4).
  static bool _covers(String path, String page) {
    final target = page.isEmpty ? '/' : page;
    return target == path || target.startsWith(path.endsWith('/') ? path : '$path/');
  }

  Future<void> _close(Process? process) async {
    if (process == null) return;
    // asked to, it closes all of its processes; killed, on Windows the others stay and lock the profile
    if (_socket != null) unawaited(_send('Browser.close'));
    if (_socket == null) process.kill();
    await process.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        process.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
    await _socket?.close();
  }

  /// The browser's last processes hold files of [profile] for a moment after it ended.
  static Future<void> _delete(Directory profile) async {
    for (var tries = 0; tries < 10; tries++) {
      try {
        return await profile.delete(recursive: true).then((_) {});
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
  }
}
