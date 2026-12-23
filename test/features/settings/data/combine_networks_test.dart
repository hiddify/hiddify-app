import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The switch reaches the core as `network-bonding`, the key it reads, and Android's service reads the
// same stored key; off by default, as it spends mobile data while Wi-Fi is on.
void main() {
  test('network-bonding is off until the user turns it on', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    final preferences = await container.read(sharedPreferencesProvider.future);
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson()['network-bonding'], isFalse);

    await container.read(ConfigOptions.combineNetworks.notifier).update(true);
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson()['network-bonding'], isTrue);
    expect(preferences.getBool('network-bonding'), isTrue);
    expect(ConfigOptions.preferences.containsKey('network-bonding'), isTrue);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
