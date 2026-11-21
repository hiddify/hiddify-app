import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/gen/translations.g.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

// The core names its own groups "lowest" and "balance", and sends a spreading balancer's strategy
// ("round-robin") where a group's chosen server goes; the app shows them in its language (#2655).
void main() {
  test('the core groups are named in the app language', () async {
    final t = await AppLocale.zhCn.build();
    expect(groupDisplayName(lowestGroupTag, t), t.pages.settings.routing.defaultProxy.lowest);
    expect(groupDisplayName(balanceGroupTag, t), t.pages.settings.routing.defaultProxy.balance);
    expect(groupDisplayName(lowestGroupTag, t), isNot(lowestGroupTag));
    expect(groupDisplayName('My group', t), 'My group');
  });

  test('a list row names a core group in the app language, a proxy by its own name', () async {
    final t = await AppLocale.zhCn.build();
    final lowest = OutboundInfo(tag: 'lowest', tagDisplay: 'lowest', isGroup: true, groupSelectedTagDisplay: 'srv');
    expect(lowest.displayName(t), t.pages.settings.routing.defaultProxy.lowest);
    expect(lowest.groupNowDisplay(t), 'srv');

    // a proxy that happens to be called "balance" is not the core's group
    final proxy = OutboundInfo(tag: 'balance', tagDisplay: 'balance', detour: 'hop');
    expect(proxy.displayName(t), 'balance → hop');
  });

  test("a balancer's strategy is shown in the app language", () async {
    final t = await AppLocale.zhCn.build();
    final balance = OutboundInfo(
      tag: 'balance',
      tagDisplay: 'balance',
      isGroup: true,
      groupSelectedTagDisplay: 'round-robin',
    );
    expect(balance.displayName(t), t.pages.settings.routing.defaultProxy.balance);
    expect(balance.groupNowDisplay(t), t.pages.settings.routing.balancerStrategy.roundRobin);
    expect(balance.groupNowDisplay(t), isNot('round-robin'));
  });
}
