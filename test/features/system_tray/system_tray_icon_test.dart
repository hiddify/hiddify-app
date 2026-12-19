import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/system_tray/desktop_status_badge.dart';
import 'package:hiddify/features/system_tray/notifier/system_tray_notifier.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

// #2916: the connected tray icon tells the service modes apart.
void main() {
  group('connected icon', () {
    const images = Assets.images;

    for (final isWindows in [true, false]) {
      test('each mode has its own icon, with its letter (windows: $isWindows)', () {
        final expected = {
          ServiceMode.tun: isWindows ? images.trayIconConnectedVpnIco : images.trayIconConnectedVpnPng.path,
          ServiceMode.proxy: isWindows ? images.trayIconConnectedProxyIco : images.trayIconConnectedProxyPng.path,
          ServiceMode.systemProxy: isWindows
              ? images.trayIconConnectedSystemProxyIco
              : images.trayIconConnectedSystemProxyPng.path,
          ServiceMode.router: isWindows ? images.trayIconConnectedRouterIco : images.trayIconConnectedRouterPng.path,
        };
        for (final mode in ServiceMode.values) {
          expect(SystemTrayNotifier.connectedIconPath(mode, isWindows: isWindows), expected[mode], reason: '$mode');
        }
        expect(expected.values.toSet(), hasLength(ServiceMode.values.length));
      });
    }
  });

  group('effective mode', () {
    test('the kill switch connects the proxy modes as VPN', () {
      expect(SystemTrayNotifier.effectiveServiceMode(ServiceMode.proxy, killSwitch: true), ServiceMode.tun);
      expect(SystemTrayNotifier.effectiveServiceMode(ServiceMode.systemProxy, killSwitch: true), ServiceMode.tun);
      expect(SystemTrayNotifier.effectiveServiceMode(ServiceMode.router, killSwitch: true), ServiceMode.router);
      expect(SystemTrayNotifier.effectiveServiceMode(ServiceMode.tun, killSwitch: true), ServiceMode.tun);
    });

    test('without the kill switch the mode is the setting', () {
      for (final mode in ServiceMode.values) {
        expect(SystemTrayNotifier.effectiveServiceMode(mode, killSwitch: false), mode);
      }
    });
  });

  group('tooltip', () {
    late Translations t;
    setUpAll(() async => t = await AppLocale.en.build());

    test('connected: the mode and the ping', () {
      final tooltip = SystemTrayNotifier.trayTooltip(
        const ConnectionStatus.connected(),
        120,
        t,
        badge: DesktopBadgeStatus.ok,
        mode: ServiceMode.proxy.presentShort(t),
      );
      expect(tooltip, contains('(${t.pages.settings.inbound.shortServiceModes.proxy})'));
      expect(tooltip, endsWith('120ms'));
    });

    test('disconnected: no mode', () {
      final tooltip = SystemTrayNotifier.trayTooltip(
        const ConnectionStatus.disconnected(),
        0,
        t,
        badge: DesktopBadgeStatus.none,
        mode: ServiceMode.tun.presentShort(t),
      );
      expect(tooltip, isNot(contains(t.pages.settings.inbound.shortServiceModes.tun)));
    });
  });
}
