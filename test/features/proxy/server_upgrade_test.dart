import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/widget/server_upgrade.dart';
import 'package:hiddify/hiddifycore/generated/google/protobuf/timestamp.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

ServerUpgrade _upgrade(String id) => ServerUpgrade(
  id: id,
  warnFrom: Timestamp.fromDateTime(DateTime.utc(2027, 2, 5)),
  removeAt: Timestamp.fromDateTime(DateTime.utc(2027, 3, 15)),
);

void main() {
  test('the proxies in use name each upgrade once, the chain hop included', () {
    final list = OutboundGroupList(
      items: [
        OutboundGroup(
          items: [
            OutboundInfo(tag: 'a', needsUpgrade: [_upgrade('reality_classical_key_share')]),
            OutboundInfo(tag: 'b'),
          ],
        ),
        OutboundGroup(
          items: [
            OutboundInfo(tag: 'c', needsUpgrade: [_upgrade('reality_classical_key_share')]),
          ],
        ),
      ],
      chainHop: OutboundInfo(tag: 'hop', needsUpgrade: [_upgrade('other')]),
    );
    expect(serverUpgradesOf(list).map((u) => u.id), ['reality_classical_key_share', 'other']);
    expect(serverUpgradesOf(OutboundGroupList()), isEmpty);
    expect(OutboundInfo(tag: 'b').needsServerUpgrade, isFalse);
  });

  test('each upgrade is worded with the date it is removed', () async {
    final t = await AppLocale.en.build();
    final known = serverUpgradeText(t, _upgrade('reality_classical_key_share'));
    expect(known, contains('REALITY'));
    expect(known, contains('2027'));
    final unknown = serverUpgradeText(t, _upgrade('future_change'));
    expect(unknown, contains('future_change'));
    expect(unknown, contains('2027'));
  });
}
