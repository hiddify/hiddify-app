import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The flag shows where a proxy exits, with its server's country in a bubble over it, unless the
// user picked another look; a picked look stays.
void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWith((ref) => prefs)]);
    await container.read(sharedPreferencesProvider.future);
    addTearDown(container.dispose);
    return container;
  }

  test('the default is the exit with the server in a bubble', () async {
    final container = await containerWith({});
    expect(container.read(proxyFlagNotifierProvider), ProxyFlag.bubble);
  });

  test('a look the user picked stays, the split among them', () async {
    final container = await containerWith({'flutter.proxies_flag': 'both'});
    expect(container.read(proxyFlagNotifierProvider), ProxyFlag.both);
    await container.read(proxyFlagNotifierProvider.notifier).update(ProxyFlag.server);
    expect(container.read(proxyFlagNotifierProvider), ProxyFlag.server);
  });
}
