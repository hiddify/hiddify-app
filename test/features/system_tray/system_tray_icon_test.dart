import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/system_tray/desktop_status_badge.dart';
import 'package:hiddify/features/system_tray/notifier/system_tray_notifier.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// #2916: the connected tray icon can tell the service modes apart.
void main() {
  const images = Assets.images;

  group('connected icon', () {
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

      test('no mode: the icon without a letter (windows: $isWindows)', () {
        expect(
          SystemTrayNotifier.connectedIconPath(null, isWindows: isWindows),
          isWindows ? images.trayIconConnectedIco : images.trayIconConnectedPng.path,
        );
      });
    }
  });

  test('the color tells the state of the connection', () {
    const failure = ConnectionFailure.unexpected();
    final expected = <AsyncValue<ConnectionStatus>, DesktopBadgeStatus>{
      const AsyncLoading(): DesktopBadgeStatus.none,
      const AsyncData(Disconnected()): DesktopBadgeStatus.none,
      const AsyncData(Connecting()): DesktopBadgeStatus.pending,
      const AsyncData(Waiting()): DesktopBadgeStatus.pending,
      const AsyncData(NoAvailableProxies()): DesktopBadgeStatus.pending,
      const AsyncData(HotReloading()): DesktopBadgeStatus.pending,
      const AsyncData(Disconnecting()): DesktopBadgeStatus.pending,
      const AsyncData(Connected()): DesktopBadgeStatus.ok,
      const AsyncData(Disconnected(failure)): DesktopBadgeStatus.error,
      const AsyncError(failure, StackTrace.empty): DesktopBadgeStatus.error,
    };
    for (final MapEntry(:key, :value) in expected.entries) {
      expect(DesktopBadgeStatus.of(key), value, reason: '$key');
    }
  });

  test('the mode letter is off by default', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWith((ref) => preferences)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    expect(container.read(Preferences.trayModeLetter), isFalse);
  });

  // Windows stretches the nearest size when the one it needs is missing: 16 px at 100% scale, 20 at
  // 125%, 24 at 150%, 28 at 175%, 32 at 200%, 40 at 250%, 48 at 300%.
  test('the Windows icons have a picture for every scale', () {
    final icons = [
      images.trayIconIco,
      images.trayIconDarkIco,
      images.trayIconPendingIco,
      images.trayIconFailedIco,
      images.trayIconConnectedIco,
      for (final mode in ServiceMode.values) SystemTrayNotifier.connectedIconPath(mode, isWindows: true),
      'windows/runner/resources/app_icon_window.ico',
      'windows/runner/resources/app_icon_connected.ico',
      'windows/runner/resources/app_icon_pending.ico',
      'windows/runner/resources/app_icon_failed.ico',
      'windows/runner/resources/status_dot_connected.ico',
      'windows/runner/resources/status_dot_pending.ico',
      'windows/runner/resources/status_dot_failed.ico',
      'windows/runner/resources/status_head_connected.ico',
      'windows/runner/resources/status_head_pending.ico',
      'windows/runner/resources/status_head_failed.ico',
    ];
    for (final path in icons) {
      final bytes = File(path).readAsBytesSync();
      final sizes = [for (var i = 0; i < bytes[4]; i++) bytes[6 + 16 * i]];
      expect(sizes, containsAll([16, 20, 24, 28, 32, 40, 48, 64]), reason: path);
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

    test('failed: says so', () {
      final tooltip = SystemTrayNotifier.trayTooltip(
        const ConnectionStatus.disconnected(ConnectionFailure.unexpected()),
        0,
        t,
        badge: DesktopBadgeStatus.error,
        mode: ServiceMode.tun.presentShort(t),
      );
      expect(tooltip, endsWith(t.connection.failed));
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
