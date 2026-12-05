import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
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

  test('the core trusts Chrome\'s root list unless the user picks another', () async {
    final container = await containerWith({});
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson()['certificate-store'], 'chrome');

    await container.read(ConfigOptions.certificateStore.notifier).update(CertificateStore.system);
    expect(container.read(ConfigOptions.singboxConfigOptions).toJson()['certificate-store'], 'system');
  });

  test('a stored store is read back, an unknown one is Chrome\'s', () async {
    expect(
      (await containerWith({'certificate-store': 'mozilla'})).read(ConfigOptions.certificateStore),
      CertificateStore.mozilla,
    );
    expect(
      (await containerWith({'certificate-store': 'none'})).read(ConfigOptions.certificateStore),
      CertificateStore.chrome,
    );
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
