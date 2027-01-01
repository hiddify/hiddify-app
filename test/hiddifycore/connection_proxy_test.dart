import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/connection_proxy.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// #2905: while connected, the core's downloads go through the connection first: in proxy mode by
/// its local port (FetchUrlRequest.proxy, as the core opens it), in VPN mode through the VPN, where
/// no port is open (FetchUrlRequest.vpn).
void main() {
  late ProviderContainer container;
  late SingboxConfigOption base;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    await container.read(sharedPreferencesProvider.future);
    base = container
        .read(ConfigOptions.singboxConfigOptions)
        .copyWith(
          mixedPort: 12334,
          enableMixedPort: true,
          lanSharingPassword: 's3cret/+',
          allowConnectionFromLan: false,
          localProxyAuth: false,
          localProxyInVpn: false,
          setSystemProxy: false,
          routerMode: false,
        );
  });
  tearDown(() => container.dispose());

  test('VPN mode: through the VPN, no port', () {
    expect(connectionRouteOf(base.copyWith(enableTun: true)), (proxy: '', vpn: true));
    // even when the user keeps the local port open in VPN mode
    expect(connectionRouteOf(base.copyWith(enableTun: true, localProxyInVpn: true)), (proxy: '', vpn: true));
    expect(connectionRouteOf(base.copyWith(enableTun: false, routerMode: true)), (proxy: '', vpn: true));
  });

  // the VPN refuses what no rule matches, the subscription's update too
  test('VPN mode with other traffic blocked: by the port of the app itself', () async {
    expect(base.appProxyPort, 0, reason: 'no port unless it is needed');
    await container.read(ConfigOptions.defaultOutbound.notifier).update(DefaultOutbound.block);
    final options = container.read(ConfigOptions.singboxConfigOptions).copyWith(enableTun: true);
    expect(options.appProxyPort, greaterThan(0));
    expect(options.appProxySecret, isNotEmpty);
    expect(connectionRouteOf(options), (
      proxy: 'socks5://hiddify:${Uri.encodeComponent(options.appProxySecret)}@127.0.0.1:${options.appProxyPort}',
      vpn: false,
    ));
  });

  test('proxy mode: the local port, with the secret only when it asks for one', () {
    final proxy = base.copyWith(enableTun: false);
    expect(connectionRouteOf(proxy), (proxy: 'socks5://127.0.0.1:12334', vpn: false));
    expect(
      connectionRouteOf(proxy.copyWith(localProxyAuth: true)),
      (proxy: 'socks5://hiddify:s3cret%2F%2B@127.0.0.1:12334', vpn: false),
    );
    // the system proxy can not pass a password, so the port asks for none
    expect(
      connectionRouteOf(proxy.copyWith(localProxyAuth: true, setSystemProxy: true)),
      (proxy: 'socks5://127.0.0.1:12334', vpn: false),
    );
    expect(connectionRouteOf(proxy.copyWith(enableMixedPort: false)), noConnectionRoute);
    // the LAN sharing port on the same number asks for the secret
    final shared = proxy.copyWith(allowConnectionFromLan: true, lanSharingPort: 12334);
    expect(
      connectionRouteOf(shared.copyWith.panel(noProxy: false)),
      (proxy: 'socks5://hiddify:s3cret%2F%2B@127.0.0.1:12334', vpn: false),
    );
    // shared by the encrypted servers alone, the port stays this device's own
    expect(
      connectionRouteOf(shared.copyWith.panel(noProxy: true)),
      (proxy: 'socks5://127.0.0.1:12334', vpn: false),
    );
    expect(connectionRouteOf(null), noConnectionRoute);
  });

  // The app's own requests through the local port (the leak test, the IP check) sent the secret
  // only with local-proxy-auth, and were refused when LAN sharing had the local port's number.
  test('the app client sends the secret the local port asks for, by the same rule', () async {
    expect(container.read(localPortSecretProvider), '');
    await container.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.proxy);
    await container.read(ConfigOptions.lanSharingPassword.notifier).update('pw');
    await container.read(ConfigOptions.allowConnectionFromLan.notifier).update(true);
    await container.read(ConfigOptions.lanSharingPort.notifier).update(container.read(ConfigOptions.mixedPort));
    expect(container.read(localPortSecretProvider), '', reason: 'SOCKS is not shared');
    await container.read(ConfigOptions.panelSocks.notifier).update(true);
    expect(container.read(localPortSecretProvider), 'pw');
    await container.read(ConfigOptions.allowConnectionFromLan.notifier).update(false);
    expect(container.read(localPortSecretProvider), '');
    await container.read(ConfigOptions.localProxyAuth.notifier).update(true);
    expect(container.read(localPortSecretProvider), 'pw');
  });

  test('the core service gives the route only while the connection runs', () async {
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: _Core())));
    expect(service.connectionRoute, noConnectionRoute);
    expect((await service.changeOptions(base.copyWith(enableTun: true)).run()).isRight(), isTrue);
    expect(service.connectionRoute, noConnectionRoute, reason: 'not connected yet');
    for (final running in const [
      CoreStatus.started(),
      CoreStatus.waiting(),
      CoreStatus.noAvailableProxies(),
      CoreStatus.hotReloading(),
    ]) {
      service.statusController.add(running);
      expect(service.connectionRoute, (proxy: '', vpn: true), reason: '$running');
    }
    for (final idle in const [CoreStatus.starting(), CoreStatus.stopping(), CoreStatus.stopped()]) {
      service.statusController.add(idle);
      expect(service.connectionRoute, noConnectionRoute, reason: '$idle');
    }
  });

  // The app opened again, or its widget, on a VPN that was already up sent the core no options: the
  // downloads went over the device's own network, which on Android is outside the VPN.
  test('a connection this run of the app did not start has the route of the settings', () async {
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: _Core())));
    expect(service.connectionRoute, noConnectionRoute);
    service.statusController.add(const CoreStatus.started());
    await container.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.tun);
    expect(service.connectionRoute, (proxy: '', vpn: true));
    await container.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.proxy);
    expect(service.connectionRoute.proxy, startsWith('socks5://127.0.0.1:'));
    service.statusController.add(const CoreStatus.stopped());
    expect(service.connectionRoute, noConnectionRoute);
  });

  test('the options the connection was sent decide the route', () async {
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: _Core())));
    final proxy = base.copyWith(enableTun: false);
    expect((await service.changeOptions(proxy).run()).isRight(), isTrue);
    service.statusController.add(const CoreStatus.started());
    expect(service.connectionRoute, (proxy: 'socks5://127.0.0.1:12334', vpn: false));
  });

  // The widget's background engine sends no connection options: it says what the connection runs
  // with. On iOS its service hears "connected" as soon as the core is set up, so every download
  // after the first one (a second try, a link in the subscription) left the connection.
  test('the route the widget follows stays once the status says connected', () {
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: _Core())));
    service.followed = base.copyWith(enableTun: true);
    expect(service.connectionRoute, (proxy: '', vpn: true));
    service.statusController.add(const CoreStatus.started());
    expect(service.connectionRoute, (proxy: '', vpn: true));
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}

/// A core that runs the connection itself, so the options go to it alone.
class _Core extends CoreInterface {
  @override
  bool get managesLifecycle => true;
}
