import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

/// Tells when the page a user signs in on ([AuthBrowser]) reached what the VPN server waits for, from what the
/// browser that shows it reports: each method answers with the result, or null while it is not there.
class SignInWatch {
  const SignInWatch(this.request);

  final AuthBrowser request;

  bool get wantsCookies => request.cookies.isNotEmpty;

  bool get wantsHeaders => request.headers.isNotEmpty || request.alternativeHeaders.isNotEmpty;

  /// The address whose cookies [onCookies] takes.
  Uri get cookiesOf => Uri.parse(request.finalUrl.isEmpty ? request.url : request.finalUrl);

  /// Before the browser goes to [url]: nothing listens at the address of a callback, so it is not to load it.
  AuthBrowserResult? onNavigation(String url) =>
      request.callbackPrefixes.any(url.startsWith) ? AuthBrowserResult(finalUrl: url) : null;

  /// [cookies] are those of [cookiesOf], by name, while the browser is on [page].
  AuthBrowserResult? onCookies(String page, Map<String, String> cookies) {
    if (!wantsCookies) return null;
    for (final name in request.earlyCookies) {
      if (cookies[name] case final value? when value.isNotEmpty) {
        return AuthBrowserResult(cookies: {name: value}.entries);
      }
    }
    if (request.finalUrl.isNotEmpty && !_same(page, request.finalUrl)) return null;
    final found = {for (final name in request.cookies) name: cookies[name] ?? ''};
    if (found.values.any((value) => value.isEmpty)) return null;
    return AuthBrowserResult(finalUrl: request.finalUrl, cookies: found.entries);
  }

  /// The response [headers] of a page, their names in any case.
  AuthBrowserResult? onHeaders(Map<String, String> headers) {
    if (!wantsHeaders) return null;
    final byName = {for (final header in headers.entries) header.key.toLowerCase(): header.value.trim()};
    Map<String, String> take(List<String> names) => {
      for (final name in names)
        if (byName[name.toLowerCase()] case final value? when value.isNotEmpty) name: value,
    };
    final required = take(request.headers);
    final alternatives = take(request.alternativeHeaders);
    if (required.length < request.headers.length) return null;
    if (alternatives.isEmpty && request.alternativeHeaders.isNotEmpty) return null;
    return AuthBrowserResult(headers: {...required, ...alternatives}.entries);
  }

  /// [html] of a page, for a browser that does not tell the response headers: GlobalProtect repeats them in a
  /// comment, `<!-- <saml-username>alice</saml-username><prelogin-cookie>…</prelogin-cookie> -->`.
  AuthBrowserResult? onHtml(String html) => onHeaders({
    for (final comment in RegExp('<!--(.*?)-->', dotAll: true).allMatches(html))
      for (final tag in RegExp(r'<([\w-]+)>([^<]*)</\1>').allMatches(comment[1]!)) tag[1]!: tag[2]!,
  });

  static bool _same(String page, String other) {
    final uri = Uri.tryParse(page);
    return uri != null && uri.removeFragment() == Uri.parse(other).removeFragment();
  }
}

/// The cookies of a `Cookie` header, by name; a value may have a "=" itself.
Map<String, String> parseCookieHeader(String header) => {
  for (final cookie in header.split(';'))
    if (cookie.indexOf('=') case final equals when equals > 0)
      cookie.substring(0, equals).trim(): cookie.substring(equals + 1).trim(),
};
