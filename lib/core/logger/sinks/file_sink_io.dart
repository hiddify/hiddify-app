import 'dart:async';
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

/// The lines of [writeLogLineLater] that wait to be written.
final _later = <String>[];
var _leftOut = 0;
Timer? _laterTimer;
Future<void>? _writing;

/// How long the lines of [writeLogLineLater] wait, and how many of them do; more are counted only.
const _laterDelay = Duration(milliseconds: 500);
const _maxLater = 200;

/// Written straight through, no batching.
///
/// For the app's own errors: they are rare, so a syscall each is cheap and nothing can be sitting
/// in memory when the crash that follows takes the app down.
void writeLogLine(String line) {
  final path = _path;
  if (path == null) return;

  try {
    // what waits happened before it
    final bytes = utf8.encode('${_takeLater()}$line\n');
    final file = File(path);
    if (_size + bytes.length > _maxSize && _writing == null) _cut(file);
    file.writeAsBytesSync(bytes, mode: FileMode.append);
    _size += bytes.length;
  } catch (_) {
    // A log file that cannot be written must never take the app down.
  }
}

/// Written in the background, with the lines that come within [_laterDelay].
///
/// For the core's errors, which come by the dozen each second when the internet is gone. Opening, writing
/// and closing a file takes about 10 ms on a Windows PC with an antivirus: written one by one, the
/// lines left the UI no time at all, and the whole app was frozen for as long as the outage lasted
/// (#3145). The core has them all in its own log.
void writeLogLineLater(String line) {
  if (_path == null) return;
  if (_later.length >= _maxLater) {
    _leftOut++;
  } else {
    _later.add(line);
  }
  _laterTimer ??= Timer(_laterDelay, _writeLater);
}

/// The lines that wait, as text; they wait no more.
String _takeLater() {
  if (_later.isEmpty) return '';
  final text = StringBuffer();
  for (final line in _later) {
    text.writeln(line);
  }
  if (_leftOut > 0) text.writeln('... and $_leftOut more lines of the core, see its own log');
  _later.clear();
  _leftOut = 0;
  return text.toString();
}

Future<void> _writeLater() async {
  final path = _path;
  final text = _takeLater();
  if (path != null && text.isNotEmpty) {
    try {
      final bytes = utf8.encode(text);
      final file = File(path);
      if (_size + bytes.length > _maxSize) _cut(file);
      _size += bytes.length;
      await (_writing = file.writeAsBytes(bytes, mode: FileMode.append));
    } catch (_) {
      // as in writeLogLine
    } finally {
      _writing = null;
    }
  }
  // only now: one write at a time, however slow the disk
  _laterTimer = _later.isEmpty ? null : Timer(_laterDelay, _writeLater);
}

Future<void> closeLogFile() async {
  _laterTimer?.cancel();
  try {
    await _writing;
  } catch (_) {
    // as in writeLogLine
  }
  final path = _path;
  final text = _takeLater();
  _laterTimer = null;
  _path = null;
  if (path == null || text.isEmpty) return;
  try {
    File(path).writeAsStringSync(text, mode: FileMode.append);
  } catch (_) {
    // as in writeLogLine
  }
}

/// Writes [lines] to [path] in one go, replacing whatever was there. Used by
/// the logs page to export the in-memory history, which is a different file.
Future<void> writeLinesToFile(String path, Iterable<String> lines) async {
  await File(path).writeAsString(lines.join('\n'));
}
