import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// #2935: the switch reaches the core as `psiphon-keep-server`, the key it reads; off by default,
// so nobody's reconnect gets slower unless they ask for a stable Psiphon exit IP.
void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  test('psiphon-keep-server is off until the user turns it on', () async {
    final container = await containerWith({});
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson()['psiphon-keep-server'], isFalse);

    await container.read(ConfigOptions.psiphonKeepServer.notifier).update(true);
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson()['psiphon-keep-server'], isTrue);
  });

  test('a stored choice is read back and can be exported', () async {
    final container = await containerWith({'psiphon-keep-server': true});
    expect(container.read(ConfigOptions.psiphonKeepServer), isTrue);
    expect(ConfigOptions.preferences.containsKey('psiphon-keep-server'), isTrue);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
