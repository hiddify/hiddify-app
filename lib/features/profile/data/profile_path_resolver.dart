import 'dart:io';

import 'package:path/path.dart' as p;

class ProfilePathResolver {
  const ProfilePathResolver(this._workingDir);

  final Directory _workingDir;

  Directory get directory => Directory(p.join(_workingDir.path, "configs"));

  File file(String fileName) {
    return File(p.join(directory.path, "$fileName.json"));
  }

  File tempFile(String fileName) => file("$fileName.tmp");

  /// Where an update's new config is made ready before it takes the place of [file]; it ends in
  /// `.tmp.json`, so the salvage of a broken database does not take it for a profile.
  File stagedFile(String fileName) => file("$fileName.new.tmp");
}
