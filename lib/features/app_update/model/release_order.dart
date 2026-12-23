import 'package:version/version.dart';

/// [version] with the [suffix] of its tag, to compare releases: 6.3.0.b1 < 6.3.0.b2 < 6.3.0.b10 <
/// 6.3.0. The number in a suffix is compared as a number, and a version without one is the newest.
Version releaseOrder(String version, String suffix) {
  final parts = RegExp(r'[A-Za-z]+|\d+').allMatches(suffix).map((m) => m[0]!);
  return Version.parse(parts.isEmpty ? version : '$version-${parts.join('.')}');
}
