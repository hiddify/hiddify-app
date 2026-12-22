import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/crash_report/data/report_scrub.dart';

/// The same cases as the core's scrubbing (hiddify-sing-box experimental/libbox/
/// h_report_sanitize_test.go): a report the app writes alone hides what the core's would.
void main() {
  void expectScrubbed(Map<String, String> cases) {
    for (final MapEntry(key: input, value: expected) in cases.entries) {
      expect(scrubReportText(input), expected, reason: input);
    }
  }

  test('times stay; IPv6 and MAC addresses are hidden', () {
    expectScrubbed({
      '[2026-11-09 10:01:22 +0000] (packet-tunnel) starting': '[2026-11-09 10:01:22 +0000] (packet-tunnel) starting',
      '10:01:22.534989 [DEBUG] dns: exchange': '10:01:22.534989 [DEBUG] dns: exchange',
      '+0330 2026-11-09 13:32:04 INFO[0004] started': '+0330 2026-11-09 13:32:04 INFO[0004] started',
      'connect to 2001:db8::1 failed': 'connect to <ipv6> failed',
      'connect to [2001:db8:0:0:1:2:3:4]:443': 'connect to [<ipv6>]:443',
      'from fe80::1%en0: refused': 'from <ipv6>: refused',
      'lookup succeed: 2606:4700:4700::1111 2606:4700:4700::1001': 'lookup succeed: <ipv6> <ipv6>',
      'std::vector, Foo::Bar': 'std::vector, Foo::Bar',
      'dial ::1 and ::': 'dial <ipv6> and <ipv6>',
      'WIFI state changed: SSID=home, BSSID=a4:2b:b0:1c:9e:7f': 'WIFI state changed: SSID=home, BSSID=<mac>',
      'inbound connection from 192.0.2.4:52862 to 198.51.100.7:443':
          'inbound connection from <ipv4>:52862 to <ipv4>:443',
    });
  });

  test('domains are hidden but their top-level domain; file names, traces and paths stay', () {
    expectScrubbed({
      'connection download closed: remote error: resolve error: lookup ire-oneid.shalltry.com on 10.0.0.1:53: no such host':
          'connection download closed: remote error: resolve error: lookup <domain>.com on <ipv4>:53: no such host',
      'dns: exchanged A www.digikala.ir. 60 IN A 192.0.2.1': 'dns: exchanged A <domain>.ir. 60 IN A <ipv4>',
      'outbound/vless[proxy]: outbound connection to Example.CO.uk:443':
          'outbound/vless[proxy]: outbound connection to <domain>.uk:443',
      'sniffed domain=api.telegram.org protocol=tls': 'sniffed domain=<domain>.org protocol=tls',
      'open configuration.json and libbox.so failed': 'open configuration.json and libbox.so failed',
      'github.com/sagernet/sing-box/route.(*Router).Start': 'github.com/sagernet/sing-box/route.(*Router).Start',
      '/Applications/Hiddify.app/Contents/MacOS/Hiddify': '/Applications/Hiddify.app/Contents/MacOS/Hiddify',
      '#0 ref.read (package:hiddify/main.dart:12)': '#0 ref.read (package:hiddify/main.dart:12)',
      'version 5.9.2 build 1.2.3': 'version 5.9.2 build 1.2.3',
      'send to bug@hiddify.com': 'send to <email>',
      'fetch https://sub.example.com/x?token=1': 'fetch https://<host>',
    });
  });

  test('links, user IDs and secrets are hidden', () {
    expectScrubbed({
      'import vless://abc@1.2.3.4:443?sni=x#name done': 'import <link> done',
      'id 123e4567-e89b-12d3-a456-426614174000': 'id <uuid>',
      'password=hunter2; next': 'password=<redacted>; next',
      '"token": "abc"': '"token": "<redacted>"',
    });
  });

  test('keys in JSON kept as a JSON string, and anything that looks like a key, are hidden (#3023)', () {
    const key = 'QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVphYmNkZWY=';
    expectScrubbed({
      r'"warp": "{\"private-key\":\"'
              '$key'
              r'\",\"mtu\":1280,\"client-id\":\"Ab1c\"}"':
          r'"warp": "{\"private-key\":\"<redacted>\",\"mtu\":1280,\"client-id\":\"<redacted>\"}"',
      r'{\\\"private_key\\\": \\\"ab\\/cd\\\", \\\"mtu\\\": 1}':
          r'{\\\"private_key\\\": \\\"<redacted>\\\", \\\"mtu\\\": 1}',
      '"access_token": "abc", "app_proxy_secret":"x"': '"access_token": "<redacted>", "app_proxy_secret":"<redacted>"',
      'pre_shared_key=abc': 'pre_shared_key=<redacted>',
      r'password=a\b; next': 'password=<redacted>; next',
      'peer $key failed': 'peer <key> failed',
      'a: ["$key"]': 'a: ["<key>"]',
      '-----BEGIN PRIVATE KEY-----\nQUJD\n-----END PRIVATE KEY-----\nnext': '<key>\nnext',
      r'"-----BEGIN EC PRIVATE KEY-----\nQUJD': '"<key>',
      'monkey=1 keyboard: us, key_share x25519': 'monkey=1 keyboard: us, key_share x25519',
    });
  });

  // 40 KB of base64 took 34 seconds, on the app's main isolate
  test('a long run of the same kind of characters takes no time', () {
    for (final unit in ['QUJD', 'ab12', 'QU-_', 'a.b-', '1:', r'\', '-----BEGIN PRIVATE KEY-----']) {
      final watch = Stopwatch()..start();
      scrubReportText('key ${unit * 10000}');
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)), reason: unit);
    }
  });
}
