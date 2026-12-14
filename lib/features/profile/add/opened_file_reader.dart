import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hiddify/features/profile/add/profile_files.dart';

/// Files the system opened with the app: a tap on a `.ovpn` or `.conf` file in a file manager or a
/// chat on Android, a double click or "Open with" in Explorer on Windows. Native code keeps them
/// until Dart takes them (`take`), and says `opened` when more come while the app runs:
/// `OpenFileActivity.kt` on Android, `opened_files.cpp` on Windows.
const openedFilesChannel = MethodChannel('com.hiddify.app/opened_files');

/// A file bigger than this is not read: a config is a few KB, a zip of them some hundred.
const maxOpenedFileBytes = 8 * 1024 * 1024;

/// The files in what native code answered to `take`: maps with the file's `name` and either its
/// `bytes` (Android, which reads the file while it may) or its `path` (Windows), read here with
/// [readFile]. A file that is missing, empty, unreadable or over [maxOpenedFileBytes] is left out.
Future<List<ProfileFile>> openedFilesFrom(
  Object? taken, {
  Future<Uint8List?> Function(String path) readFile = readOpenedFile,
}) async {
  final files = <ProfileFile>[];
  if (taken is! List) return files;
  for (final item in taken) {
    if (item is! Map) continue;
    final path = item['path'];
    var name = item['name'];
    if (name is! String || name.isEmpty) name = path is String ? path.split(RegExp(r'[\\/]')).last : '';
    Uint8List? bytes;
    if (item['bytes'] case final Uint8List b) {
      bytes = b;
    } else if (path is String && path.isNotEmpty) {
      bytes = await readFile(path);
    }
    if (bytes == null || bytes.isEmpty || bytes.length > maxOpenedFileBytes) continue;
    files.add((name: name, bytes: bytes));
  }
  return files;
}

/// The file at [path]; null when it is not there, cannot be read or is over [maxOpenedFileBytes].
Future<Uint8List?> readOpenedFile(String path) async {
  try {
    final file = File(path);
    if (await file.length() > maxOpenedFileBytes) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}
