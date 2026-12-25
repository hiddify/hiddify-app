import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

// #2979: the traffic no routing rule matches goes to the proxy unless the user picks direct or
// block (#3079); the keys are the values the core reads in `default-outbound`.
void main() {
  test('every choice saves under the key the core reads', () {
    expect(DefaultOutbound.values.map((e) => e.key), ['proxy', 'direct', 'block']);
    for (final value in DefaultOutbound.values) {
      expect(DefaultOutbound.fromKey(value.key), value);
    }
  });

  test('nothing saved, or an unknown value, keeps the proxy', () {
    expect(DefaultOutbound.fromKey(null), DefaultOutbound.proxy);
    expect(DefaultOutbound.fromKey(''), DefaultOutbound.proxy);
    expect(DefaultOutbound.fromKey('unknown'), DefaultOutbound.proxy);
  });
}
