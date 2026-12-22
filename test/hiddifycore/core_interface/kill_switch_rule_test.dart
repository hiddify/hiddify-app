import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/hiddifycore/core_interface/kill_switch_rule.dart';

/// Turning the kill switch off with no VPN service ever installed asked for the administrator's
/// password, or said that the firewall was still on: no answer was taken for a rule in place.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('kill-switch'));
  tearDown(() {
    if (!Platform.isWindows) Process.runSync('chmod', ['755', dir.path]);
    dir.deleteSync(recursive: true);
  });

  test('a service never installed set no rule', () {
    expect(killSwitchNeverSet('${dir.path}/missing'), isTrue);
  });

  test('an installed service with no state file has no rule', () {
    if (!Platform.isWindows) Process.runSync('chmod', ['711', dir.path]);
    File('${dir.path}/control.secret').writeAsStringSync('secret');
    expect(killSwitchNeverSet(dir.path), isTrue);
  });

  test('a state file says a rule may be in place, whatever it holds', () {
    if (!Platform.isWindows) Process.runSync('chmod', ['711', dir.path]);
    File('${dir.path}/killswitch.json').writeAsStringSync('');
    expect(killSwitchNeverSet(dir.path), isFalse);
  });

  test('a folder that cannot be looked into is not taken for one without a rule', () {
    Process.runSync('chmod', ['700', dir.path]);
    expect(killSwitchNeverSet(dir.path), isFalse);
  }, skip: Platform.isWindows);
}
