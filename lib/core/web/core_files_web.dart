import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:web/web.dart' as web;

/// Makes the app's files in the browser the files of the core that served it
/// (`HiddifyCli grpcweb --web-root`, its /_core/fs): a browser has none, and the paths the app
/// gives the core (parse, start) must name what it wrote. dart:io's File and Directory go there
/// through [IOOverrides]; the profile code stays as it is on the other platforms.
void useCoreFiles() => IOOverrides.global = _CoreFilesOverrides();

final class _CoreFilesOverrides extends IOOverrides {
  @override
  File createFile(String path) => _CoreFile(path);

  @override
  Directory createDirectory(String path) => _CoreDirectory(path);

  @override
  Directory getCurrentDirectory() => _CoreDirectory('.');

  @override
  Future<FileSystemEntityType> fseGetType(String path, bool followLinks) async => _type(path);

  @override
  FileSystemEntityType fseGetTypeSync(String path, bool followLinks) => _type(path);
}

// ------------------------------------------------------------------------ the core's /_core/fs

/// One synchronous request: the app's file calls are synchronous too (existsSync…), and the
/// files are a profile's few kilobytes. The body comes back as bytes (x-user-defined).
({int status, Uint8List body}) _ask(String method, Map<String, String> query, [Uint8List? body]) {
  final xhr = web.XMLHttpRequest()
    ..open(method, Uri(path: '/_core/fs', queryParameters: query).toString(), false)
    ..overrideMimeType('text/plain; charset=x-user-defined');
  if (body != null) {
    xhr.send(body.toJS);
  } else {
    xhr.send();
  }
  final text = xhr.responseText;
  final bytes = Uint8List(text.length);
  for (var i = 0; i < text.length; i++) {
    bytes[i] = text.codeUnitAt(i) & 0xff;
  }
  return (status: xhr.status, body: bytes);
}

Uint8List _ok(String op, String path, ({int status, Uint8List body}) res) {
  if (res.status >= 200 && res.status < 300) return res.body;
  final message = utf8.decode(res.body, allowMalformed: true).trim();
  if (res.status == 404) throw PathNotFoundException(path, OSError(message, 2), 'Cannot $op');
  throw FileSystemException('Cannot $op: $message', path, OSError(message, res.status));
}

Map<String, Object?> _stat(String path) =>
    jsonDecode(utf8.decode(_ok('stat', path, _ask('GET', {'op': 'stat', 'path': path})))) as Map<String, Object?>;

FileSystemEntityType _type(String path) => switch (_stat(path)['type']) {
  'file' => FileSystemEntityType.file,
  'directory' => FileSystemEntityType.directory,
  _ => FileSystemEntityType.notFound,
};

void _post(String op, String path, [Map<String, String> more = const {}, Uint8List? body]) =>
    _ok(op, path, _ask('POST', {'op': op, 'path': path, ...more}, body));

// ------------------------------------------------------------------------------------ File

class _CoreFile implements File {
  _CoreFile(this.path);

  @override
  final String path;

  @override
  File get absolute => this;

  @override
  bool get isAbsolute => p.posix.isAbsolute(path);

  @override
  Directory get parent => _CoreDirectory(p.posix.dirname(path));

  @override
  Uri get uri => Uri.file(path, windows: false);

  @override
  bool existsSync() => _type(path) == FileSystemEntityType.file;

  @override
  Future<bool> exists() async => existsSync();

  @override
  void createSync({bool recursive = false, bool exclusive = false}) {
    if (existsSync()) {
      if (exclusive) throw FileSystemException('Cannot create file: it exists', path);
      return;
    }
    _post('write', path, const {}, Uint8List(0));
  }

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) async {
    createSync(recursive: recursive, exclusive: exclusive);
    return this;
  }

  @override
  Uint8List readAsBytesSync() => _ok('read', path, _ask('GET', {'op': 'read', 'path': path}));

  @override
  Future<Uint8List> readAsBytes() async => readAsBytesSync();

  @override
  String readAsStringSync({Encoding encoding = utf8}) => encoding.decode(readAsBytesSync());

  @override
  Future<String> readAsString({Encoding encoding = utf8}) async => readAsStringSync(encoding: encoding);

  @override
  List<String> readAsLinesSync({Encoding encoding = utf8}) =>
      const LineSplitter().convert(readAsStringSync(encoding: encoding));

  @override
  Future<List<String>> readAsLines({Encoding encoding = utf8}) async => readAsLinesSync(encoding: encoding);

  @override
  void writeAsBytesSync(List<int> bytes, {FileMode mode = FileMode.write, bool flush = false}) {
    final append = mode == FileMode.append || mode == FileMode.writeOnlyAppend;
    _post('write', path, {if (append) 'append': '1'}, Uint8List.fromList(bytes));
  }

  @override
  Future<File> writeAsBytes(List<int> bytes, {FileMode mode = FileMode.write, bool flush = false}) async {
    writeAsBytesSync(bytes, mode: mode, flush: flush);
    return this;
  }

  @override
  void writeAsStringSync(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) => writeAsBytesSync(encoding.encode(contents), mode: mode, flush: flush);

  @override
  Future<File> writeAsString(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) async {
    writeAsStringSync(contents, mode: mode, encoding: encoding, flush: flush);
    return this;
  }

  @override
  void deleteSync({bool recursive = false}) => _post('delete', path);

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    deleteSync(recursive: recursive);
    return this;
  }

  @override
  File renameSync(String newPath) {
    _post('rename', path, {'to': newPath});
    return _CoreFile(newPath);
  }

  @override
  Future<File> rename(String newPath) async => renameSync(newPath);

  @override
  File copySync(String newPath) => _CoreFile(newPath)..writeAsBytesSync(readAsBytesSync());

  @override
  Future<File> copy(String newPath) async => copySync(newPath);

  @override
  int lengthSync() => switch (_stat(path)) {
    {'type': 'file', 'size': final int size} => size,
    _ => throw PathNotFoundException(path, const OSError('No such file', 2), 'Cannot get length'),
  };

  @override
  Future<int> length() async => lengthSync();

  @override
  DateTime lastModifiedSync() => switch (_stat(path)) {
    {'modified': final int ms} => DateTime.fromMillisecondsSinceEpoch(ms),
    _ => throw PathNotFoundException(path, const OSError('No such file', 2), 'Cannot get modification time'),
  };

  @override
  Future<DateTime> lastModified() async => lastModifiedSync();

  @override
  String toString() => "File: '$path'";

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError("File.${invocation.memberName} in the browser (its files are the core's)");
}

// ------------------------------------------------------------------------------- Directory

class _CoreDirectory implements Directory {
  _CoreDirectory(this.path);

  @override
  final String path;

  @override
  Directory get absolute => this;

  @override
  bool get isAbsolute => p.posix.isAbsolute(path);

  @override
  Directory get parent => _CoreDirectory(p.posix.dirname(path));

  @override
  Uri get uri => Uri.directory(path, windows: false);

  @override
  bool existsSync() => _type(path) == FileSystemEntityType.directory;

  @override
  Future<bool> exists() async => existsSync();

  @override
  void createSync({bool recursive = false}) => _post('mkdir', path);

  @override
  Future<Directory> create({bool recursive = false}) async {
    createSync(recursive: recursive);
    return this;
  }

  @override
  Directory createTempSync([String? prefix]) {
    final name = '${prefix ?? 'tmp'}${Random().nextInt(1 << 31).toRadixString(36)}';
    return _CoreDirectory(p.posix.join(path, name))..createSync();
  }

  @override
  Future<Directory> createTemp([String? prefix]) async => createTempSync(prefix);

  @override
  void deleteSync({bool recursive = false}) => _post('delete', path, {if (recursive) 'recursive': '1'});

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    deleteSync(recursive: recursive);
    return this;
  }

  @override
  Directory renameSync(String newPath) {
    _post('rename', path, {'to': newPath});
    return _CoreDirectory(newPath);
  }

  @override
  Future<Directory> rename(String newPath) async => renameSync(newPath);

  @override
  List<FileSystemEntity> listSync({bool recursive = false, bool followLinks = true}) {
    final query = {'op': 'list', 'path': path, if (recursive) 'recursive': '1'};
    final list = jsonDecode(utf8.decode(_ok('list', path, _ask('GET', query)))) as List<Object?>? ?? const [];
    return [
      for (final e in list.cast<Map<String, Object?>>())
        if (e['type'] == 'directory') _CoreDirectory(e['path']! as String) else _CoreFile(e['path']! as String),
    ];
  }

  @override
  Stream<FileSystemEntity> list({bool recursive = false, bool followLinks = true}) =>
      Stream.fromIterable(listSync(recursive: recursive, followLinks: followLinks));

  @override
  String toString() => "Directory: '$path'";

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError("Directory.${invocation.memberName} in the browser (its files are the core's)");
}
