import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/deep_linking/my_app_links.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/go_router/refresh_listenable.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _listenable = Provider((ref) => RefreshListenable(ref));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  // other routes close every dialog: the question about the link that opened the app was lost on Windows
  test('the routes are made once, when it is known whether there is a profile', () async {
    final hasProfile = StreamController<bool>();
    addTearDown(hasProfile.close);
    final container = ProviderContainer(
      overrides: [
        isMobileBreakpointProvider.overrideWithValue(false),
        hasAnyProfileProvider.overrideWith((ref) => hasProfile.stream),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    final configs = [];
    container.listen(routingConfigNotifierProvider, (_, next) => configs.add(next), fireImmediately: true);
    await pumpEventQueue();
    expect(configs, [same(loadingConfig)]);

    hasProfile.add(true);
    await pumpEventQueue();
    expect(configs, hasLength(2));
    expect(configs.last, isNot(same(loadingConfig)));
  });

  test('the routes do not wait for ever for profiles that can not be read', () async {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        isMobileBreakpointProvider.overrideWithValue(false),
        hasAnyProfileProvider.overrideWith((ref) => Stream.error('no database')),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    container.listen(routingConfigNotifierProvider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(routingConfigNotifierProvider), isNot(same(loadingConfig)));
  });

  test('the same link opened twice is told of twice', () async {
    SharedPreferences.setMockInitialValues({});
    final links = StreamController<OpenedLink>();
    addTearDown(links.close);
    final container = ProviderContainer(overrides: [myAppLinksProvider.overrideWith((ref) => links.stream)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    var told = 0;
    container.listen(_listenable, (_, _) {});
    container.read(_listenable).addListener(() => told++);
    for (var i = 1; i <= 2; i++) {
      newUrlFromAppLink = '';
      links.add(OpenedLink('hiddify://import/https://example.com/sub'));
      await pumpEventQueue();
      expect(told, i);
      expect(newUrlFromAppLink, 'hiddify://import/https://example.com/sub');
    }
  });
}
