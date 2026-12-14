import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The GitHub proxy is for the app's own downloads from GitHub (FetchUrlRequest.github_proxy); the
// rule sets download through the selected proxy, so it is no longer sent with the core's options.
void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  test('a set proxy is kept, and not sent with the core options', () async {
    final container = await containerWith({});
    await container.read(ConfigOptions.githubProxy.notifier).update(' https://mirror.example/ ');
    expect(container.read(ConfigOptions.githubProxy).trim(), 'https://mirror.example/');
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson().containsKey('github-proxy'), isFalse);
  });

  test('a stored address that is not a proxy is ignored', () async {
    final container = await containerWith({'github-proxy': 'mirror.example'});
    expect(container.read(ConfigOptions.githubProxy), '');
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
