import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The options carry both chains' modes; only the one the chain status turns on runs, so only its
// provider's consent is asked for. A Psiphon unblocker asked for the WARP terms, from the extra
// security mode that was sent beside it.
void main() {
  Future<ChainMode?> inUse(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container.read(ConfigOptions.singboxConfigOptions).chainModeInUse;
  }

  test('a Psiphon unblocker is Psiphon, whatever the extra security mode', () async {
    expect(
      await inUse({'chain-status': 'unblocker', 'unblocker-mode': 'psiphon', 'extra-security-mode': 'warp'}),
      ChainMode.psiphon,
    );
  });

  test('a WARP extra security is WARP, whatever the unblocker mode', () async {
    expect(
      await inUse({'chain-status': 'extraSecurity', 'unblocker-mode': 'psiphon', 'extra-security-mode': 'warp'}),
      ChainMode.warp,
    );
  });

  test('no hop runs while the chain is off', () async {
    expect(await inUse({'chain-status': 'off', 'extra-security-mode': 'warp'}), isNull);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
