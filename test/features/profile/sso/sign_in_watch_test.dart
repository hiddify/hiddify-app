import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/sso/sign_in_watch.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

void main() {
  test('AnyConnect: the token cookie, once the page is the last one', () {
    final watch = SignInWatch(
      AuthBrowser(
        url: 'https://vpn.example.com/+CSCOE+/saml/sp/login?tgname=x',
        finalUrl: 'https://vpn.example.com/+CSCOE+/saml_ac_login.html',
        cookies: ['acSamlv2Token'],
        earlyCookies: ['acSamlv2Error'],
      ),
    );
    expect(watch.cookiesOf.path, '/+CSCOE+/saml_ac_login.html');
    expect(watch.onCookies('https://login.example.org/', {'acSamlv2Token': 'x'}), isNull);
    expect(watch.onCookies(watch.request.finalUrl, {'acSamlv2Token': ''}), isNull);
    final result = watch.onCookies('${watch.request.finalUrl}#top', {'acSamlv2Token': 'ab==', 'other': 'y'})!;
    expect(result.finalUrl, watch.request.finalUrl);
    expect(result.cookies, {'acSamlv2Token': 'ab=='});

    final failed = watch.onCookies('https://login.example.org/', {'acSamlv2Error': 'denied'})!;
    expect(failed.finalUrl, isEmpty, reason: 'the core takes it only alone');
    expect(failed.cookies, {'acSamlv2Error': 'denied'});
  });

  test('F5: whichever page has all of the cookies', () {
    final watch = SignInWatch(AuthBrowser(url: 'https://vpn.example.com', cookies: ['MRHSession', 'F5_ST']));
    expect(watch.onCookies('https://vpn.example.com/my.policy', {'MRHSession': 'a'}), isNull);
    final result = watch.onCookies('https://vpn.example.com/vdesk', {'MRHSession': 'a', 'F5_ST': 'b'})!;
    expect(result.cookies, {'MRHSession': 'a', 'F5_ST': 'b'});
  });

  test('Fortinet: the address of the callback', () {
    final watch = SignInWatch(AuthBrowser(url: 'https://vpn', callbackPrefixes: ['http://127.0.0.1:']));
    expect(watch.onNavigation('https://vpn/remote/saml'), isNull);
    expect(watch.onNavigation('http://127.0.0.1:8020/?id=1')!.finalUrl, 'http://127.0.0.1:8020/?id=1');
  });

  test('GlobalProtect: the response headers, or the comment that repeats them', () {
    final watch = SignInWatch(
      AuthBrowser(
        url: 'https://vpn',
        headers: ['saml-username'],
        alternativeHeaders: ['prelogin-cookie', 'portal-userauthcookie'],
      ),
    );
    expect(watch.onHeaders({'Saml-Username': 'alice'}), isNull);
    expect(watch.onHeaders({'prelogin-cookie': 'c'}), isNull);
    const answer = {'saml-username': 'alice', 'prelogin-cookie': 'c+/='};
    expect(watch.onHeaders({'Saml-Username': 'alice', 'Prelogin-Cookie': 'c+/='})!.headers, answer);
    expect(
      watch
          .onHtml(
            '<html><!-- <saml-auth-status>1</saml-auth-status><prelogin-cookie>c+/=</prelogin-cookie>\n'
            '<saml-username>alice</saml-username> --><body>Login Successful!</body></html>',
          )!
          .headers,
      answer,
    );
    expect(watch.onHtml('<saml-username>alice</saml-username><prelogin-cookie>c</prelogin-cookie>'), isNull);
  });

  test('a cookie value keeps its "="', () {
    expect(parseCookieHeader('a=b==; c=; d'), {'a': 'b==', 'c': ''});
    expect(parseCookieHeader(''), isEmpty);
  });
}
