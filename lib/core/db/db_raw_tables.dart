import 'package:sqlite3/sqlite3.dart';

/// The rows of [tables] in the SQLite file at [path], read as they are (no migration); a table
/// SQLite can not read has none. Null when the file is not a database any more.
Map<String, List<Map<String, Object?>>>? readRawTables(String path, List<String> tables) {
  Database? raw;
  try {
    raw = sqlite3.open(path, mode: OpenMode.readOnly);
    return {for (final t in tables) t: _rows(raw, t)};
  } catch (_) {
    return null;
  } finally {
    raw?.close();
  }
}

List<Map<String, Object?>> _rows(Database raw, String table) {
  try {
    return raw.select('SELECT * FROM "$table"').toList();
  } on SqliteException {
    return const [];
  }
}
