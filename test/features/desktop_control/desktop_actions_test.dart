import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/desktop_control/app_control_notifier.dart';
import 'package:hiddify/features/desktop_control/desktop_actions.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  _localProxyEndpointTests();
  group('terminalProxyCommand', () {
    test('posix sets the lower and upper case variables', () {
      final command = terminalProxyCommand(TerminalShell.posix, 12334);
      expect(command, startsWith('export '));
      expect(command, contains('http_proxy=http://127.0.0.1:12334'));
      expect(command, contains('HTTPS_PROXY=http://127.0.0.1:12334'));
      expect(command, contains('all_proxy=socks5://127.0.0.1:12334'));
      expect(command, contains('no_proxy=localhost,127.0.0.1,::1'));
    });

    test('PowerShell and cmd', () {
      expect(
        terminalProxyCommand(TerminalShell.powershell, 2080),
        contains(r'$env:HTTPS_PROXY="http://127.0.0.1:2080"'),
      );
      expect(terminalProxyCommand(TerminalShell.cmd, 2080), contains('set "HTTP_PROXY=http://127.0.0.1:2080"'));
    });

    test('the secret is in the address, escaped', () {
      final command = terminalProxyCommand(TerminalShell.posix, 1, user: 'hiddify', password: 'a@b:c');
      expect(command, contains('http://hiddify:a%40b%3Ac@127.0.0.1:1'));
    });

    test('shell characters in the secret are encoded', () {
      final command = terminalProxyCommand(TerminalShell.posix, 1, user: 'hiddify', password: "pa(ss!'*~)");
      expect(command, contains('http://hiddify:pa%28ss%21%27%2A%7E%29@127.0.0.1:1'));
    });
  });

  group('nextServiceMode', () {
    const choices = [ServiceMode.proxy, ServiceMode.systemProxy, ServiceMode.tun];

    test('goes round the choices', () {
      expect(nextServiceMode(ServiceMode.proxy, choices, (_) => true), ServiceMode.systemProxy);
      expect(nextServiceMode(ServiceMode.tun, choices, (_) => true), ServiceMode.proxy);
    });

    test('skips what is not allowed; none when no other', () {
      bool vpnOnly(ServiceMode mode) => mode == ServiceMode.tun;
      expect(nextServiceMode(ServiceMode.tun, choices, vpnOnly), isNull);
      // a mode no longer offered moves to the first allowed one
      expect(nextServiceMode(ServiceMode.router, choices, vpnOnly), ServiceMode.tun);
    });
  });

  group('matchByName', () {
    final items = ['Germany 1', 'Germany 2', 'France', 'france-backup'];
    ({String? item, String? error}) find(String query) => matchByName(items, query, id: (e) => e, name: (e) => e);

    test('by id, exact name in any case, or the only one containing it', () {
      expect(find('France').item, 'France');
      expect(find('FRANCE').item, 'France');
      expect(find('backup').item, 'france-backup');
    });

    test('says why none was picked', () {
      expect(find('Germany').error, contains('Several'));
      expect(find('Spain').error, contains('Nothing matches'));
      expect(find('').error, isNotNull);
    });
  });

  test('connectionStatusText', () {
    expect(connectionStatusText(const ConnectionStatus.disconnected()), 'Disconnected');
    expect(connectionStatusText(const ConnectionStatus.connected()), 'Connected');
  });
}

/// The local port's address the tray copies: the LAN sharing port on the same number takes it and
/// always asks for the secret, as hiddify-core's proxyListeners opens it.
void _localProxyEndpointTests() {
  Future<({int port, String? user, String? password})?> endpoint(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'mixed-port': 12334,
      'lan_sharing_password': 's3cret',
      ...prefs,
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container.read(Provider(localProxyEndpoint));
  }

  group('localProxyEndpoint', () {
    test('proxy mode: no secret unless asked for', () async {
      final open = await endpoint({'service-mode': ServiceMode.proxy.key});
      expect(open, (port: 12334, user: null, password: null));
      final auth = await endpoint({'service-mode': ServiceMode.proxy.key, 'local-proxy-auth': true});
      expect(auth, (port: 12334, user: 'hiddify', password: 's3cret'));
    });

    test('the LAN sharing port on the same number always asks for the secret', () async {
      final encrypted = {'allow-connection-from-lan': true, 'lan-sharing-port': 12334, 'panel-socks': false};
      final shared = {...encrypted, 'panel-socks': true};
      // without SOCKS for others the port is this device's own, and closed in VPN mode
      expect(
        await endpoint({'service-mode': ServiceMode.proxy.key, ...encrypted}),
        (port: 12334, user: null, password: null),
      );
      expect(await endpoint({'service-mode': ServiceMode.tun.key, ...encrypted}), isNull);
      expect(
        await endpoint({'service-mode': ServiceMode.proxy.key, ...shared}),
        (port: 12334, user: 'hiddify', password: 's3cret'),
      );
      // open in VPN mode too, where the local port alone is closed
      expect(
        await endpoint({'service-mode': ServiceMode.tun.key, ...shared}),
        (port: 12334, user: 'hiddify', password: 's3cret'),
      );
      expect(await endpoint({'service-mode': ServiceMode.tun.key}), isNull);
      // on another number it does not touch the local port
      expect(
        await endpoint({'service-mode': ServiceMode.proxy.key, 'allow-connection-from-lan': true, 'lan-sharing-port': 12338}),
        (port: 12334, user: null, password: null),
      );
    });
  });
}
