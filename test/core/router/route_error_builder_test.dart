import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:material_ui/material_ui.dart';

// #2812: the app opened at a location the loading config does not know (a deep
// link, a home widget link) threw "Null check operator used on a null value"
// from goNamed('home'), because the loading config has no named routes.
void main() {
  final realConfig = RoutingConfig(
    routes: [
      GoRoute(name: 'home', path: '/home', builder: (_, _) => const Text('home page')),
      GoRoute(name: 'settings', path: '/settings', builder: (_, _) => const Text('settings page')),
    ],
  );

  Future<(GoRouter, ValueNotifier<RoutingConfig>)> pumpRouter(WidgetTester tester, String location) async {
    final config = ValueNotifier<RoutingConfig>(loadingConfig);
    addTearDown(config.dispose);
    final router = GoRouter.routingConfig(
      initialLocation: location,
      routingConfig: config,
      errorBuilder: routeErrorBuilder(config),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return (router, config);
  }

  testWidgets('an unknown location while loading neither throws nor loses the location', (tester) async {
    final (_, config) = await pumpRouter(tester, '/settings');
    expect(tester.takeException(), isNull);

    config.value = realConfig;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('settings page'), findsOneWidget);
  });

  testWidgets('a link unknown while loading reaches the page the real config redirects it to', (tester) async {
    // as a deep link does: no route has its path, only the real config's redirect knows it
    final redirectingConfig = RoutingConfig(
      redirect: (_, state) => state.uri.path == '/import' ? '/settings' : null,
      routes: realConfig.routes,
    );
    final (_, config) = await pumpRouter(tester, '/import?url=x');
    expect(tester.takeException(), isNull);

    config.value = redirectingConfig;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('settings page'), findsOneWidget);
  });

  testWidgets('an unknown location with the real config goes home', (tester) async {
    final (router, config) = await pumpRouter(tester, '/home');
    config.value = realConfig;
    await tester.pumpAndSettle();
    expect(find.text('home page'), findsOneWidget);

    router.go('/nowhere');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('home page'), findsOneWidget);
  });
}
