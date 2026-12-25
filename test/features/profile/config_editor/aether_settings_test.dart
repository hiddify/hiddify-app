import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/config_editor/model/aether_settings.dart';

void main() {
  Map<String, String> query(AetherSettings settings) => Uri.parse(settings.link).queryParameters;

  test('the defaults make a scanning MASQUE link', () {
    expect(const AetherSettings().link, 'aether://?protocol=masque&transport=h3&ip=v4&scan=balanced#Aether');
  });

  test('WireGuard takes the noise and none of the MASQUE settings', () {
    const settings = AetherSettings(
      protocol: AetherProtocol.wireGuard,
      noise: 'sip',
      noiseCount: '3-7',
      noiseSize: ' 20 ',
      http2: true,
      opener: 'stun',
      serverName: 'example.com',
      fragment: true,
      country: 'DE',
      ipv6: true,
      scan: AetherScan.thorough,
    );
    expect(query(settings), {
      'protocol': 'wg',
      'ip': 'v6',
      'scan': 'thorough',
      'ifpm': 'sip',
      'ifp': '3-7',
      'ifps': '20',
    });
    expect(settings.usesPsiphon, isFalse);
    expect(query(settings.copyWith(noise: AetherSettings.off)), {
      'protocol': 'wg',
      'ip': 'v6',
      'scan': 'thorough',
      'noize': 'off',
    });
  });

  test('MASQUE takes the opener over HTTP/3 only, and no noise', () {
    const settings = AetherSettings(noise: 'sip', opener: 'stun', serverName: 'a.com, *.b.com', fragment: true);
    expect(query(settings), {
      'protocol': 'masque',
      'transport': 'h3',
      'ip': 'v4',
      'scan': 'balanced',
      'opener': 'stun',
      'sni': 'a.com, *.b.com',
      'fragment': '1',
    });
    expect(query(settings.copyWith(http2: true)), isNot(contains('opener')));
  });

  test('the exit country goes to what the protocol dials it with, and never to a mix the core refuses', () {
    const masque = AetherSettings(country: 'DE');
    expect(query(masque)['handshake_via'], 'DE');
    expect(masque.usesPsiphon, isTrue);
    for (final refused in [
      masque.copyWith(http2: true),
      masque.copyWith(ipv6: true),
      masque.copyWith(endpoint: '[2606:4700:103::1]:443'),
    ]) {
      expect(query(refused), isNot(contains('handshake_via')));
      expect(refused.usesPsiphon, isFalse);
    }
    // an IPv4 endpoint is dialed over IPv4, whatever was chosen for the scan
    expect(query(masque.copyWith(ipv6: true, endpoint: '1.1.1.1:443')), containsPair('handshake_via', 'DE'));
    // Germany is not one of the NAT64 countries
    final inMasque = masque.copyWith(protocol: AetherProtocol.wireGuardInMasque);
    expect(query(inMasque).keys, isNot(anyElement(anyOf('nat64', 'handshake_via'))));
    expect(query(inMasque.copyWith(country: 'NL'))['nat64'], 'NL');
  });

  test('an endpoint takes the place of the scan: the address of one tunnel, the outer one of two', () {
    const one = AetherSettings(endpoint: ' 162.159.198.2:443 ', scan: AetherScan.stealth);
    expect(one.link, 'aether://162.159.198.2:443?protocol=masque&transport=h3&ip=v4#Aether');
    expect(query(one.copyWith(protocol: AetherProtocol.masqueInMasque))['outer'], '162.159.198.2:443');
    expect(query(one.copyWith(endpoint: '[2606:4700:103::1]:443'))['ip'], 'v6');
  });

  test('the name is escaped, and an empty one is Aether', () {
    expect(const AetherSettings(name: 'اتر #1').link, endsWith('#${Uri.encodeComponent('اتر #1')}'));
    expect(const AetherSettings(name: ' ').link, endsWith('#Aether'));
  });

  test('refuses what the core would drop or misread', () {
    for (final endpoint in ['1.1.1.1', '1.1.1.1:0', '1.1.1.1:70000', '2606:4700::1:443', 'a b:1', '1.1.1.1:443?x=1']) {
      expect(AetherSettings(endpoint: endpoint).isValid, isFalse, reason: endpoint);
    }
    for (final count in ['7-3', 'a', '1-2-3', '-1']) {
      final settings = AetherSettings(protocol: AetherProtocol.wireGuard, noise: 'sip', noiseCount: count);
      expect(settings.isValid, isFalse, reason: count);
      // not used, so not in the way
      expect(settings.copyWith(noise: '').isValid, isTrue);
    }
    expect(const AetherSettings(serverName: 'a b').isValid, isFalse);
    expect(const AetherSettings(endpoint: 'engage.cloudflareclient.com:2408').isValid, isTrue);
  });
}
