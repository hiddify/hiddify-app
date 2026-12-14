import 'dart:io';

import 'package:flutter/foundation.dart';

/// The build number in Windows's `"Windows 10 Pro" 10.0 (Build 22631)`, or null for another string.
int? windowsBuild(String operatingSystemVersion) =>
    int.tryParse(RegExp(r'Build (\d+)').firstMatch(operatingSystemVersion)?.group(1) ?? '');

/// Windows 11 starts at build 22000; it still says 10.0, and its registry name still says
/// "Windows 10".
const _firstWindows11Build = 22000;

/// [operatingSystemVersion] as a person knows the system: Windows 11 named as 11, not by the
/// "Windows 10" its registry keeps. Any other string is returned as it is.
String readableOsVersion(String operatingSystemVersion) {
  final build = windowsBuild(operatingSystemVersion);
  if (build == null || build < _firstWindows11Build) return operatingSystemVersion;
  return operatingSystemVersion.replaceFirst(RegExp(r'Windows 10(?![\d.])'), 'Windows 11');
}

/// `11` or `10` for a Windows version string, empty when it names no build.
String windowsMajorVersion(String operatingSystemVersion) {
  final build = windowsBuild(operatingSystemVersion);
  if (build == null) return '';
  return build >= _firstWindows11Build ? '11' : '10';
}

/// This system's [readableOsVersion]; `web` on the web, which has no system string.
String get currentOsVersion => kIsWeb ? 'web' : readableOsVersion(Platform.operatingSystemVersion);
