import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

void main() {
  group('ConfigOptionRepository.keepOwnDnsBehindExtraSecurity', () {
    Map<String, dynamic> own({String chain = 'off'}) => {
      'remote-dns-address': 'udp://9.9.9.9',
      'direct-dns-address': 'udp://1.1.1.1',
      'chain-status': chain,
    };

    Map<String, dynamic> merge(Map<String, dynamic> own, Map<String, dynamic> override) =>
        ConfigOptionRepository.keepOwnDnsBehindExtraSecurity(
          own,
          ProfileParser.applyProfileOverride({...own}, jsonEncode(override)),
        );

    test('a profile sets the remote DNS while the chain is off', () {
      final merged = merge(own(), {'remote-dns-address': 'https://dns.provider/dns-query'});
      expect(merged['remote-dns-address'], 'https://dns.provider/dns-query');
    });

    test("with extra security on in the settings, the user's own remote DNS stays", () {
      final merged = merge(own(chain: 'extra_security'), {
        'remote-dns-address': 'https://dns.provider/dns-query',
        'direct-dns-address': 'udp://8.8.8.8',
      });
      expect(merged['remote-dns-address'], 'udp://9.9.9.9');
      expect(merged['direct-dns-address'], 'udp://8.8.8.8', reason: 'only the remote DNS is held back');
    });

    test('a profile that turns extra security on does not set the remote DNS either', () {
      final merged = merge(own(), {
        'remote-dns-address': 'https://dns.provider/dns-query',
        'chain-status': 'extra_security',
      });
      expect(merged['chain-status'], 'extra_security');
      expect(merged['remote-dns-address'], 'udp://9.9.9.9');
    });

    test('a profile without a DNS of its own changes nothing', () {
      final merged = merge(own(chain: 'extra_security'), {'connection-test-url': 'https://example.com'});
      expect(merged['remote-dns-address'], 'udp://9.9.9.9');
      expect(merged['connection-test-url'], 'https://example.com');
    });
  });

  group('ConfigOptionRepository.keepOwnRemoteDnsOnly', () {
    Map<String, dynamic> merge(bool only, Map<String, dynamic> override) {
      final own = {'remote-dns-address': 'https://dns.own/abc123', 'remote-dns-only': only};
      return ConfigOptionRepository.keepOwnRemoteDnsOnly(
        own,
        ProfileParser.applyProfileOverride({...own}, jsonEncode(override)),
      );
    }

    test("while on, a profile's remote DNS is not applied (#3058)", () {
      final merged = merge(true, {'remote-dns-address': 'https://dns.provider/dns-query'});
      expect(merged['remote-dns-address'], 'https://dns.own/abc123');
    });

    test('while off, a profile sets the remote DNS as before', () {
      final merged = merge(false, {'remote-dns-address': 'https://dns.provider/dns-query'});
      expect(merged['remote-dns-address'], 'https://dns.provider/dns-query');
    });

    test('a profile does not turn it on or off', () {
      expect(merge(true, {'remote-dns-only': false})['remote-dns-only'], isTrue);
      expect(merge(false, {'remote-dns-only': true})['remote-dns-only'], isFalse);
    });
  });

  group('ConfigOptionRepository.withKillSwitch', () {
    Map<String, dynamic> options({bool router = false}) => {
      'enable-tun': false,
      'router-mode': router,
      'set-system-proxy': true,
      'strict-route': false,
      'region': 'ir',
      'route-rule': {
        'rules': [
          {'name': BuiltinRule.bypassLan.key, 'enabled': true, 'outbound': 'direct'},
          {'name': BuiltinRule.bypassRegion.key, 'enabled': true, 'outbound': 'direct'},
          {'name': 'mine', 'enabled': true, 'outbound': 'proxy'},
        ],
      },
    };

    test('VPN mode, strict routes, no region bypass', () {
      final out = ConfigOptionRepository.withKillSwitch(options());
      expect(out['enable-tun'], true);
      expect(out['set-system-proxy'], false);
      expect(out['strict-route'], true);
      expect(out['region'], 'other');
      final names = [for (final rule in (out['route-rule'] as Map)['rules'] as List) (rule as Map)['name']];
      expect(names, [BuiltinRule.bypassLan.key, 'mine']);
    });

    test('custom routing keeps the region and its rule, and still VPN mode with strict routes', () {
      final out = ConfigOptionRepository.withKillSwitch(options(), customRouting: true);
      expect(out['enable-tun'], true);
      expect(out['set-system-proxy'], false);
      expect(out['strict-route'], true);
      expect(out['region'], 'ir');
      final names = [for (final rule in (out['route-rule'] as Map)['rules'] as List) (rule as Map)['name']];
      expect(names, [BuiltinRule.bypassLan.key, BuiltinRule.bypassRegion.key, 'mine']);
    });

    test('traffic no rule matches does not go direct, but with custom routing', () {
      final direct = {...options(), 'default-outbound': 'direct', 'unowned-tun': 'bypass'};
      final out = ConfigOptionRepository.withKillSwitch(direct);
      expect((out['default-outbound'], out['unowned-tun']), ('proxy', UnownedTun.off.key));
      final custom = ConfigOptionRepository.withKillSwitch(direct, customRouting: true);
      expect((custom['default-outbound'], custom['unowned-tun']), ('direct', 'bypass'));
      final block = {...options(), 'default-outbound': 'block', 'unowned-tun': 'block'};
      final blocked = ConfigOptionRepository.withKillSwitch(block);
      expect((blocked['default-outbound'], blocked['unowned-tun']), ('block', 'block'));
    });

    List<Object?> ruleNames(Map<String, dynamic> out) => [
      for (final rule in (out['route-rule'] as Map)['rules'] as List) (rule as Map)['name'],
    ];
    const push = ['builtin:applePushDomains', 'builtin:applePushAddresses'];

    test('Apple push takes the proxy ahead of every rule, once', () {
      final once = ConfigOptionRepository.withKillSwitch(options(), applePush: true);
      final out = ConfigOptionRepository.withKillSwitch(once, applePush: true);
      expect(ruleNames(out), [...push, BuiltinRule.bypassLan.key, 'mine']);
      for (final rule in ((out['route-rule'] as Map)['rules'] as List).take(2)) {
        expect((rule as Map)['outbound'], 'proxy');
      }
    });

    test('Apple push with custom routing and with an empty rule list', () {
      final custom = ConfigOptionRepository.withKillSwitch(options(), customRouting: true, applePush: true);
      expect(ruleNames(custom), [...push, BuiltinRule.bypassLan.key, BuiltinRule.bypassRegion.key, 'mine']);
      expect(custom['region'], 'ir');
      final empty = ConfigOptionRepository.withKillSwitch({
        ...options(),
        'route-rule': <String, dynamic>{},
      }, applePush: true);
      expect(ruleNames(empty), push);
    });

    test('router mode stays a VPN for the network', () {
      final out = ConfigOptionRepository.withKillSwitch(options(router: true));
      expect(out['router-mode'], true);
      expect(out['enable-tun'], true);
    });

    test('a profile that asks for the system proxy or a region does not undo it', () {
      final merged = ProfileParser.applyProfileOverride(
        ConfigOptionRepository.withKillSwitch(options()),
        jsonEncode({'set-system-proxy': true, 'enable-tun': false, 'region': 'ru'}),
      );
      final out = ConfigOptionRepository.withKillSwitch(merged);
      expect(out['enable-tun'], true);
      expect(out['set-system-proxy'], false);
      expect(out['region'], 'other');
    });
  });

  test('a profile does not set the kill switch, its firewall or its local network exception', () {
    final own = {'kill-switch': true, 'kill-switch-firewall': true, 'kill-switch-allow-lan': false, 'region': 'ir'};
    final merged = ProfileParser.applyProfileOverride(
      {...own},
      jsonEncode({'kill-switch': false, 'kill-switch-firewall': false, 'kill-switch-allow-lan': true, 'region': 'ru'}),
    );
    final out = ConfigOptionRepository.keepOwnKillSwitch(own, merged);
    expect(out['kill-switch'], true);
    expect(out['kill-switch-firewall'], true);
    expect(out['kill-switch-allow-lan'], false);
    expect(out['region'], 'ru', reason: 'the rest of the profile still applies');
  });

  group('ConfigOptionRepository.keepOwnBlockQuic (#2735)', () {
    Map<String, dynamic> resolve(bool? own, Map<String, dynamic> headers) {
      final options = {'block-quic': own, 'region': 'ir'};
      final override = ProfileParser.profileOverride(populatedHeaders: headers, userOverride: null);
      final merged = ProfileParser.applyProfileOverride({...options}, override);
      return ConfigOptionRepository.keepOwnBlockQuic(options, merged);
    }

    test("on by the user, a subscription turns it off", () {
      expect(resolve(true, {'block-quic': 'false'})['block-quic'], false);
    });

    test("on by the user and no header, it stays on", () {
      expect(resolve(true, {})['block-quic'], true);
    });

    test("off by the user, a subscription cannot turn it on", () {
      expect(resolve(false, {'block-quic': 'true'})['block-quic'], false);
    });

    test("an old profile saved with block-quic true keeps the user's choice", () {
      final options = {'block-quic': false};
      expect(ConfigOptionRepository.keepOwnBlockQuic(options, {'block-quic': true})['block-quic'], false);
    });
  });

  test('an options file carries auto-redirect (#2489)', () {
    expect(ConfigOptions.preferences['auto-redirect'], same(ConfigOptions.autoRedirect));
  });

  test('an options file carries the excluded ranges, the Tailscale ones among them (#2791)', () {
    expect(ConfigOptions.preferences['route-exclude-address'], same(ConfigOptions.tunExcludeRanges));
  });
}
