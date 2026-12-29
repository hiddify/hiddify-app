import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/features/profile/sso/chromium_sign_in.dart';
import 'package:hiddify/features/profile/sso/sign_in_watch.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Has the user sign in to a VPN server on its web page ([request], single sign-on), and pops the
/// [AuthBrowserResult] that answers the server, or null when cancelled. The page is shown in the app on
/// Android, iOS and macOS, and in a window of Chrome, Edge or Chromium on Windows and Linux.
/// Once [withdrawn] completes, the login that waited is gone, and it closes as if cancelled.
class BrowserSignInDialog extends ConsumerStatefulWidget {
  const BrowserSignInDialog({
    super.key,
    required this.title,
    required this.name,
    required this.request,
    required this.openProxy,
    this.withdrawn,
  });

  final String title;
  final String name;
  final AuthBrowser request;

  /// The port of the proxy the page goes through (ProxyRepository.signInProxy), open while it is listened to.
  final Stream<int> Function() openProxy;
  final Future<void>? withdrawn;

  /// Whether the app shows the page itself.
  static bool get embedded => PlatformUtils.isMobile || PlatformUtils.isMacOS;

  /// Why the page may stay empty in VPN mode where the web view is too old to take the core's proxy: it goes into
  /// the VPN that waits for this sign-in. It loads all the same while another proxy is in use.
  static String oldSystemHint(Translations t) => t.pages.profiles.credentials.browserOldSystem(
    system: PlatformUtils.isIOS
        ? 'iOS 17'
        : PlatformUtils.isMacOS
        ? 'macOS 14'
        : 'Android System WebView 72',
  );

  @override
  ConsumerState<BrowserSignInDialog> createState() => _BrowserSignInDialogState();
}

class _BrowserSignInDialogState extends ConsumerState<BrowserSignInDialog> with AppLogger {
  static const _platform = MethodChannel('com.hiddify.app/platform');

  late final _watch = SignInWatch(widget.request);
  StreamSubscription<int>? _proxy;
  Timer? _retry;
  Timer? _poll;
  WebViewController? _web;
  ChromiumSignIn? _browser;
  bool _started = false;
  bool _closed = false;
  int _progress = 0;

  /// The page takes the way of the connection that waits for it, see [oldSystemHint].
  bool _throughVpn = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.withdrawn?.then((_) => _close(null));
    _openProxy();
  }

  @override
  void dispose() {
    _closed = true;
    _retry?.cancel();
    _poll?.cancel();
    _proxy?.cancel();
    _browser?.cancel();
    if (_web != null) unawaited(_forget());
    super.dispose();
  }

  /// Leaves nothing of the sign-in in the app's web view, for the next one and for another account.
  static Future<void> _forget() async {
    await WebViewCookieManager().clearCookies();
    await _useProxy(null);
  }

  static Future<bool> _useProxy(int? port) async =>
      await _platform.invokeMethod<bool>('sign_in_proxy', {'port': port}) ?? false;

  void _close(AuthBrowserResult? result) {
    if (_closed || !mounted) return;
    _closed = true;
    // this route, not the top one: another dialog may be open over it
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    Navigator.of(context).removeRoute(route, result);
  }

  /// The proxy ends when the app goes to the background, as for an authenticator app: the clients of the core
  /// are replaced then. The page stays, and gets the new one.
  void _openProxy() {
    if (_closed) return;
    void again() {
      if (!_closed) _retry = Timer(const Duration(seconds: 1), _openProxy);
    }

    _proxy = widget.openProxy().listen(
      (port) => unawaited(_onProxy(port)),
      onError: (Object error) {
        loggy.debug("the sign-in proxy ended", error);
      },
      onDone: again,
    );
  }

  Future<void> _onProxy(int port) async {
    try {
      if (!BrowserSignInDialog.embedded) {
        if (!_started) await _runBrowser(port);
        return;
      }
      if (!await _useProxy(port)) {
        loggy.warning("this web view takes no proxy: the sign-in page goes as the app does");
        final mode = ref.read(ConfigOptions.serviceMode).effective(killSwitch: ref.read(ConfigOptions.killSwitch));
        _throughVpn = mode != ServiceMode.proxy && mode != ServiceMode.systemProxy;
      }
      if (!_started) await _openPage();
    } catch (error, stackTrace) {
      loggy.warning("could not open the sign-in page", error, stackTrace);
      _fail((t) => t.pages.profiles.credentials.browserFailed);
    }
  }

  void _fail(String Function(Translations t) text) {
    if (!mounted) return;
    setState(() => _error = text(ref.read(translationsProvider).requireValue));
  }

  Future<void> _runBrowser(int port) async {
    _started = true;
    final executable = ChromiumSignIn.find();
    if (executable == null) {
      return _fail((t) => t.pages.profiles.credentials.browserMissing);
    }
    final browser = _browser = ChromiumSignIn(widget.request, proxyPort: port);
    _close(await browser.run(executable));
  }

  Future<void> _openPage() async {
    _started = true;
    await WebViewCookieManager().clearCookies();
    if (_closed) return;
    final web = WebViewController();
    await web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await web.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (navigation) {
          if (navigation.isMainFrame && _navigated(navigation.url)) return NavigationDecision.prevent;
          final scheme = Uri.tryParse(navigation.url)?.scheme;
          // a link that opens another app is not followed
          return const {'https', 'http', 'about', 'data', 'blob'}.contains(scheme)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
        // not every redirect asks first
        onPageStarted: _navigated,
        onPageFinished: (_) => unawaited(_check(html: true)),
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
      ),
    );
    if (_closed) return;
    setState(() => _web = web);
    if (_watch.wantsCookies) _poll = Timer.periodic(const Duration(milliseconds: 500), (_) => _check());
    await web.loadRequest(Uri.parse(widget.request.url));
  }

  bool _navigated(String url) {
    final result = _watch.onNavigation(url);
    if (result != null) _close(result);
    return result != null;
  }

  Future<void> _check({bool html = false}) async {
    final web = _web;
    if (web == null || _closed) return;
    AuthBrowserResult? result;
    if (_watch.wantsCookies) result = _watch.onCookies(await web.currentUrl() ?? '', await _cookies());
    if (html && _watch.wantsHeaders) {
      // with the comments around the document itself, which its outerHTML leaves out
      final page = await web.runJavaScriptReturningResult('new XMLSerializer().serializeToString(document)');
      result = _watch.onHtml(_unquoted('$page'));
    }
    if (result != null) _close(result);
  }

  /// Android gives what a script returns as JSON, iOS and macOS as it is.
  static String _unquoted(String value) => PlatformUtils.isAndroid ? '${jsonDecode(value)}' : value;

  Future<Map<String, String>> _cookies() async {
    if (PlatformUtils.isAndroid) {
      // not the plugin's: it cuts a value at its last "="
      return parseCookieHeader(
        await _platform.invokeMethod<String>('sign_in_cookies', {'url': '${_watch.cookiesOf}'}) ?? '',
      );
    }
    return {
      for (final cookie in await WebViewCookieManager().getCookies(domain: _watch.cookiesOf)) cookie.name: cookie.value,
    };
  }

  Future<void> _back() async {
    final web = _web;
    if (web != null && await web.canGoBack()) return web.goBack();
    _close(null);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider).requireValue;
    final web = _web;
    if (web == null || _error != null) {
      return AlertDialog(
        title: Text(widget.title),
        content: ConstrainedBox(
          constraints: AlertDialogConst.boxConstraints,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error case final error?)
                Text(error)
              else ...[
                if (!BrowserSignInDialog.embedded) ...[
                  Text(t.pages.profiles.credentials.browserMsg(name: widget.name)),
                  const SizedBox(height: 16),
                ],
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => _close(null), child: Text(_error == null ? t.common.cancel : t.common.close)),
        ],
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: CloseButton(onPressed: () => _close(null)),
            title: Text(widget.title),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: _progress < 100 ? LinearProgressIndicator(value: _progress / 100) : const SizedBox(height: 4),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (_throughVpn)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(BrowserSignInDialog.oldSystemHint(t), style: Theme.of(context).textTheme.bodySmall),
                  ),
                Expanded(child: WebViewWidget(controller: web)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
