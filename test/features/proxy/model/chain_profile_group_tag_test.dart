import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';

void main() {
  test('the group of a chain hop from another profile is a group the user picks in', () {
    expect(isChainProfileGroupTag('🔒 Extra Security · Profile §hide§'), isTrue);
    expect(isChainProfileGroupTag('🔓 Unblocker · Profile §hide§'), isTrue);
    expect(isChainProfileGroupTag('🔓 Unblocker · Selectable §hide§'), isFalse);
    expect(isChainProfileGroupTag('🔒 Extra Security · Profile · first'), isFalse);
    expect(isChainProfileGroupTag('select'), isFalse);
  });
}
