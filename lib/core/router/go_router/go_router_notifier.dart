import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/router/go_router/refresh_listenable.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/core/widget/native_splash.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'go_router_notifier.g.dart';

// if 'stateful shell route' navigators not registered, this navigator key can be used for showing dialog or bottom sheet...
final rootNavKey = GlobalKey<NavigatorState>(debugLabel: 'rootNav');

@Riverpod(keepAlive: true)
class GoRouterNotifer extends _$GoRouterNotifer {
  static final rConfig = ValueNotifier<RoutingConfig>(loadingConfig);
  @override
  GoRouter build() {
    ref.listen(routingConfigNotifierProvider, (_, next) {
      rConfig.value = next;
      // the loading route is a blank page until the layout is known: the native splash stays over it, and
      // goes after the first frame of the real routes
      if (!identical(next, loadingConfig)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => NativeSplash.remove());
      }
    });
    return GoRouter.routingConfig(
      initialLocation: '/home',
      navigatorKey: rootNavKey,
      routingConfig: rConfig,
      refreshListenable: RefreshListenable(ref),
      errorBuilder: routeErrorBuilder(rConfig),
    );
  }
}

/// The page for a location no route matches: it sends the user home.
///
/// While [loadingConfig] is in place every location but `/home` is unknown (a deep link or a home widget link
/// opening the app), and that config has no named routes. Nothing is done then: the page stays blank under the
/// native splash, and go_router matches the location again when the real config replaces the loading one, so the
/// link still reaches its page.
GoRouterWidgetBuilder routeErrorBuilder(ValueListenable<RoutingConfig> config) => (context, state) {
  if (!identical(config.value, loadingConfig)) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.go('/home');
    });
  }
  return const Material();
};
