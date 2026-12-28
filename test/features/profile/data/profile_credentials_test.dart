import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/data/profile_credentials.dart';
import 'package:hiddify/features/profile/widget/credentials_dialog.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';

void main() {
  const ovpn = 'client\ndev tun\nremote vpn.example.com 1194\nauth-user-pass\n<ca>\nCA\n</ca>\n';
  final fingerprint = List.filled(32, 'ab').join();

  String stored({String username = '', List<String>? certificate = const ['CA'], List<String>? pinned}) => jsonEncode({
    'endpoints': [
      {
        'type': 'openvpn-client',
        'tag': 'vpn',
        if (username.isNotEmpty) 'username': username,
        if (username.isNotEmpty) 'password': 'old',
        'tls': {if (certificate != null) 'certificate': certificate, if (pinned != null) 'peer_fingerprint': pinned},
      },
    ],
  });

  Map<String, dynamic> endpoint(String json) =>
      ((jsonDecode(json) as Map<String, dynamic>)['endpoints'] as List).first as Map<String, dynamic>;

  group('SSTP', () {
    String sstp({String username = '', List<String>? pinned}) => jsonEncode({
      'endpoints': [
        {
          'type': 'sstp-client',
          'tag': 'vpn',
          if (username.isNotEmpty) 'username': username,
          if (username.isNotEmpty) 'password': 'old',
          'tls': {'enabled': true, if (pinned != null) 'certificate_sha256': pinned},
        },
      ],
    });

    test('keeps the credentials and the trusted certificate like OpenVPN, pinned by certificate_sha256', () {
      expect(ProfileCredentials.hasOvpnEndpoint(sstp()), isTrue);
      final saved = ProfileCredentials.ovpnJsonWithCredentials(sstp(), 'vpn', (username: 'u', password: 'p'))!;
      expect(endpoint(saved)['username'], 'u');
      expect(ProfileCredentials.ovpnUsername(saved, 'vpn'), 'u');
      final trusted = endpoint(ProfileCredentials.ovpnJsonTrusting(sstp(), 'vpn', fingerprint)!)['tls'] as Map;
      expect(trusted['certificate_sha256'], [fingerprint]);
      expect(trusted.containsKey('peer_fingerprint'), isFalse);
    });

    test('an update keeps what the user gave', () {
      final old = sstp(username: 'u', pinned: [fingerprint]);
      final carried = endpoint(ProfileCredentials.carryOvpnUserEdits(old, sstp()));
      expect(carried['username'], 'u');
      expect(carried['password'], 'old');
      expect((carried['tls'] as Map)['certificate_sha256'], [fingerprint]);
    });
  });

  group('OpenConnect', () {
    String openconnect({String username = '', Object? ca = const ['CA'], List<String>? pinned, Map<String, dynamic> more = const {}}) =>
        jsonEncode({
          'endpoints': [
            {
              'type': 'openconnect',
              'tag': 'vpn',
              'server': 'vpn.example.com:8443',
              if (username.isNotEmpty) 'username': username,
              if (username.isNotEmpty) 'password': 'old',
              ...more,
              'tls': {'certificate_authority': ?ca, 'peer_fingerprint': ?pinned},
            },
          ],
        });

    test('a trusted certificate is pinned by its public key, in place of the authority', () {
      final trusted = endpoint(ProfileCredentials.ovpnJsonTrusting(openconnect(), 'vpn', fingerprint)!)['tls'] as Map;
      expect(trusted, {
        'peer_fingerprint': ['sha256:$fingerprint'],
      });
      expect(ProfileCredentials.ovpnCasReplaced(openconnect(), 'vpn'), contains('vpn'));
    });

    test('an update keeps what the user gave while the server sends the same authority', () {
      final replaced = ProfileCredentials.ovpnCasReplaced(openconnect(), 'vpn');
      final old = openconnect(username: 'u', ca: null, pinned: ['sha256:$fingerprint']);
      final carried = endpoint(ProfileCredentials.carryOvpnEdits(old, openconnect(), casReplaced: replaced).json);
      expect(carried['username'], 'u');
      expect(carried['tls'], {
        'peer_fingerprint': ['sha256:$fingerprint'],
      });
      final other = openconnect(ca: ['OTHER']);
      expect(endpoint(ProfileCredentials.carryOvpnEdits(old, other, casReplaced: replaced).json)['tls'], {
        'certificate_authority': ['OTHER'],
      });
    });

    // an openconnect:// link gives an endpoint without "tls": the trust was gone at each update
    test('an update of an endpoint without TLS options keeps the trusted certificate', () {
      final sent = jsonEncode({
        'endpoints': [
          {'type': 'openconnect', 'tag': 'vpn', 'server': 'vpn.example.com:8443'},
        ],
      });
      final trusted = ProfileCredentials.ovpnJsonTrusting(sent, 'vpn', fingerprint)!;
      expect(endpoint(ProfileCredentials.carryOvpnEdits(trusted, sent).json)['tls'], {
        'peer_fingerprint': ['sha256:$fingerprint'],
      });
      expect(ProfileCredentials.carryOvpnEdits(sent, sent).json, sent);

      // the first certificate authority the server sends is a new one
      final none = ProfileCredentials.ovpnCasReplaced(sent, 'vpn');
      final updated = ProfileCredentials.carryOvpnEdits(trusted, sent, casReplaced: none);
      final next = ProfileCredentials.carryOvpnEdits(updated.json, openconnect(), casReplaced: updated.casReplaced);
      expect(endpoint(next.json)['tls'], {
        'certificate_authority': ['CA'],
      });

      // the certificate changes and is trusted again: the authority put aside at first is still the one
      final digests = ProfileCredentials.ovpnCasReplaced(openconnect(), 'vpn');
      final first = ProfileCredentials.ovpnJsonTrusting(openconnect(), 'vpn', fingerprint)!;
      expect({...digests, ...ProfileCredentials.ovpnCasReplaced(first, 'vpn')}, digests);

      // one more address of the same OpenVPN server
      String ovpn(List<String> hosts, Map<String, dynamic> tls) => jsonEncode({
        'endpoints': [
          {
            'type': 'openvpn-client',
            'tag': 'o',
            'servers': [
              for (final host in hosts) {'server': host, 'server_port': 1194},
            ],
            'tls': tls,
          },
        ],
      });
      final pin = {
        'peer_fingerprint': [fingerprint],
      };
      final more = ProfileCredentials.carryOvpnEdits(ovpn(['a'], pin), ovpn(['b', 'A'], {'certificate': 'CA'}));
      expect(endpoint(more.json)['tls'], pin);
      final other = ProfileCredentials.carryOvpnEdits(ovpn(['a'], pin), ovpn(['b'], {'certificate': 'CA'}));
      expect(endpoint(other.json)['tls'], {'certificate': 'CA'});

      // the certificate is not of the server that took the place, nor of another protocol there
      final moved = sent.replaceAll('vpn.example.com', 'new.example.com');
      expect(endpoint(ProfileCredentials.carryOvpnEdits(trusted, moved).json)['tls'], isNull);
      final sstp = trusted.replaceAll('"openconnect"', '"sstp-client"').replaceAll('peer_fingerprint', 'certificate_sha256');
      expect(endpoint(ProfileCredentials.carryOvpnEdits(sstp, sent).json)['tls'], isNull);
    });

    test('is asked for credentials when added, unless it signs in without them', () {
      expect(ProfileCredentials.vpnJsonNeedsCredentials(openconnect()), isTrue);
      expect(ProfileCredentials.vpnJsonServer(openconnect()), (server: 'vpn.example.com:8443', type: 'openconnect'));
      expect(ProfileCredentials.vpnJsonNeedsCredentials(openconnect(username: 'u')), isFalse);
      expect(ProfileCredentials.vpnJsonNeedsCredentials(openconnect(more: {'cookie': 'c'})), isFalse);
    });

    test('the errors of the core that credentials answer, and the ones they do not', () {
      expect(ProfileCredentials.ovpnAuthFailed('authentication failed: gateway rejected the primary credentials'), isTrue);
      expect(ProfileCredentials.ovpnAuthFailed('authentication failed: dynamic challenge required: OTP'), isFalse);
      expect(vpnServerOf('OpenConnect'), VpnServer.openconnect);
      expect(vpnServerOf('SSTP Client'), VpnServer.sstp);
      expect(vpnServerOf('OpenVPN Client'), VpnServer.openvpn);
      expect(vpnServerOf('VLESS'), isNull);
    });
  });

  group('basic auth', () {
    test('puts the credentials in the link, encoded, and reads them back', () {
      final url = ProfileCredentials.withBasicAuth('https://sub.example.com/x?a=1#n', (username: 'a@b', password: 'p:w d'));
      expect(url, 'https://a%40b:p%3Aw%20d@sub.example.com/x?a=1#n');
      expect(ProfileCredentials.basicAuthOf(url), (username: 'a@b', password: 'p:w d'));
      expect(ProfileCredentials.basicAuthOf('https://sub.example.com/x'), isNull);
    });

    test('a server asks for them by the Basic scheme only', () {
      expect(ProfileCredentials.asksBasicAuth(['Basic realm="sub"']), isTrue);
      expect(ProfileCredentials.asksBasicAuth(['Bearer, basic realm=x']), isTrue);
      expect(ProfileCredentials.asksBasicAuth(['Bearer realm="api"']), isFalse);
      expect(ProfileCredentials.asksBasicAuth([]), isFalse);
    });
  });

  group('OpenVPN file', () {
    test('a bare auth-user-pass asks for credentials, an inline block does not', () {
      expect(ProfileCredentials.ovpnNeedsCredentials(ovpn), isTrue);
      final filled = ProfileCredentials.ovpnWithCredentials(ovpn, (username: 'u', password: 'p'));
      expect(filled, endsWith('<auth-user-pass>\nu\np\n</auth-user-pass>\n'));
      expect(ProfileCredentials.ovpnNeedsCredentials(filled), isFalse);
      expect(ProfileCredentials.ovpnNeedsCredentials('vless://x@h:1#n'), isFalse);
    });

    test('new credentials replace the inline block', () {
      final once = ProfileCredentials.ovpnWithCredentials(ovpn, (username: 'u', password: 'p'));
      final twice = ProfileCredentials.ovpnWithCredentials(once, (username: 'v', password: 'q'));
      expect('<auth-user-pass>'.allMatches(twice).length, 1);
      expect(twice, contains('<auth-user-pass>\nv\nq\n'));
    });
  });

  group('OpenVPN JSON the user adds', () {
    test('an endpoint without credentials asks for them, and gets them', () {
      final json = stored();
      expect(ProfileCredentials.vpnJsonNeedsCredentials(json), isTrue);
      final filled = ProfileCredentials.vpnJsonWithCredentials(json, (username: 'u', password: 'p'));
      expect(endpoint(filled)['username'], 'u');
      expect(endpoint(filled)['password'], 'p');
      expect(ProfileCredentials.vpnJsonNeedsCredentials(filled), isFalse);
    });

    test('one endpoint alone is asked for too, named by its server', () {
      final alone = jsonEncode({
        'type': 'openvpn-client',
        'tag': 'vpn',
        'servers': [
          {'server': 'vpn.example.com', 'server_port': 1194},
        ],
      });
      expect(ProfileCredentials.vpnJsonNeedsCredentials(alone), isTrue);
      expect(ProfileCredentials.vpnJsonServer(alone), (server: 'vpn.example.com', type: 'openvpn-client'));
      final filled = jsonDecode(ProfileCredentials.vpnJsonWithCredentials(alone, (username: 'u', password: 'p'))) as Map;
      expect(filled['username'], 'u');
    });

    // hiddify-app#3116: with a subscription's lines above the JSON it was saved without asking
    test('comment lines before the JSON do not hide it, and are kept', () {
      const lines = '#profile-title: Example\r\n\n// note\n#profile-update-interval: 12\n';
      final json = '$lines${stored()}';
      expect(ProfileCredentials.vpnJsonNeedsCredentials(json), isTrue);
      final filled = ProfileCredentials.vpnJsonWithCredentials(json, (username: 'u', password: 'p'));
      expect(filled, startsWith('$lines{'));
      expect(ProfileCredentials.vpnJsonNeedsCredentials(filled), isFalse);
      expect(endpoint(filled.substring(lines.length))['username'], 'u');
      expect(ProfileCredentials.vpnJsonNeedsCredentials('$lines${stored(username: 'u')}'), isFalse);
      expect(ProfileCredentials.vpnJsonNeedsCredentials(lines), isFalse);
    });

    test('one with credentials, a static key, other configs and text are not asked for', () {
      expect(ProfileCredentials.vpnJsonNeedsCredentials(stored(username: 'u')), isFalse);
      final staticKey = jsonEncode({
        'endpoints': [
          {'type': 'openvpn-client', 'tag': 'vpn', 'mode': 'static_key'},
        ],
      });
      expect(ProfileCredentials.vpnJsonNeedsCredentials(staticKey), isFalse);
      expect(ProfileCredentials.vpnJsonNeedsCredentials('{"outbounds":[{"type":"vless"}]}'), isFalse);
      expect(ProfileCredentials.vpnJsonNeedsCredentials(ovpn), isFalse);
      expect(ProfileCredentials.vpnJsonNeedsCredentials('{not json'), isFalse);
    });

    test('an SSTP endpoint is named as one', () {
      final sstp = jsonEncode({
        'endpoints': [
          {'type': 'sstp-client', 'tag': 'vpn', 'server': 'sstp.example.com'},
        ],
      });
      expect(ProfileCredentials.vpnJsonServer(sstp), (server: 'sstp.example.com', type: 'sstp-client'));
    });
  });

  group('stored OpenVPN profile', () {
    test('sets the credentials of the endpoint', () {
      final json = ProfileCredentials.ovpnJsonWithCredentials(stored(), 'vpn', (username: 'u', password: 'p'))!;
      expect(endpoint(json)['username'], 'u');
      expect(endpoint(json)['password'], 'p');
      expect(ProfileCredentials.ovpnUsername(json, 'shown tag'), 'u', reason: 'the only endpoint');
      expect(ProfileCredentials.ovpnJsonWithCredentials('{"outbounds":[]}', 'vpn', (username: 'u', password: 'p')), isNull);
      expect(ProfileCredentials.ovpnJsonWithCredentials('not json', 'vpn', (username: 'u', password: 'p')), isNull);
    });

    // #3060: the same answer changes no config, which a hot reload would then not apply
    test('tells the same answer from a new one', () {
      final json = ProfileCredentials.ovpnJsonWithCredentials(stored(), 'vpn', (username: 'u', password: 'p'))!;
      String answer(String password) =>
          ProfileCredentials.ovpnJsonWithCredentials(json, 'vpn', (username: 'u', password: password))!;
      expect(ProfileCredentials.sameConfig(jsonEncode(jsonDecode(json)), answer('p')), isTrue);
      expect(ProfileCredentials.sameConfig(json, answer('q')), isFalse);
    });

    // #2989: an OpenVPN endpoint of the unblocker's profile shows in the core as
    // "<tag> § 🔓 Unblocker · Profile"; its credentials go in that profile, under its own tag
    test('the credentials of a chain hop proxy go in its endpoint by its own tag', () {
      final two = jsonEncode({
        'endpoints': [
          {'type': 'openvpn-client', 'tag': '10.0.0.1 § 0'},
          {'type': 'openvpn-client', 'tag': '10.0.0.2 § 1'},
        ],
      });
      const shown = '10.0.0.2 § 1 § 🔓 Unblocker · Profile';
      expect(ProfileCredentials.ovpnJsonWithCredentials(two, shown, (username: 'u', password: 'p')), isNull);
      final member = chainProfileMemberOf(shown)!;
      final json = ProfileCredentials.ovpnJsonWithCredentials(two, member.tag, (username: 'u', password: 'p'))!;
      final endpoints = (jsonDecode(json) as Map<String, dynamic>)['endpoints'] as List;
      expect((endpoints[0] as Map).containsKey('username'), isFalse);
      expect((endpoints[1] as Map)['username'], 'u');
    });

    test('trusting a certificate pins it in place of the certificate authority', () {
      final json = ProfileCredentials.ovpnJsonTrusting(stored(), 'vpn', fingerprint)!;
      final tls = endpoint(json)['tls'] as Map<String, dynamic>;
      expect(tls.containsKey('certificate'), isFalse);
      expect(tls['peer_fingerprint'], [fingerprint]);
    });

    test('an update keeps what the user gave where the server sends none', () {
      final old = stored(username: 'u', certificate: null, pinned: [fingerprint]);
      final carried = endpoint(ProfileCredentials.carryOvpnUserEdits(old, stored()));
      expect(carried['username'], 'u');
      expect(carried['password'], 'old');
      expect((carried['tls'] as Map)['peer_fingerprint'], [fingerprint]);
      expect((carried['tls'] as Map).containsKey('certificate'), isFalse);

      final serverSent = stored(username: 'server');
      expect(ProfileCredentials.carryOvpnUserEdits(stored(username: 'u'), serverSent), serverSent);
      final providerPinned = stored(certificate: null, pinned: [List.filled(32, 'cd').join()]);
      expect(ProfileCredentials.carryOvpnUserEdits(old.replaceAll('"username":"u",', ''), providerPinned), isNot(contains(fingerprint)));
    });

    // The trust replaces the server's certificate authority. An update keeps it, update after
    // update, while the server sends the same authority; once the server sends another one, that
    // one is used, and the user is asked again only if it does not verify the server either.
    test('an update keeps the trust only while the server sends the same certificate authority', () {
      final digests = ProfileCredentials.ovpnCasReplaced(stored(), 'vpn');
      expect(digests.keys, ['vpn']);
      // the core may store a list of one as the value alone: the same authority
      expect(ProfileCredentials.ovpnCasReplaced(stored().replaceAll('["CA"]', '"CA"'), 'vpn'), digests);

      final trusted = ProfileCredentials.ovpnJsonTrusting(stored(), 'vpn', fingerprint)!;
      var update = ProfileCredentials.carryOvpnEdits(trusted, stored(), casReplaced: digests);
      expect((endpoint(update.json)['tls'] as Map)['peer_fingerprint'], [fingerprint]);
      expect(update.casReplaced, digests);
      // and again at the next update, from the profile the last one stored
      update = ProfileCredentials.carryOvpnEdits(update.json, stored(), casReplaced: update.casReplaced);
      expect((endpoint(update.json)['tls'] as Map)['peer_fingerprint'], [fingerprint]);

      final changed = stored(certificate: ['NEW CA']);
      final next = ProfileCredentials.carryOvpnEdits(update.json, changed, casReplaced: update.casReplaced);
      expect(next.json, changed, reason: 'the new authority is used, not the old trust');
      expect(next.casReplaced, isEmpty);

      // a trust kept by an older version, with no digest: carried, and its authority remembered
      final legacy = ProfileCredentials.carryOvpnEdits(trusted, stored());
      expect((endpoint(legacy.json)['tls'] as Map)['peer_fingerprint'], [fingerprint]);
      expect(legacy.casReplaced, digests);
    });

    test('an update gives a server nothing of the one that had its tag before', () {
      Map<String, dynamic> vpn(String tag, String server, {bool trusted = false}) => {
        'type': 'openvpn-client',
        'tag': tag,
        'server': server,
        'server_port': 1194,
        if (trusted) 'username': 'u',
        if (trusted) 'password': 'p',
        'tls': trusted
            ? {'peer_fingerprint': fingerprint}
            : {
                'certificate': ['CA'],
              },
      };
      String profile(List<Map<String, dynamic>> endpoints) => jsonEncode({'endpoints': endpoints});
      // the link before "vpn 2" is gone and one is added after it: its tag names another server now
      final old = profile([vpn('vpn 1', 'a.example.com'), vpn('vpn 2', 'b.example.com', trusted: true)]);
      final now = profile([vpn('vpn 1', 'b.example.com'), vpn('vpn 2', 'c.example.com')]);
      final config = jsonDecode(ProfileCredentials.carryOvpnUserEdits(old, now)) as Map<String, dynamic>;
      final [b, c] = (config['endpoints'] as List).cast<Map<String, dynamic>>();
      expect(b['username'], 'u');
      expect((b['tls'] as Map)['peer_fingerprint'], [fingerprint]);
      expect(c.containsKey('username'), isFalse);
      expect((c['tls'] as Map)['certificate'], ['CA']);
    });
  });

  group('endpoint errors', () {
    test('reads the fingerprint an untrusted certificate offers', () {
      final directive = ProfileCredentials.displayFingerprint(fingerprint);
      final error = 'peer certificate verification failed | peer certificate not trusted: x509: certificate signed by '
          'unknown authority; to trust it: peer-fingerprint $directive';
      expect(ProfileCredentials.ovpnUntrustedFingerprint(error), fingerprint);
      expect(ProfileCredentials.ovpnUntrustedFingerprint('authentication failed: terminal (auth-retry none)'), isNull);
      expect(ProfileCredentials.ovpnAuthFailed('authentication failed: terminal (auth-retry none)'), isTrue);
      expect(ProfileCredentials.ovpnAuthFailed('authentication failed: temporary failure: try later'), isFalse);
    });
  });
}
