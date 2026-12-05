import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';

void main() {
  final schema = ConfigSchema.decode(File('assets/config_editor/config_schema.json').readAsStringSync());
  final docs = FieldDocs.decode(File('assets/config_editor/config_field_docs.json').readAsStringSync());
  PathSegment seg(String name, [String? variant]) => (name: name, variant: variant);

  group('schema', () {
    test('lists the common protocols', () {
      expect(schema.outbounds.keys, containsAll(['vless', 'vmess', 'trojan', 'shadowsocks', 'hysteria2', 'tuic']));
      expect(schema.endpoints.keys, containsAll(['wireguard', 'awg', 'warp']));
      expect(schema.outbounds.keys, isNot(contains('hinvalid')));
    });

    test('reads the shapes of VLESS', () {
      final vless = schema.outbounds['vless']!;
      expect(vless.properties['uuid']!.kind, SchemaKind.string);
      expect(vless.properties['server_port']!.kind, SchemaKind.integer);
      expect(vless.properties['server_port']!.maximum, 65535);
      expect(vless.properties['tls']!.kind, SchemaKind.object);
      expect(vless.properties['tls']!.properties['alpn']!.kind, SchemaKind.listable);
      expect(vless.properties['tls']!.properties['min_version']!.enumValues, contains('1.3'));
      final transport = vless.properties['transport']!;
      expect(transport.kind, SchemaKind.discriminated);
      expect(transport.variants.keys, containsAll(['ws', 'grpc', 'httpupgrade', 'xhttp']));
      expect(transport.variants['ws']!.properties['headers']!.kind, SchemaKind.map);
      expect(vless.properties['detour']!.tagReference, 'outbound');
    });

    test('every field of every protocol has a kind and a default', () {
      void walk(SchemaNode node, int depth) {
        if (depth > 6) return;
        expect(node.kind, isNotNull);
        node.defaultValue();
        for (final child in node.properties.values) {
          walk(child, depth + 1);
        }
        for (final variant in node.variants.values) {
          walk(variant, depth + 1);
        }
        if (node.items case final items?) walk(items, depth + 1);
        if (node.listableElement case final element?) walk(element, depth + 1);
      }

      for (final node in [...schema.outbounds.values, ...schema.endpoints.values]) {
        walk(node, 0);
      }
    });
  });

  group('docs', () {
    test('finds a protocol field, a shared field and a transport field', () {
      expect(docs.label('vless', [seg('uuid')]), isNotEmpty);
      expect(docs.description('vless', [seg('uuid')]), isNotNull);
      expect(docs.description('trojan', [seg('tls'), seg('server_name')]), isNotNull);
      expect(docs.description('vmess', [seg('transport', 'ws'), seg('path')]), isNotNull);
      expect(docs.isRequired('vless', [seg('server')]), isTrue);
    });

    test('falls back to a label made from the key', () {
      expect(docs.label('vless', [seg('some_unknown_key')]), 'Some unknown key');
      expect(humanizeKey('server_port'), 'Server port');
      expect(humanizeKey('portBindings'), 'Port bindings');
      expect(humanizeKey('tls_fragment'), 'TLS fragment');
    });

    test('links Hiddify protocols to hiddify.com and upstream ones to sing-box', () {
      expect(docs.protocol('mieru').docUri().toString(), 'https://hiddify.com/core/features/protocols/mieru/');
      expect(
        docs.protocol('mieru').docUri(persian: true).toString(),
        'https://hiddify.com/fa/core/features/protocols/mieru/',
      );
      expect(docs.protocol('vless').docUri()?.host, 'sing-box.sagernet.org');
      expect(docs.protocol('vless').displayName, 'VLESS');
    });
  });

  group('document', () {
    test('summarizes protocol, transport and security', () {
      final item = {
        'type': 'vless',
        'transport': {'type': 'xhttp'},
        'tls': {
          'enabled': true,
          'reality': {'enabled': true},
        },
      };
      expect(protocolSummary(item, docs), 'VLESS · XHTTP · REALITY');
      expect(
        protocolSummary({
          'type': 'vmess',
          'transport': {'type': 'ws'},
          'tls': {'enabled': true},
        }, docs),
        'VMess · WS · TLS',
      );
    });

    test('marks what the core marks not secure', () {
      expect(insecureReason({'type': 'socks'}), 'plaintext');
      expect(insecureReason({'type': 'vless'}), 'plaintext');
      expect(
        insecureReason({
          'type': 'vless',
          'tls': {
            'enabled': true,
            'reality': {'enabled': true},
          },
        }),
        isNull,
      );
      expect(
        insecureReason({
          'type': 'trojan',
          'tls': {'enabled': true, 'insecure': true},
        }),
        'tls_insecure',
      );
      expect(insecureReason({'type': 'shadowsocks', 'method': 'none'}), 'no_cipher');
      expect(insecureReason({'type': 'shadowsocks', 'method': 'aes-128-gcm'}), isNull);
      expect(insecureReason({'type': 'wireguard'}), isNull);
      // Juicity is always TLS; a pinned chain hash checks the server, as in the core
      expect(insecureReason({'type': 'juicity'}), isNull);
      expect(
        insecureReason({
          'type': 'juicity',
          'tls': {'insecure': true},
        }),
        'tls_insecure',
      );
      expect(
        insecureReason({
          'type': 'juicity',
          'pinned_certchain_sha256': 'aQc4fdF4Nh0DvC7jIkd3kwZzMk0hQfCHh2OZwBDQ4rc=',
          'tls': {'insecure': true},
        }),
        isNull,
      );
      // ShadowQUIC has no TLS block: its JLS handshake checks the server by the password
      expect(insecureReason({'type': 'shadowquic', 'username': 'u', 'password': 'p'}), isNull);
    });

    test('shows the server, or the first peer of an endpoint', () {
      expect(serverAddress({'server': '1.2.3.4', 'server_port': 443}), '1.2.3.4:443');
      expect(serverAddress({'server': '2001:db8::1', 'server_port': 443}), '[2001:db8::1]:443');
      expect(
        serverAddress({
          'peers': [
            {'address': '5.6.7.8', 'port': 51820},
          ],
        }),
        '5.6.7.8:51820',
      );
      expect(serverAddress({'type': 'warp'}), isNull);
      expect(serverAddress({'server': 'enc:abc', 'server_port': 'enc:def'}), encryptedMark);
      expect(serverAddress({'server': '1.2.3.4', 'server_port': 'enc:def'}), '1.2.3.4');
    });

    test('keeps other keys, and makes unique tags', () {
      final doc = ConfigDocument.tryParse(
        '{"outbounds":[{"type":"vless","tag":"a"}],"endpoints":[{"type":"warp","tag":"a-2"}],"route":{}}',
      )!;
      expect(doc.count, 2);
      expect(doc.uniqueTag('a'), 'a-3');
      expect(doc.uniqueTag('b'), 'b');
      doc.add(ConfigItemKind.outbound, {'type': 'trojan', 'tag': 'c'});
      expect(doc.encode(), contains('"route"'));
      expect(doc.items(ConfigItemKind.outbound).map((i) => i['tag']), ['a', 'c']);
      expect(ConfigDocument.tryParse('not json'), isNull);
      expect(ConfigDocument.tryParse('')!.count, 0);
    });

    test('puts server, port and the account fields first', () {
      final vless = schema.outbounds['vless']!;
      expect(essentialsOf('vless', vless, docs).take(3), ['server', 'server_port', 'uuid']);
    });
  });
}
