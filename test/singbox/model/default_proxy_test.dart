import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

// The auto mode replaces the default proxy and the balancer strategy (#2522): a value saved by an
// older version still loads, and the round-robin balancer is no longer what anyone gets by default.
void main() {
  test('saved values of older versions load as the nearest goal', () {
    expect(DefaultProxy.fromKey('balance'), DefaultProxy.spread);
    expect(DefaultProxy.fromKey('first'), DefaultProxy.firstAlive);
    expect(DefaultProxy.fromKey('lowest'), DefaultProxy.lowest);
    expect(DefaultProxy.fromKey('round-robin'), DefaultProxy.lowest);
    expect(DefaultProxy.fromKey(''), DefaultProxy.lowest);
  });

  test('every goal saves under the key the core reads', () {
    for (final mode in DefaultProxy.values) {
      expect(DefaultProxy.fromKey(mode.key), mode);
    }
    expect(DefaultProxy.values.map((e) => e.key), [
      'lowest',
      'stable',
      'spread',
      'first-alive',
      'gaming',
      'streaming',
      'speed',
    ]);
  });

  test('gaming tests servers every minute unless the user chose', () {
    expect(DefaultProxy.gaming.defaultCheckInterval, const Duration(minutes: 1));
    for (final mode in DefaultProxy.values.where((e) => e != DefaultProxy.gaming)) {
      expect(mode.defaultCheckInterval, const Duration(minutes: 10));
    }
  });

  test('fastest is the lowest group; the balance group spreads then', () {
    expect(DefaultProxy.lowest.usesBalanceGroup, isFalse);
    expect(DefaultProxy.lowest.balanceGroupMode, DefaultProxy.spread);
    expect(DefaultProxy.gaming.usesBalanceGroup, isTrue);
    expect(DefaultProxy.gaming.balanceGroupMode, DefaultProxy.gaming);
  });
}
