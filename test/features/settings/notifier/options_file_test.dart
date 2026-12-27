import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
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
    final container = ProviderContainer(
      overrides: [
        rulesNotifierProvider.overrideWith(_NoRules.new),
        serviceRunningProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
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

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
