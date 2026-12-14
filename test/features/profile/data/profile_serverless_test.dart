import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/profile/data/profile_data_mapper.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';

// The config the core stores for patterniha's serverless subscription (hiddify-app#2851), trimmed.
const _serverless = '''
{"outbounds":[
  {"type":"direct","tag":"Serverless-v68-fragA § 0","finalmask":{"tcp":[{"type":"merge","settings":{"times":100}},{"type":"fragment","settings":{"packets":"tlshello","lengths":["6","32","1"]}}]}},
  {"type":"direct","tag":"Serverless-v68-oob § 2","finalmask":{"tcp":[{"type":"oob","settings":{"bytes":[0,0]}}]}}
]}''';

ProfileEntriesCompanion _entry(Map<String, dynamic>? headers) =>
    ProfileEntriesCompanion(populatedHeaders: Value(jsonEncode(headers)));

bool _marked(ProfileEntriesCompanion entry) =>
    ProfileParser.serverlessHeader(decodeProfileHeaders(entry.populatedHeaders.value)?['serverless']);

void main() {
  test('a config of masked direct proxies only is serverless', () {
    expect(ProfileParser.isServerlessConfig(_serverless), isTrue);
    // the old fragment links (direct://?fragment=...) are read as a TLS fragment
    expect(
      ProfileParser.isServerlessConfig('{"outbounds":[{"type":"direct","tag":"F","tls_fragment":{"enabled":true}}]}'),
      isTrue,
    );
  });

  test('a server, an endpoint or a plain direct connection is not serverless', () {
    expect(
      ProfileParser.isServerlessConfig(
        '{"outbounds":[{"type":"direct","tag":"a","finalmask":{"tcp":[{"type":"oob"}]}},'
        '{"type":"vless","tag":"b","server":"example.com","server_port":443}]}',
      ),
      isFalse,
    );
    expect(
      ProfileParser.isServerlessConfig(
        '{"outbounds":[{"type":"direct","tag":"a","finalmask":{"tcp":[{"type":"oob"}]}}],'
        '"endpoints":[{"type":"warp","tag":"w"}]}',
      ),
      isFalse,
    );
    expect(ProfileParser.isServerlessConfig('{"outbounds":[{"type":"direct","tag":"a"}]}'), isFalse);
    expect(ProfileParser.isServerlessConfig('{"outbounds":[]}'), isFalse);
    // an encrypted config can not be read
    expect(ProfileParser.isServerlessConfig('henc://sealed'), isNull);
  });

  test('the stored config sets the serverless header, and takes a stale one away', () {
    final marked = ProfileParser.withServerless(_entry({'profile-title': 'P'}), _serverless);
    expect(_marked(marked), isTrue);
    expect(decodeProfileHeaders(marked.populatedHeaders.value)?['profile-title'], 'P');

    final stale = ProfileParser.withServerless(
      _entry({'serverless': true}),
      '{"outbounds":[{"type":"vless","tag":"b"}]}',
    );
    expect(_marked(stale), isFalse);
    expect(decodeProfileHeaders(stale.populatedHeaders.value)!.containsKey('serverless'), isFalse);
  });

  test("the subscription's serverless header counts only for a config that can not be read", () {
    expect(_marked(ProfileParser.withServerless(_entry({'serverless': '1'}), 'henc://sealed')), isTrue);
    expect(_marked(ProfileParser.withServerless(_entry({}), 'henc://sealed')), isFalse);
  });

  test('an entry that does not set its headers is left as it is', () {
    const entry = ProfileEntriesCompanion();
    expect(ProfileParser.withServerless(entry, _serverless), same(entry));
  });

  test('the serverless header is kept from a subscription and shown on the profile', () {
    expect(ProfileParser.allowedProfileHeaders, contains('serverless'));
    final profile = ProfileEntity.local(
      id: 'id',
      active: false,
      name: 'P',
      lastUpdate: DateTime(2026),
      populatedHeaders: {'serverless': true},
    );
    expect(profile.isServerless, isTrue);
    expect(profile.copyWith(populatedHeaders: {}).isServerless, isFalse);
  });
}
