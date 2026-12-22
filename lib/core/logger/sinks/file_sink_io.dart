import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

String? _path;
var _size = 0;

bool get isLogFileOpen => _path != null;

/// A file that would pass this size is cut to its newest [_keepSize] bytes.
const _maxSize = 1024 * 1024;
const _keepSize = 256 * 1024;

/// Opens by creating the file and proving it is writable, so a bad path is
/// known now rather than silently swallowed at the first error worth recording.
///
/// It spans runs, for the one a crash ended, and never grows past [_maxSize].
void openLogFile(String path) {
  try {
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('', mode: FileMode.append);
    _size = file.lengthSync();
    if (_size > _maxSize) _cut(file);
    _path = path;
  } catch (_) {
    _path = null;
  }
}

/// Keeps the newest part of [file], from a whole line.
void _cut(File file) {
  final bytes = file.readAsBytesSync();
  final start = bytes.length > _keepSize ? bytes.indexOf(0x0A, bytes.length - _keepSize) + 1 : 0;
  file.writeAsBytesSync(Uint8List.sublistView(bytes, start));
  _size = bytes.length - start;
}

/// Written straight through, no batching.
///
/// Only errors reach this file, and they are rare, so a syscall each is cheap
/// and nothing can be sitting in memory when the crash that follows takes the
/// app down.
void writeLogLine(String line) {
  final path = _path;
  if (path == null) return;

  try {
    final bytes = utf8.encode('$line\n');
    final file = File(path);
    if (_size + bytes.length > _maxSize) _cut(file);
    file.writeAsBytesSync(bytes, mode: FileMode.append);
    _size += bytes.length;
  } catch (_) {
    // A log file that cannot be written must never take the app down.
  }
}

Future<void> closeLogFile() async {
  _path = null;
}

/// Writes [lines] to [path] in one go, replacing whatever was there. Used by
/// the logs page to export the in-memory history, which is a different file.
Future<void> writeLinesToFile(String path, Iterable<String> lines) async {
  await File(path).writeAsString(lines.join('\n'));
}
