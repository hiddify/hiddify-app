import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/device_fields.dart';

/// hiddify-core takes what reaches into the device out of every profile (config.KeepInItsPlace).
void main() {
  test('the fields the core takes out of a config are found', () {
    final config = jsonEncode({
      'outbounds': [
        {
          'type': 'ssh',
          'private_key_path': '/home/a/.ssh/id',
          'tcp_multi_path': true,
          'tls': {
            'certificate_path': ['ca.pem'],
            'key_path': '',
          },
          'transport': {
            'type': 'ws',
            'path': '/ws',
            'headers': {'x_path': '1'},
          },
        },
      ],
      'endpoints': [
        {'type': 'wireguard', 'system': true, 'name': 'wg0', 'state_directory': 'ts'},
      ],
      'route': {'rule_file': 'mine'},
    });
    expect(deviceFieldsOf(config), {'private_key_path', 'certificate_path', 'system', 'name'});
  });

  test('other texts have none', () {
    for (final text in ['', 'vless://id@a.com:443', '{"a_path":', '{"outbounds":[{"type":"socks","server":"a"}]}']) {
      expect(deviceFieldsOf(text), isEmpty, reason: text);
    }
  });

  test('the editor offers no field the core takes out, and no Tor', () {
    final schema = ConfigSchema.decode(File('assets/config_editor/config_schema.json').readAsStringSync());
    final tls = schema.protocol(ConfigItemKind.outbound, 'vless')!.properties['tls']!.properties;
    expect(tls, contains('certificate'));
    expect(tls, isNot(contains('certificate_path')));
    final ssh = schema.protocol(ConfigItemKind.outbound, 'ssh')!.properties;
    expect(ssh, containsPair('private_key', anything));
    expect(ssh, contains('tcp_multi_path'));
    for (final field in ['private_key_path', 'netns', 'protect_path']) {
      expect(ssh, isNot(contains(field)));
    }
    expect(protocolCatalog, isNot(contains('tor')));
    expect(hiddenProtocols, contains('tor'));
  });
}
