import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';

void main() {
  test('the group of a chain hop from another profile is a group the user picks in', () {
    expect(isChainProfileGroupTag('🔒 Extra Security · Profile §hide§'), isTrue);
    expect(isChainProfileGroupTag('🔓 Unblocker · Profile §hide§'), isTrue);
    expect(isChainProfileGroupTag('🔓 Unblocker · Selectable §hide§'), isFalse);
    expect(isChainProfileGroupTag('🔒 Extra Security · Profile · first'), isFalse);
    expect(isChainProfileGroupTag('select'), isFalse);
  });

  // hiddify-core chain.go ChainProfileMemberTag: the proxy's own tag, then the hop after a §
  test('a proxy a chain hop took from another profile names the hop and its own tag there', () {
    expect(chainProfileMemberOf('10.0.0.1 § 0 § 🔓 Unblocker · Profile'), (hop: ChainType.unblocker, tag: '10.0.0.1 § 0'));
    expect(chainProfileMemberOf('vpn § 🔒 Extra Security · Profile'), (hop: ChainType.extraSecurity, tag: 'vpn'));
    expect(chainProfileMemberOf('helper § 🔓 Unblocker · Profile §hide§'), (hop: ChainType.unblocker, tag: 'helper'));
    expect(chainProfileMemberOf('10.0.0.1 § 0'), isNull, reason: 'a proxy of the main profile');
    expect(chainProfileMemberOf('🔓 Unblocker · Profile §hide§'), isNull, reason: 'the hop group itself');
    expect(chainProfileMemberOf('🔓 Unblocker · Psiphon §hide§'), isNull);
    expect(chainProfileMemberOf('select'), isNull);
  });
}
