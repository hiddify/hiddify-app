import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  Map<String, dynamic> tricks(ProviderContainer container) =>
      container.read(ConfigOptions.singboxConfigOptions).toJson()['tls-tricks'] as Map<String, dynamic>;

  test('fake-ttl is a method the core takes, and needs no administrator rights', () {
    expect(ConfigOptions.tlsSpoofMethods, contains('fake-ttl'));
    expect(ConfigOptions.tlsSpoofNeedsAdmin('fake-ttl'), isFalse);
    for (final method in ConfigOptions.tlsSpoofRawMethods) {
      expect(ConfigOptions.tlsSpoofNeedsAdmin(method), isTrue, reason: method);
    }
  });

  test('embed needs no administrator rights, and is what iOS always sends', () {
    expect(ConfigOptions.tlsSpoofMethods, contains('embed'));
    expect(ConfigOptions.tlsSpoofNeedsAdmin('embed'), isFalse);
    expect(ConfigOptions.tlsSpoofOnlyMethod(isAndroid: false, isIOS: true), 'embed');
    expect(ConfigOptions.tlsSpoofOnlyMethod(isAndroid: true, isIOS: false), 'fake-ttl');
    expect(ConfigOptions.tlsSpoofOnlyMethod(isAndroid: false, isIOS: false), isNull);
  });

  test('the spoof method and its TTL reach the core', () async {
    final container = await containerWith({'tls-spoof-sni': 'www.google.com'});
    expect(tricks(container)['spoof-ttl'], 0);

    await container.read(ConfigOptions.tlsSpoofMethod.notifier).update('fake-ttl');
    await container.read(ConfigOptions.tlsSpoofTtl.notifier).update(5);
    expect(tricks(container)['spoof-method'], 'fake-ttl');
    expect(tricks(container)['spoof-ttl'], 5);
  });

  test('an imported TTL out of range is refused', () async {
    final container = await containerWith({'tls-spoof-ttl': 300});
    expect(container.read(ConfigOptions.tlsSpoofTtl), 0);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
