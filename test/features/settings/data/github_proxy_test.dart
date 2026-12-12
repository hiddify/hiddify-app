import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// hiddify-core#108: the user's GitHub proxy goes to the core as `github-proxy`.
void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  Object? sent(ProviderContainer container) =>
      container.read(ConfigOptions.singboxConfigOptions).toJson()['github-proxy'];

  test('none by default; a set proxy is sent trimmed', () async {
    final container = await containerWith({});
    expect(sent(container), '');

    await container.read(ConfigOptions.githubProxy.notifier).update(' https://mirror.example/ ');
    expect(sent(container), 'https://mirror.example/');
  });

  test('a stored address that is not a proxy is ignored', () async {
    final container = await containerWith({'github-proxy': 'mirror.example'});
    expect(container.read(ConfigOptions.githubProxy), '');
    expect(sent(container), '');
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
