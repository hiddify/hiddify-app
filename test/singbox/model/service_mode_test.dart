import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

void main() {
  group('ServiceMode.effective', () {
    test('the kill switch runs the proxy modes as the VPN', () {
      expect(ServiceMode.proxy.effective(killSwitch: true), ServiceMode.tun);
      expect(ServiceMode.systemProxy.effective(killSwitch: true), ServiceMode.tun);
    });

    test('the VPN and router modes stay, and nothing changes without the kill switch', () {
      expect(ServiceMode.tun.effective(killSwitch: true), ServiceMode.tun);
      expect(ServiceMode.router.effective(killSwitch: true), ServiceMode.router);
      for (final mode in ServiceMode.values) {
        expect(mode.effective(killSwitch: false), mode);
      }
    });
  });
}
