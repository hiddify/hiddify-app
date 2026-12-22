import 'dart:convert';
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

    test('offers the IKEv2 client with its account fields, not the server', () {
      final ikev2 = schema.endpoints['ikev2-client'];
      expect(ikev2, isNotNull);
      expect(essentialsOf('ikev2-client', ikev2!, docs).take(5), [
        'server',
        'server_port',
        'pre_shared_key',
        'username',
        'password',
      ]);
      expect(hiddenProtocols, contains('ikev2-server'));
    });

    test('offers the SSTP client, not the server', () {
      expect(schema.endpoints['sstp-client'], isNotNull);
      expect(hiddenProtocols, contains('sstp-server'));
      expect(hiddenProtocols, isNot(contains('sstp-client')));
    });
  });

  group('references', () {
    ConfigDocument doc() => ConfigDocument({
      'outbounds': [
        {'type': 'vless', 'tag': 'A'},
        {'type': 'vless', 'tag': 'B', 'detour': 'A'},
        {'type': 'selector', 'tag': 'G', 'outbounds': ['A', 'B'], 'default': 'A'},
      ],
      'endpoints': [
        {'type': 'warp', 'tag': 'W', 'profile': {'detour': 'A'}},
      ],
    });

    test('a rename takes every reference with it', () {
      final d = doc();
      d.replace(ConfigItemKind.outbound, 0, {'type': 'vless', 'tag': 'Home'});
      expect(d.retarget('A', 'Home'), hasLength(3));
      expect(d.items(ConfigItemKind.outbound)[1]['detour'], 'Home');
      expect(d.items(ConfigItemKind.outbound)[2]['outbounds'], ['Home', 'B']);
      expect(d.items(ConfigItemKind.outbound)[2]['default'], 'Home');
      expect(d.items(ConfigItemKind.endpoint)[0]['profile'], {'detour': 'Home'});
    });

    test('a removal leaves no reference to the item, and its undo puts them back', () {
      final d = doc();
      final before = d.encode();
      final removed = d.removeAt(ConfigItemKind.outbound, 0);
      final undo = d.retarget('A', null);
      expect(d.encode(), isNot(contains('"A"')));
      expect(d.items(ConfigItemKind.outbound)[1]['outbounds'], ['B']);
      d.insert(ConfigItemKind.outbound, 0, removed);
      for (final restore in undo) {
        restore();
      }
      expect(jsonDecode(d.encode()), jsonDecode(before));
    });

    test('another item with the same tag keeps the references', () {
      final d = doc()..add(ConfigItemKind.outbound, {'type': 'trojan', 'tag': 'A'});
      d.removeAt(ConfigItemKind.outbound, 0);
      expect(d.retarget('A', null), isEmpty);
      expect(d.items(ConfigItemKind.outbound)[0]['detour'], 'A');
    });
  });

  test('a field with the wrong kind of value is named, and does not break the list', () {
    for (final (item, field) in [
      ({'type': 'vless', 'tag': 5}, 'tag'),
      ({'type': 1}, 'type'),
      ({'type': 'vless', 'tls': true}, 'tls'),
      ({'type': 'vless', 'transport': 'ws'}, 'transport'),
    ]) {
      expect(wrongTypeField(item), field);
      insecureReason(item);
      ConfigProblems.of(ConfigDocument({'outbounds': [item]}));
    }
    expect(wrongTypeField({'type': 'vless', 'tag': 'a', 'tls': {'enabled': true}}), isNull);
    insecureReason({'type': 'shadowsocks', 'method': 5});
    insecureReason({'type': 'vless', 'encryption': 1});
  });

  group('import', () {
    ConfigDocument existing() => ConfigDocument({
      'outbounds': [
        {'type': 'vless', 'tag': 'server', 'server': '1.1.1.1', 'server_port': 443},
      ],
      'endpoints': <dynamic>[],
    });

    test('adds the proxies of a parsed link after the ones already in the profile', () {
      final doc = existing();
      final added = doc.importFrom(
        jsonEncode({
          'outbounds': [
            {'type': 'trojan', 'tag': 'second', 'server': '2.2.2.2', 'server_port': 443},
          ],
        }),
      );
      expect(added, 1);
      expect(doc.items(ConfigItemKind.outbound).map((o) => o['tag']), ['server', 'second']);
    });

    test('leaves out groups and the built-in outbounds, keeps endpoints', () {
      final doc = existing();
      final added = doc.importFrom(
        jsonEncode({
          'outbounds': [
            {
              'type': 'selector',
              'tag': 'select',
              'outbounds': ['a'],
            },
            {
              'type': 'urltest',
              'tag': 'auto',
              'outbounds': ['a'],
            },
            {'type': 'direct', 'tag': 'direct'},
            {'type': 'block', 'tag': 'block'},
            {'type': 'vmess', 'tag': 'a', 'server': '3.3.3.3', 'server_port': 80},
          ],
          'endpoints': [
            {'type': 'wireguard', 'tag': 'wg'},
          ],
        }),
      );
      expect(added, 2);
      expect(doc.items(ConfigItemKind.outbound).map((o) => o['tag']), ['server', 'a']);
      expect(doc.items(ConfigItemKind.endpoint).map((o) => o['tag']), ['wg']);
    });

    test('a taken tag gets a number, and a detour of the same import follows it', () {
      final doc = existing();
      doc.importFrom(
        jsonEncode({
          'outbounds': [
            {'type': 'vless', 'tag': 'server', 'server': '4.4.4.4', 'server_port': 443},
            {'type': 'socks', 'tag': 'via', 'server': '5.5.5.5', 'server_port': 1080, 'detour': 'server'},
          ],
        }),
      );
      final outbounds = doc.items(ConfigItemKind.outbound);
      expect(outbounds.map((o) => o['tag']), ['server', 'server-2', 'via']);
      expect(outbounds[0]['server'], '1.1.1.1');
      expect(outbounds[2]['detour'], 'server-2');
    });

    test('a detour to a tag two imported items share follows the first', () {
      final doc = existing();
      doc.importFrom(
        jsonEncode({
          'outbounds': [
            {'type': 'vless', 'tag': 'x', 'server': '7.7.7.7', 'server_port': 443},
            {'type': 'vless', 'tag': 'x', 'server': '8.8.8.8', 'server_port': 443},
            {'type': 'socks', 'tag': 'via', 'server': '9.9.9.9', 'server_port': 1080, 'detour': 'x'},
          ],
        }),
      );
      final outbounds = doc.items(ConfigItemKind.outbound);
      expect(outbounds.map((o) => o['tag']), ['server', 'x', 'x-2', 'via']);
      expect(outbounds[3]['detour'], 'x');
    });

    test('an item without a tag is named after its type', () {
      final doc = existing();
      doc.importFrom(
        jsonEncode({
          'outbounds': [
            {'type': 'vless', 'server': '6.6.6.6', 'server_port': 443},
          ],
        }),
      );
      expect(doc.items(ConfigItemKind.outbound).last['tag'], 'vless');
    });

    test('adds nothing from text that is not a config', () {
      final doc = existing();
      expect(doc.importFrom('not json'), 0);
      expect(doc.importFrom('[1, 2]'), 0);
      expect(doc.importFrom(''), 0);
      expect(doc.count, 1);
    });
  });

  group('clean up', () {
    Map<String, dynamic> vless(String tag, {String uuid = 'u1', String? detour, String sni = 'a.com'}) => {
      'type': 'vless',
      'tag': tag,
      'server': '1.2.3.4',
      'server_port': 443,
      'uuid': uuid,
      'tls': {'enabled': true, 'server_name': sni},
      'detour': ?detour,
    };
    Map<String, dynamic> plainSocks(String tag) => {'type': 'socks', 'tag': tag, 'server': '5.6.7.8', 'server_port': 1080};

    test('finds copies under another name, whatever the key order, and never a different proxy', () {
      final reordered = {
        'tls': {'server_name': 'a.com', 'enabled': true},
        'uuid': 'u1',
        'server_port': 443,
        'server': '1.2.3.4',
        'tag': 'copy',
        'type': 'vless',
      };
      final doc = ConfigDocument({
        'outbounds': [vless('first'), reordered, vless('other uuid', uuid: 'u2'), vless('other sni', sni: 'b.com')],
      });
      final problems = ConfigProblems.of(doc, schema: schema);
      expect(problems.duplicates, {(kind: ConfigItemKind.outbound, index: 1): 'first'});
      expect(problems.insecure, isEmpty);
      expect(problems.unreadable, isEmpty);
    });

    test('marks insecure and unreadable items, and leaves groups and built-in outbounds alone', () {
      final doc = ConfigDocument({
        'outbounds': [
          plainSocks('socks'),
          {'type': 'no-such-protocol', 'tag': 'x'},
          {'tag': 'no type'},
          'not an object',
          {'type': 'selector', 'tag': 'select', 'outbounds': <dynamic>[]},
          {'type': 'selector', 'tag': 'select2', 'outbounds': <dynamic>[]},
          {'type': 'direct', 'tag': 'direct'},
        ],
      });
      final problems = ConfigProblems.of(doc, schema: schema);
      expect(problems.insecure, {(kind: ConfigItemKind.outbound, index: 0)});
      expect(problems.unreadable, {
        (kind: ConfigItemKind.outbound, index: 1),
        (kind: ConfigItemKind.outbound, index: 2),
        (kind: ConfigItemKind.outbound, index: 3),
      });
      expect(problems.duplicates, isEmpty);
    });

    test('removes only the chosen kinds', () {
      final doc = ConfigDocument({
        'outbounds': [vless('a'), vless('b'), plainSocks('s'), {'type': 'no-such-protocol', 'tag': 'x'}],
      });
      final problems = ConfigProblems.of(doc, schema: schema);
      expect(doc.removeProblems(problems, {ConfigProblem.duplicate, ConfigProblem.unreadable}), 2);
      expect(doc.tags, ['a', 's']);
      expect(doc.removeProblems(ConfigProblems.of(doc, schema: schema), {ConfigProblem.insecure}), 1);
      expect(doc.tags, ['a']);
      expect(doc.removeProblems(ConfigProblems.of(doc, schema: schema), ConfigProblem.values.toSet()), 0);
    });

    test('a detour to a removed copy follows the first one; a detour keeps an insecure proxy', () {
      final doc = ConfigDocument({
        'outbounds': [
          vless('a'),
          vless('b'),
          vless('via b', uuid: 'u3', detour: 'b'),
          plainSocks('s'),
          vless('via s', uuid: 'u4', detour: 's'),
          plainSocks('lonely'),
          {
            'type': 'selector',
            'tag': 'select',
            'outbounds': ['a', 'b', 'lonely'],
          },
        ],
      });
      final removed = doc.removeProblems(ConfigProblems.of(doc, schema: schema), ConfigProblem.values.toSet());
      expect(removed, 2);
      expect(doc.tags, ['a', 'via b', 's', 'via s', 'select']);
      final items = doc.items(ConfigItemKind.outbound);
      expect(items[1]['detour'], 'a');
      expect(items[3]['detour'], 's');
      // "lonely" repeats "s", which stays for "via s"
      expect(items[4]['outbounds'], ['a', 's']);
    });

    Map<String, dynamic> insecureVless(String tag) => {
      ...vless(tag),
      'tls': {'enabled': true, 'server_name': 'a.com', 'insecure': true},
    };

    test('a group never names a removed copy whose first one goes too', () {
      final doc = ConfigDocument({
        'outbounds': [
          insecureVless('a'),
          insecureVless('b'),
          vless('c', uuid: 'u2'),
          {
            'type': 'selector',
            'tag': 'select',
            'outbounds': ['a', 'b', 'c'],
            'default': 'b',
          },
        ],
      });
      final removed = doc.removeProblems(ConfigProblems.of(doc, schema: schema), {
        ConfigProblem.duplicate,
        ConfigProblem.insecure,
      });
      expect(removed, 2);
      expect(doc.tags, ['c', 'select']);
      final group = doc.items(ConfigItemKind.outbound)[1];
      expect(group['outbounds'], ['c']);
      expect(group.containsKey('default'), isFalse);
    });

    test("a group's default follows a removed copy to the first one", () {
      final doc = ConfigDocument({
        'outbounds': [
          vless('a'),
          vless('b'),
          vless('c', uuid: 'u2'),
          {
            'type': 'selector',
            'tag': 'select',
            'outbounds': ['b', 'c'],
            'default': 'b',
          },
        ],
      });
      expect(doc.removeProblems(ConfigProblems.of(doc, schema: schema), {ConfigProblem.duplicate}), 1);
      final group = doc.items(ConfigItemKind.outbound)[2];
      expect(group['outbounds'], ['a', 'c']);
      expect(group['default'], 'a');
    });

    test('a group keeps its first member when all of them would go', () {
      final doc = ConfigDocument({
        'outbounds': [
          plainSocks('s1'),
          {...plainSocks('s2'), 'server_port': 1081},
          {
            'type': 'urltest',
            'tag': 'auto',
            'outbounds': ['s1', 's2'],
          },
        ],
      });
      expect(doc.removeProblems(ConfigProblems.of(doc, schema: schema), {ConfigProblem.insecure}), 1);
      expect(doc.tags, ['s1', 'auto']);
      expect(doc.items(ConfigItemKind.outbound)[1]['outbounds'], ['s1']);
    });

    test('a copy with the same tag as the first is removed and the first keeps its tag', () {
      final doc = ConfigDocument({
        'outbounds': [vless('a'), vless('a'), vless('via a', uuid: 'u3', detour: 'a')],
      });
      expect(doc.removeProblems(ConfigProblems.of(doc, schema: schema), {ConfigProblem.duplicate}), 1);
      expect(doc.tags, ['a', 'via a']);
      expect(doc.items(ConfigItemKind.outbound)[1]['detour'], 'a');
    });
  });
}
