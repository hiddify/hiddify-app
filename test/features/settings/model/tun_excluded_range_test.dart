import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/model/tun_excluded_range.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// L20: the Tailscale bypass became the user's own list of ranges the TUN leaves out, each turned
// on or off; the turned on ones are the core's route-exclude-address.
void main() {
  test('a range is stored as its text, with a mark while off', () {
    expect(const TunExcludedRange('10.8.0.0/24').stored, '10.8.0.0/24');
    expect(const TunExcludedRange('10.8.0.0/24', enabled: false).stored, '!10.8.0.0/24');
    expect(TunExcludedRange.parse('!10.8.0.0/24'), const TunExcludedRange('10.8.0.0/24', enabled: false));
    expect(TunExcludedRange.parse('203.0.113.7'), const TunExcludedRange('203.0.113.7'));
  });

  test('only an IP or a range, not all addresses', () {
    expect(TunExcludedRange.parse('example.com'), isNull);
    expect(TunExcludedRange.parse('0.0.0.0/0'), isNull);
    expect(TunExcludedRange.parse('::/0'), isNull);
    expect(TunExcludedRange.parse('10.0.0.0/33'), isNull);
  });

  test('the core gets the turned on ones only', () {
    expect(TunExcludedRange.enabledOf(['!100.64.0.0/10', '10.8.0.0/24', 'bad', 'fd7a:115c:a1e0::/48']), [
      '10.8.0.0/24',
      'fd7a:115c:a1e0::/48',
    ]);
  });

  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  test('Tailscale is offered, off, so nothing is excluded at first', () async {
    final container = await containerWith({});
    expect(container.read(ConfigOptions.tunExcludeRanges), ['!100.64.0.0/10', '!fd7a:115c:a1e0::/48']);
    expect(container.read(ConfigOptions.singboxConfigOptions).routeExcludeAddress, isEmpty);
  });

  test('a turned on range is sent as route-exclude-address', () async {
    final container = await containerWith({'tun-exclude-ranges': '["100.64.0.0/10","!10.8.0.0/24"]'});
    final options = container.read(ConfigOptions.singboxConfigOptions);
    expect(options.routeExcludeAddress, ['100.64.0.0/10']);
    expect(options.toJson()['route-exclude-address'], ['100.64.0.0/10']);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
