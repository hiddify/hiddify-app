import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/settings/widget/lan_sharing_tile.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The desktop VPN service shares only with a secret, so the switch must not look on for nothing (#3107).
void main() {
  Future<Finder> hint(
    WidgetTester tester, {
    bool shared = true,
    ServiceMode mode = ServiceMode.tun,
    bool killSwitch = false,
    bool allowLan = true,
    String secret = '',
  }) async {
    final t = await tester.runAsync(() => AppLocale.en.build());
    SharedPreferences.setMockInitialValues({
      'allow-connection-from-lan': shared,
      'service-mode': mode.key,
      'kill-switch': killSwitch,
      'kill-switch-firewall': true,
      'kill-switch-allow-lan': allowLan,
      'lan_sharing_password': secret,
    });
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t!),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: LanSharingPreferenceWidget())),
      ),
    );
    await tester.pumpAndSettle();
    return find.text(t!.pages.settings.inbound.vpnNeedsSecret);
  }

  testWidgets('shared in VPN mode without a secret', (tester) async {
    expect(await hint(tester), findsOneWidget);
  });
  testWidgets('the kill switch keeps VPN mode', (tester) async {
    expect(await hint(tester, mode: ServiceMode.proxy, killSwitch: true), findsOneWidget);
  });
  testWidgets('with a secret', (tester) async {
    expect(await hint(tester, secret: 'Kp7x-Q2mZ'), findsNothing);
  });
  testWidgets('a kill switch that blocks the local network', (tester) async {
    await hint(tester, killSwitch: true, allowLan: false, secret: 'Kp7x-Q2mZ');
    expect(find.textContaining('blocks the local network'), Platform.isLinux ? findsOneWidget : findsNothing);
  });
  testWidgets('not shared', (tester) async {
    expect(await hint(tester, shared: false), findsNothing);
  });
  testWidgets('proxy mode', (tester) async {
    expect(await hint(tester, mode: ServiceMode.proxy), findsNothing);
  });
}
