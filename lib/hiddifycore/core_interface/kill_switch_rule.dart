import 'dart:io';

import 'package:path/path.dart' as p;

/// Whether the kill switch's firewall rule is surely not in place, without asking the privileged
/// service, which may not be installed or not run: the service writes its state file
/// (hiddify-core v2/killswitch, killswitch.json) in [dataDirectory] before it sets the rule, and
/// removes it only once the rule is gone. False also when the folder cannot be looked into.
bool killSwitchNeverSet(String dataDirectory) {
  final directory = FileStat.statSync(dataDirectory);
  if (directory.type == FileSystemEntityType.notFound) return true;
  // without the right to go through the folder, a file in it reads as missing
  if (!Platform.isWindows && directory.mode & 1 == 0) return false;
  return FileStat.statSync(p.join(dataDirectory, 'killswitch.json')).type == FileSystemEntityType.notFound;
}
