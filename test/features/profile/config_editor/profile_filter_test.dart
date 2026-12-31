import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/config_editor/model/config_document.dart';
import 'package:hiddify/features/profile/config_editor/model/profile_filter.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';

/// The cases are what the core's config.FilteredProxies and KeepOnlyProxies do with the same config
/// and filter (the filter is in the core's keys, so a Go test can read the same file).
void main() {
  final data =
      jsonDecode(File('test/features/profile/config_editor/profile_filter_cases.json').readAsStringSync())
          as Map<String, dynamic>;
  final doc = ConfigDocument(data['config'] as Map<String, dynamic>);

  for (final Map<String, dynamic> c in (data['cases'] as List).cast()) {
    test('filter: ${c['name']}', () {
      final filter = c['filter'] as Map<String, dynamic>;
      List<String>? list(String key) => (filter[key] as List?)?.cast<String>();
      final result = filterProfile(
        doc,
        UserOverride(
          keepNames: list('keep-names'),
          dropNames: list('drop-names'),
          keepProtocols: list('keep-protocols'),
          dropProtocols: list('drop-protocols'),
          keepCountries: list('keep-countries'),
          dropCountries: list('drop-countries'),
          dropInsecure: filter['drop-insecure'] as bool?,
          dropDuplicates: filter['drop-duplicates'] as bool?,
        ),
      );
      expect([for (final ref in result.dropped) doc.items(ref.kind)[ref.index]['tag']], c['dropped']);
      expect(result.noneLeft, c['noneLeft'] ?? false);
      // the hidden one is no proxy of the user's
      if (filter.isNotEmpty) expect(result.total, 7);
    });
  }

  // hiddify-core config.ChosenProxies and KindProxies, after the filter's rules: what KeepTopDialog keeps the
  // protocols, the transports, REALITY and the ones picked by hand in
  test('the kinds kept and the ones picked by hand, of what the other rules leave', () {
    Map<String, dynamic> proxy(String tag, {String type = 'vless', String? transport, bool reality = false, String? detour}) => {
      'type': type,
      'tag': tag,
      'tls': {
        'enabled': true,
        if (reality) 'reality': {'enabled': true},
      },
      if (transport != null) 'transport': {'type': transport},
      'detour': ?detour,
    };
    final doc = ConfigDocument({
      'outbounds': [
        proxy('entry', type: 'trojan'),
        proxy('reality', reality: true, detour: 'entry'),
        proxy('reality ws', reality: true, transport: 'ws'),
        proxy('tls ws', transport: 'ws'),
      ],
    });
    List<Object?> dropped(UserOverride override) => [
      for (final ref in filterProfile(doc, override).dropped) doc.items(ref.kind)[ref.index]['tag'],
    ];
    expect(dropped(const UserOverride(keepTopProtocols: ['trojan'])), ['reality', 'reality ws', 'tls ws']);
    expect(dropped(const UserOverride(keepTopSecurity: ['reality'])), ['tls ws']);
    expect(dropped(const UserOverride(keepTopTransports: ['ws'])), ['entry', 'reality']);
    expect(dropped(const UserOverride(keepTopSecurity: ['reality'], dropNames: ['ws'])), ['reality ws', 'tls ws']);
    // a protocol with no transport or security of its own stays when it is chosen itself, and only then
    final mixed = ConfigDocument({
      'outbounds': [proxy('ss', type: 'shadowsocks'), proxy('grpc', transport: 'grpc'), proxy('tcp')],
    });
    List<Object?> droppedOfMixed(UserOverride override) => [
      for (final ref in filterProfile(mixed, override).dropped) mixed.items(ref.kind)[ref.index]['tag'],
    ];
    expect(
      droppedOfMixed(const UserOverride(keepTopProtocols: ['vless', 'shadowsocks'], keepTopTransports: ['grpc'])),
      ['tcp'],
    );
    expect(droppedOfMixed(const UserOverride(keepTopTransports: ['grpc'])), ['ss', 'tcp']);
    final ports = ConfigDocument({
      'outbounds': [
        {'type': 'vless', 'tag': 'a', 'server_port': 443},
        {'type': 'vless', 'tag': 'b', 'server_port': 80},
        {'type': 'psiphon', 'tag': 'c'},
      ],
    });
    expect(
      [for (final ref in filterProfile(ports, const UserOverride(keepTopPorts: [443])).dropped) ref.index],
      [1, 2],
    );
    // none of the kind is left: that rule is not applied, the others are
    expect(dropped(const UserOverride(keepTopSecurity: ['reality'], dropNames: ['^reality'])), ['reality', 'reality ws']);
    expect(filterProfile(doc, const UserOverride(keepTopTransports: ['grpc'])).noneLeft, isTrue);
    // picked by hand, they run whatever their kind is, while any is still there
    expect(dropped(const UserOverride(keepTopSecurity: ['reality'], keepTags: ['tls ws'])), ['entry', 'reality', 'reality ws']);
    expect(dropped(const UserOverride(keepTopSecurity: ['reality'], keepTags: ['gone'])), ['tls ws']);
    // only the running core knows the fastest, their pings and where their IPs are
    expect(dropped(const UserOverride(keepTop: 1, keepTopMaxPing: 100, keepTopCountries: ['DE'])), isEmpty);
  });

  test('insecure as the core tells it: MASQUE, WARP over it and Sudoku', () {
    const unverified = {'insecure': true};
    expect(insecureReason({'type': 'masque', 'tls': unverified}), 'tls_insecure');
    expect(insecureReason({'type': 'masque'}), isNull);
    expect(
      insecureReason({
        'type': 'masque',
        'tls': {
          ...unverified,
          'certificate_public_key_sha256': ['aa'],
        },
      }),
      isNull,
    );
    expect(insecureReason({'type': 'warp'}), isNull);
    expect(
      insecureReason({
        'type': 'warp',
        'masque': {'tls': unverified},
      }),
      'tls_insecure',
    );
    expect(insecureReason({'type': 'masque-client'}), 'plaintext');
    expect(insecureReason({'type': 'sudoku'}), isNull);
    expect(insecureReason({'type': 'sudoku', 'aead_method': 'none'}), 'no_cipher');
    expect(
      insecureReason({
        'type': 'sudoku',
        'aead_method': 'none',
        'http_mask': {
          'enabled': true,
          'tls': {'enabled': true},
        },
      }),
      isNull,
    );
  });
}
