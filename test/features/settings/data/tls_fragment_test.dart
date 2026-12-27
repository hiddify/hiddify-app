import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the fragmented packets the user picks reach the core', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    Map<String, dynamic> tricks() =>
        container.read(ConfigOptions.singboxConfigOptions).toJson()['tls-tricks'] as Map<String, dynamic>;

    expect(tricks()['fragment-packets'], 'tlshello');

    await container.read(ConfigOptions.fragmentPackets.notifier).update('1-3');
    expect(tricks()['fragment-packets'], '1-3');
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
