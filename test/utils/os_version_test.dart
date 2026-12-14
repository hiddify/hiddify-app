import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/os_version.dart';

void main() {
  test('Windows 11 is named 11, though its registry name still says Windows 10', () {
    expect(readableOsVersion('"Windows 10 Pro" 10.0 (Build 26200)'), '"Windows 11 Pro" 10.0 (Build 26200)');
    expect(readableOsVersion('"Windows 10 Home" 10.0 (Build 22000)'), '"Windows 11 Home" 10.0 (Build 22000)');
  });

  test('Windows 10 and other systems are left as they are', () {
    expect(readableOsVersion('"Windows 10 Pro" 10.0 (Build 19045)'), '"Windows 10 Pro" 10.0 (Build 19045)');
    expect(readableOsVersion('Version 26.1 (Build 25B78)'), 'Version 26.1 (Build 25B78)');
    expect(readableOsVersion('Linux 6.8.0-45-generic #45-Ubuntu SMP'), 'Linux 6.8.0-45-generic #45-Ubuntu SMP');
  });

  test('Windows 11 is told from 10 by its build, as both say 10.0', () {
    expect(windowsMajorVersion('"Windows 10 Pro" 10.0 (Build 22631)'), '11');
    expect(windowsMajorVersion('"Windows 10 Pro" 10.0 (Build 19045)'), '10');
    expect(windowsMajorVersion('something else'), '');
  });
}
