import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/model/tun_excluded_range.dart';
import 'package:hiddify/features/settings/notifier/config_option/config_option_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The options file: what one device exports, another one gets by importing it.
void main() {
  Future<ProviderContainer> device() async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('options_file');
    addTearDown(() => dir.deleteSync(recursive: true));
    final container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        serviceRunningProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appDirectoriesProvider.future);
    return container;
  }

  Future<String> export(ProviderContainer container) async =>
      (await container.read(configOptionNotifierProvider.notifier).exportJson(excludePrivate: false))!;

  Future<ProviderContainer> imported(String json) async {
    final container = await device();
    await container.read(configOptionNotifierProvider.notifier).importJson(json);
    return container;
  }

  test('a switch and lists stored as text come over', () async {
    final from = await device();
    await from.read(ConfigOptions.blockQuic.notifier).update(false);
    await from.read(ConfigOptions.lanSharingAllowedIps.notifier).update(['192.168.1.5', '10.0.0.0/8']);
    await from.read(ConfigOptions.lanSharingTrustedWifi.notifier).update(['Home; 2']);
    await from.read(ConfigOptions.tunExcludeRanges.notifier).update(['100.64.0.0/10', '!fd7a:115c:a1e0::/48', '10.1.0.0/16']);

    final to = await imported(await export(from));

    expect(to.read(ConfigOptions.blockQuic), isFalse);
    expect(to.read(ConfigOptions.lanSharingAllowedIps), ['192.168.1.5', '10.0.0.0/8']);
    expect(to.read(ConfigOptions.lanSharingTrustedWifi), ['Home; 2']);
    expect(to.read(ConfigOptions.tunExcludeRanges), ['100.64.0.0/10', '!fd7a:115c:a1e0::/48', '10.1.0.0/16']);
  });

  test('the Psiphon region of the chain comes over', () async {
    final from = await device();
    await from.read(ConfigOptions.extraSecurityPsiphonRegion.notifier).update(PsiphonRegion.germany);

    final to = await imported(await export(from));

    expect(to.read(ConfigOptions.extraSecurityPsiphonRegion), PsiphonRegion.germany);
  });

  test('the offered ranges stay, off, when the file has none', () async {
    final to = await imported(await export(await device()));
    expect(to.read(ConfigOptions.tunExcludeRanges), [for (final range in TunExcludedRange.tailscale) '!$range']);
  });

  test("with the kill switch on, the file has the user's own region and strict route", () async {
    final from = await device();
    await from.read(ConfigOptions.region.notifier).update(Region.ir);
    await from.read(ConfigOptions.strictRoute.notifier).update(false);
    await from.read(ConfigOptions.killSwitch.notifier).update(true);

    final json = await export(from);

    expect((jsonDecode(json) as Map)['region'], 'ir');
    final to = await imported(json);
    expect(to.read(ConfigOptions.region), Region.ir);
    expect(to.read(ConfigOptions.strictRoute), isFalse);
    expect(to.read(ConfigOptions.killSwitch), isFalse, reason: 'an options file never turns it on');
  });

  // #3109: these were in the file and never read, or not in it at all
  test('the settings the core has no field for, and the ones it names otherwise, come over', () async {
    final from = await device();
    await from.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.proxy);
    await from.read(ConfigOptions.githubProxy.notifier).update('https://proxy.example.com');
    await from.read(ConfigOptions.uploadTestSize.notifier).update(7);
    await from.read(ConfigOptions.speedTestDirection.notifier).update(SpeedTestDirection.both);
    await from.read(ConfigOptions.enableFakeDns.notifier).update(true);
    await from.read(ConfigOptions.chainStatus.notifier).update(ChainStatus.extraSecurity);
    await from.read(ConfigOptions.extraSecurityMode.notifier).update(ChainMode.psiphon);
    await from.read(ConfigOptions.unblockerMode.notifier).update(ChainMode.warp);
    await from.read(ConfigOptions.unblockerWarpTunnel.notifier).update(WarpTunnel.masque);

    final to = await imported(await export(from));

    expect(to.read(ConfigOptions.serviceMode), ServiceMode.proxy);
    expect(to.read(ConfigOptions.githubProxy), 'https://proxy.example.com');
    expect(to.read(ConfigOptions.uploadTestSize), 7);
    expect(to.read(ConfigOptions.speedTestDirection), SpeedTestDirection.both);
    expect(to.read(ConfigOptions.enableFakeDns), isTrue);
    expect(to.read(ConfigOptions.chainStatus), ChainStatus.extraSecurity);
    expect(to.read(ConfigOptions.extraSecurityMode), ChainMode.psiphon);
    expect(to.read(ConfigOptions.unblockerMode), ChainMode.warp);
    expect(to.read(ConfigOptions.unblockerWarpTunnel), WarpTunnel.masque);
  });

  test('every setting an import reads is in the file; an anonymous one has no private key', () async {
    Set<String> missing(String json) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return {
        for (final key in ConfigOptions.preferences.keys)
          if (!_has(map, key)) key,
      };
    }

    final container = await device();
    expect(
      ConfigOptions.privatePreferencesKeys,
      containsAll(['lan-sharing-trusted-wifi', 'lan-sharing-allowed-ips', 'unblocker.psiphon.conduit-pairing-id']),
    );
    expect(missing(await export(container)), isEmpty);
    final anonymous = await container.read(configOptionNotifierProvider.notifier).exportJson();
    expect(
      missing(anonymous!),
      ConfigOptions.privatePreferencesKeys.intersection(ConfigOptions.preferences.keys.toSet()),
    );
  });

  for (final (label, input) in [
    ('invalid strict switch', '{"strict-proxy-filter":"true","route-rule":{"rules":[{"name":"new"}]}}'),
    ('invalid fake DNS switch', '{"strict-proxy-filter":false,"enable-fake-dns":"false"}'),
    ('invalid outbound for other traffic', '{"default-outbound":1,"route-rule":{"rules":[{"name":"new"}]}}'),
    ('invalid rule list', '{"strict-proxy-filter":false,"route-rule":{"rules":"bad"}}'),
    ('invalid rule object', '{"strict-proxy-filter":false,"route-rule":42}'),
  ]) {
    test('an import with $label leaves the routing policy intact', () async {
      final target = await device();
      target.listen(ConfigOptions.ownSingboxConfigOptions, (_, _) {});
      await target.read(ConfigOptions.strictProxyFilter.notifier).update(true);
      final before = await export(target);
      await expectLater(target.read(configOptionNotifierProvider.notifier).importJson(input), throwsFormatException);
      expect(await export(target), before);
    });
  }

  // it was told as a success, with nothing imported
  test('what is no options file is refused', () async {
    final target = await device();
    for (final input in ['[]', '42', '"text"', 'null', 'my password']) {
      await expectLater(
        target.read(configOptionNotifierProvider.notifier).importJson(input),
        // the error goes in the log: nothing of the clipboard in it
        throwsA(isFormatException.having((e) => '$e', 'text', isNot(contains('password')))),
        reason: input,
      );
    }
  });

  test('the routing rules come over, and a file without them leaves the ones here', () async {
    final from = await device();
    // the connection's options keep the rules alive in the app
    from.listen(ConfigOptions.ownSingboxConfigOptions, (_, _) {});
    await from
        .read(rulesNotifierProvider.notifier)
        .addRule(Rule(name: 'mine', outbound: Outbound.direct, domainSuffixes: ['example.com']));
    final json = await export(from);

    final to = await device();
    to.listen(ConfigOptions.ownSingboxConfigOptions, (_, _) {});
    await to.read(configOptionNotifierProvider.notifier).importJson(json);
    List<Rule> mine() => to.read(rulesNotifierProvider).where((r) => r.name == 'mine').toList();
    expect(mine().single.domainSuffixes, ['example.com']);
    expect(mine().single.outbound, Outbound.direct);
    expect(mine().single.enabled, isTrue);
    expect(to.read(rulesNotifierProvider).length, from.read(rulesNotifierProvider).length);

    await to.read(configOptionNotifierProvider.notifier).importJson('{"mtu": 1400}');
    expect(mine(), hasLength(1));
  });

  test('every value an options file has is one its setting takes', () async {
    final map = jsonDecode(await export(await device())) as Map<String, dynamic>;
    final container = await device();
    final refused = <String>[];
    for (final MapEntry(:key, value: provider) in ConfigOptions.preferences.entries) {
      dynamic value = map;
      for (final part in key.split('.')) {
        value = value is Map ? value[part] : null;
      }
      if (value == null) continue;
      try {
        await container.read(provider.notifier).importValue(value);
      } catch (e) {
        refused.add('$key: $value ($e)');
      }
    }
    expect(refused, isEmpty);
  });
}

bool _has(Map<String, dynamic> map, String key) {
  dynamic value = map;
  for (final part in key.split('.')) {
    if (value is! Map || !value.containsKey(part)) return false;
    value = value[part];
  }
  return true;
}

/// The app's folders, all in [dir].
class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}
