import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/features/proxy/data/single_proxy_config.dart';
import 'package:hiddify/features/proxy/model/proxy_failure.dart';

ProfileEntity _profile(String id) =>
    ProfileEntity.local(id: id, active: true, name: id, lastUpdate: DateTime(2026));

class _Profiles implements ProfileRepository {
  _Profiles(this.configs);
  final Map<String, String> configs;

  @override
  TaskEither<ProfileFailure, String> getRawConfig(String id) => TaskEither.right(configs[id]!);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The core's side: the tag each running proxy has in the saved profile.
class _Proxies implements ProxyRepository {
  _Proxies(this.saved);
  final Map<String, String> saved;
  String? asked;

  @override
  TaskEither<ProxyFailure, String> tagInProfile(String tag, String config) {
    asked = config;
    return TaskEither.fromNullable(saved[tag], () => const ProxyFailure.unexpected('no such proxy'));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Map<String, dynamic> decode(String? json) => jsonDecode(json!) as Map<String, dynamic>;

  final generated = jsonEncode({
    'outbounds': [
      {
        'type': 'selector',
        'tag': 'select',
        'outbounds': ['a § 0', 'b § 1'],
      },
      {
        'type': 'vless',
        'tag': 'a § 0',
        'server': '1.2.3.4',
        'detour': 'direct-fragment §hide§',
        'domain_resolver': 'dns-direct',
      },
      {'type': 'trojan', 'tag': 'b § 1', 'server': '5.6.7.8', 'detour': 'a § 0'},
      {'type': 'direct', 'tag': 'direct-fragment §hide§'},
    ],
    'endpoints': [
      {'type': 'wireguard', 'tag': 'wg § 2', 'detour': 'a § 0'},
    ],
  });

  test('takes the proxy from the generated config, without what only the app knows', () {
    expect(decode(singleProxyConfig('a § 0', generated)), {
      'outbounds': [
        {'type': 'vless', 'tag': 'a', 'server': '1.2.3.4'},
      ],
    });
  });

  test('keeps the proxies it dials through', () {
    expect(decode(singleProxyConfig('b § 1', generated)), {
      'outbounds': [
        {'type': 'trojan', 'tag': 'b', 'server': '5.6.7.8', 'detour': 'a § 0'},
        {'type': 'vless', 'tag': 'a § 0', 'server': '1.2.3.4'},
      ],
    });
  });

  test('an endpoint stays an endpoint, its detour an outbound', () {
    final config = decode(singleProxyConfig('wg § 2', generated));
    expect((config['endpoints'] as List).single, {'type': 'wireguard', 'tag': 'wg', 'detour': 'a § 0'});
    expect((config['outbounds'] as List).single, containsPair('tag', 'a § 0'));
  });

  test('only the exact tag is the proxy', () {
    expect(singleProxyConfig('a', generated), isNull);
    expect(singleProxyConfig('a § 1', generated), isNull);
    expect(singleProxyConfig('a', 'not json'), isNull);
  });

  group('the config of a running proxy', () {
    String profile(Map<String, String> servers) => jsonEncode({
      'outbounds': [
        for (final MapEntry(:key, :value) in servers.entries) {'type': 'vless', 'tag': key, 'server': value},
      ],
    });
    late _Profiles profiles;
    late _Proxies proxies;
    RunningProxyConfig source() => RunningProxyConfig(
      profiles: profiles,
      proxies: proxies,
      activeProfile: () async => _profile('active'),
      chainProfile: (hop) async => _profile('chain-${hop.name}'),
    );
    Object? server(String config) => ((decode(config)['outbounds'] as List).single as Map)['server'];

    setUp(() {
      profiles = _Profiles({
        // an update renamed NL, and gave the tag that b runs with to another server
        'active': profile({'NL | 12358': 'nl', 'x § 1': 'new', 'x § 2': 'b'}),
        // and so did one of the hop's profile
        'chain-unblocker': profile({'x § 1': 'new', 'x § 2': 'hop'}),
      });
      proxies = _Proxies({
        'NL | 12357': 'NL | 12358',
        'x § 1': 'x § 2',
        'x § 1 § 🔓 Unblocker · Profile': 'x § 2',
      });
    });

    // #3154: it was looked up by the tag it runs with, which the saved profile no longer had
    test('is found after an update renamed it', () async {
      expect(server(await source().load('NL | 12357')), 'nl');
      expect(proxies.asked, profiles.configs['active']);
    });

    test('is not that of another proxy which has its tag now', () async {
      expect(server(await source().load('x § 1')), 'b');
    });

    test('is an error when the profile no longer has it', () {
      expect(source().load('gone'), throwsA(isA<ProxyFailure>()));
    });

    test("comes from the hop's profile for a proxy of a chain hop", () async {
      expect(server(await source().load('x § 1 § 🔓 Unblocker · Profile')), 'hop');
      expect(proxies.asked, profiles.configs['chain-unblocker']);
    });
  });

  test('singleProxyConfigOf takes a proxy of an editor config with its detour and endpoints', () {
    final config = jsonEncode({
      'outbounds': [
        {'type': 'vless', 'tag': 'a', 'server': '1.1.1.1', 'server_port': 443, 'detour': 'hop', 'domain_resolver': 'x'},
        {'type': 'socks', 'tag': 'hop', 'server': '2.2.2.2', 'server_port': 1080},
        {'type': 'trojan', 'tag': 'other', 'server': '3.3.3.3', 'server_port': 443},
      ],
      'endpoints': [
        {'type': 'wireguard', 'tag': 'wg'},
      ],
    });
    final all = decode(config);
    final single = decode(singleProxyConfigOf(config, (all['outbounds'] as List)[0] as Map<String, dynamic>));
    expect((single['outbounds'] as List).map((e) => (e as Map)['tag']), ['a', 'hop']);
    expect((single['outbounds'] as List).first, isNot(contains('domain_resolver')));
    expect(single.containsKey('endpoints'), isFalse);

    final wg = decode(singleProxyConfigOf(config, (all['endpoints'] as List).single as Map<String, dynamic>));
    expect(wg, {
      'endpoints': [
        {'type': 'wireguard', 'tag': 'wg'},
      ],
    });
    expect(singleProxyConfigOf('not json', {'tag': 'a'}), isNull);
  });

  test('the proxy that only the handshake goes through comes along', () {
    final profile = jsonEncode({
      'outbounds': [
        {'type': 'masque', 'tag': 'm', 'handshake_detour': 'helper'},
        {'type': 'socks', 'tag': 'helper', 'server': '192.0.2.7'},
        {'type': 'direct', 'tag': 'other'},
      ],
      'endpoints': [
        {
          'type': 'warp',
          'tag': 'w',
          'masque': {'enabled': true, 'handshake_detour': 'helper'},
        },
        {
          'type': 'warp',
          'tag': 'hidden',
          'masque': {'enabled': true, 'handshake_detour': 'x §hide§'},
        },
      ],
    });
    List<Object?> tags(String tag) {
      final config = decode(singleProxyConfig(tag, profile));
      return [
        for (final section in ['outbounds', 'endpoints'])
          for (final item in config[section] as List? ?? const []) (item as Map)['tag'],
      ];
    }

    expect(tags('m'), ['m', 'helper']);
    expect(tags('w'), ['helper', 'w']);
    expect(tags('hidden'), ['hidden']);
    expect(singleProxyConfig('hidden', profile), isNot(contains('handshake_detour')));
  });
}
