import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// Shared preferences kept in one JSON file of our choosing.
///
/// The Windows plugin always writes `shared_preferences.json` in `%APPDATA%\Hiddify\hiddify`; the
/// portable zip uses this store instead so its settings stay in its own data folder.
final class FilePreferencesStore extends InMemorySharedPreferencesStore {
  FilePreferencesStore._(this.file, Map<String, Object> data) : super.withData(data);

  static const fileName = 'shared_preferences.json';

  final File file;

  /// Opens the store in [directory]. When it has no file yet, the keys starting with
  /// [migratePrefix] are moved into it from [migrateFrom], the file an earlier build wrote.
  factory FilePreferencesStore.open(Directory directory, {File? migrateFrom, String? migratePrefix}) {
    final file = File(p.join(directory.path, fileName));
    if (file.existsSync()) return FilePreferencesStore._(file, _read(file));

    final data = <String, Object>{};
    if (migrateFrom != null && migratePrefix != null && migrateFrom.existsSync()) {
      final old = _read(migrateFrom);
      final moved = {
        for (final e in old.entries)
          if (e.key.startsWith(migratePrefix)) e.key: e.value,
      };
      if (moved.isNotEmpty) {
        data.addAll(moved);
        _write(file, data);
        old.removeWhere((key, _) => moved.containsKey(key));
        old.isEmpty ? migrateFrom.deleteSync() : _write(migrateFrom, old);
      }
    }
    return FilePreferencesStore._(file, data);
  }

  /// Renames a settings [file] whose content can not be read, so that the app starts with new settings; the
  /// broken one is kept for a look. One that is fine, or that can not be opened now, stays.
  static void putAsideBroken(File file) {
    if (file.existsSync()) _read(file);
  }

  static Map<String, Object> _read(File file) {
    try {
      // decoded here, not by readAsStringSync: bytes that are not UTF-8 then fail as a FormatException,
      // a damaged file like bad JSON, not a FileSystemException that stopped the app's start
      final decoded = jsonDecode(utf8.decode(file.readAsBytesSync()));
      if (decoded is Map<String, dynamic>) {
        return {
          for (final e in decoded.entries)
            if (e.value != null) e.key: e.value as Object,
        };
      }
    } on FormatException {
      // a damaged file is kept for a look and replaced by an empty one
      file.renameSync('${file.path}.corrupt');
    }
    return {};
  }

  /// Written beside the file and renamed over it, so a crash mid-write never leaves half a file.
  static void _write(File file, Map<String, Object> data) {
    final temp = File('${file.path}.tmp');
    temp.writeAsStringSync(jsonEncode(data), flush: true);
    temp.renameSync(file.path);
  }

  /// False when the file can not be written, as the Windows plugin answers.
  Future<bool> _save() async {
    try {
      _write(file, await getAllWithPrefix(''));
      return true;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await super.setValue(valueType, key, value);
    return _save();
  }

  @override
  Future<bool> remove(String key) async {
    await super.remove(key);
    return _save();
  }

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) async {
    await super.clearWithParameters(parameters);
    return _save();
  }
}
