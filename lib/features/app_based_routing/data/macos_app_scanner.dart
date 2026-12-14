import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:image/image.dart' as img;

/// The macOS version of [DesktopAppScanner].
///
/// - Apps are bundles (`Google Chrome.app`) in the Applications folders, keyed by their bundle id
///   (`bundle:com.google.chrome`), which stays the same across updates and moves. The bundle folder is the
///   app's root, so its helpers (`Google Chrome Helper (Renderer)`, deep inside the bundle) count as the app.
/// - Mac App Store apps (a `_MASReceipt` in the bundle) are marked [DesktopAppSource.store], other apps in the
///   Applications folders [DesktopAppSource.startMenu] (what Launchpad shows).
/// - Command-line tools come from the usual PATH folders (`/etc/paths`, Homebrew, `~/.local/bin`, …).
///   A Homebrew formula is keyed `brew:<name>` with its Cellar folder as root, so updates keep its key.
///   Scripts (`#!`) are left out: their traffic comes from the interpreter (node, python), never the script.
/// - Programs from macOS itself (`/System`, `/usr`, `/bin`, `/sbin`, `/Library/Apple`) are hidden, unless
///   they belong to a listed app (Safari runs from `/System/Volumes/Preboot/Cryptexes/...`).
class MacosAppScanner implements DesktopAppScanner {
  @override
  Future<List<DesktopApp>> scan() => Isolate.run(_scanMacos);

  @override
  Future<Map<String, bool>> runningPrograms() => Isolate.run(_listRunning);

  @override
  Future<Uint8List?> icon(String iconSource, {int size = 48}) => Isolate.run(() => _iconPng(iconSource, size));

  @override
  Future<Map<String, Uint8List>> icons(Iterable<String> iconSources, {int size = 48}) {
    final sources = iconSources.toSet().toList();
    return Isolate.run(() => {for (final s in sources) s: ?_iconPng(s, size)});
  }

  @override
  Future<DesktopApp?> fromFile(String path) => Isolate.run(() => _fromFileMacos(path));
}

// ---------------------------------------------------------------------------------------------------
// paths
// ---------------------------------------------------------------------------------------------------

final _libc = DynamicLibrary.process();

/// The real home folder. `HOME` is the app's container in a sandboxed build, so ask the user database.
final String _home = () {
  final getuid = _libc.lookupFunction<Uint32 Function(), int Function()>('getuid');
  final getpwuid = _libc.lookupFunction<Pointer<Void> Function(Uint32), Pointer<Void> Function(int)>('getpwuid');
  final pw = getpwuid(getuid());
  if (pw == nullptr) return Platform.environment['HOME'] ?? '/';
  // struct passwd: pw_name, pw_passwd, pw_uid, pw_gid, pw_change, pw_class, pw_gecos, pw_dir
  return (pw.cast<Uint8>() + 48).cast<Pointer<Utf8>>().value.toDartString();
}();

/// Folders that hold unrelated programs: never an app's own folder.
final _sharedFolders = {
  '/',
  '/applications',
  '/library',
  '/library/application support',
  '/opt',
  '/opt/homebrew',
  '/opt/homebrew/bin',
  '/opt/homebrew/sbin',
  '/opt/homebrew/lib',
  '/opt/local',
  '/opt/local/bin',
  '/usr/local',
  '/usr/local/bin',
  '/usr/local/sbin',
  '/usr/local/lib',
  '/users',
  // macOS's own program folders: a program picked from one is just itself
  '/bin',
  '/sbin',
  '/usr/bin',
  '/usr/sbin',
  '/usr/libexec',
  '/tmp',
  '/private/tmp',
  for (final sub in [
    '',
    '/bin',
    '/.local',
    '/.local/bin',
    '/.local/share',
    '/applications',
    '/library',
    '/library/application support',
    '/desktop',
    '/downloads',
    '/documents',
  ])
    '${_home.toLowerCase()}$sub',
};

/// Folder names that only sort files inside an app and never name it: bin, version numbers, hashes.
/// Skipping them keeps an app's key the same across updates.
final _innerFolder = RegExp(
  r'^(bin|sbin|libexec|lib|tools|cmd|current|dist|release|contents|macos|resources|versions?|platform|x64|arm64)$'
  r'|^v?\d+(\.\d+)+([-_+].*)?$|^[0-9a-f]{8,}$',
  caseSensitive: false,
);

/// Parts of macOS. Their programs are hidden unless they belong to a listed app.
bool _isSystem(String path) {
  final p = path.toLowerCase();
  return p.startsWith('/system/') ||
      (p.startsWith('/usr/') && !p.startsWith('/usr/local/')) ||
      p.startsWith('/bin/') ||
      p.startsWith('/sbin/') ||
      p.startsWith('/library/apple/') ||
      p.startsWith('/private/var/');
}

bool _isShared(String dir) => _sharedFolders.contains(dir.toLowerCase());

String _lastSegment(String path) => path.substring(path.lastIndexOf('/') + 1);

String _parent(String path) {
  final i = path.lastIndexOf('/');
  return i <= 0 ? '/' : path.substring(0, i);
}

/// The app's own folder: walk up from the program's folder past bin / version folders, but never into a
/// shared folder. Null when the program sits right in a shared folder.
String? _appRoot(String exePath) {
  var dir = _parent(exePath);
  if (_isShared(dir)) return null;
  while (_innerFolder.hasMatch(_lastSegment(dir)) && !_isShared(_parent(dir))) {
    dir = _parent(dir);
  }
  return dir;
}

/// The outermost bundle a path is in (`/Applications/Google Chrome.app` for its helpers), or null.
String? _bundleOf(String path) {
  final i = path.toLowerCase().indexOf('.app/');
  return i < 0 ? null : path.substring(0, i + 4);
}

final _homebrew = RegExp('^(/opt/homebrew|/usr/local)/(Cellar|Caskroom)/([^/]+)', caseSensitive: false);

// ---------------------------------------------------------------------------------------------------
// collecting
// ---------------------------------------------------------------------------------------------------

/// One app being collected: everything known about it before the final merge.
class _Draft {
  _Draft(this.key, {String? root, this.name}) {
    if (root != null) roots.add(root);
  }

  final String key;
  final roots = <String>{};
  String? name;
  final sources = <DesktopAppSource>{};
  final exePaths = <String>{};
  String? iconSource;

  bool get isBundle => key.startsWith('bundle:') || iconSource?.toLowerCase().endsWith('.app') == true;
}

class _Collector {
  final drafts = <String, _Draft>{};

  /// Bundle path (lower case) -> its draft, so each bundle's Info.plist is read once.
  final _bundles = <String, _Draft?>{};

  /// The draft of the bundle at [path]; null for a background-only bundle, or when [create] is false and the
  /// bundle isn't listed yet.
  _Draft? bundle(String path, {bool create = true}) {
    final low = path.toLowerCase();
    if (_bundles.containsKey(low)) return _bundles[low];
    final info = _bundleInfo(path);
    final key = info.id != null ? 'bundle:${info.id!.toLowerCase()}' : 'folder:$low';
    if (!create && !drafts.containsKey(key)) return null;
    // an agent with no window (a menu-less updater) is part of its app, not an app of its own
    if (info.backgroundOnly && !drafts.containsKey(key)) return _bundles[low] = null;
    // Safari's /Applications copy is a link to the bundle it really runs from: both are its roots, and the icon
    // is drawn from the real one, or it gets an alias arrow
    final real = FileSystemEntity.isLinkSync(path) ? Link(path).resolveSymbolicLinksSync() : path;
    final draft = drafts.putIfAbsent(key, () => _Draft(key, name: info.name))
      ..roots.addAll({path, real})
      ..iconSource ??= real;
    if (info.exe != null) draft.exePaths.add(info.exe!);
    return _bundles[low] = draft;
  }

  /// The draft a program belongs to: its bundle, its Homebrew formula, its own folder, or just itself.
  _Draft? forExe(String exePath, {bool create = true}) {
    final bundlePath = _bundleOf(exePath);
    if (bundlePath != null) return bundle(bundlePath, create: create);
    if (!create) return null;
    final brew = _homebrew.firstMatch(exePath);
    if (brew != null) {
      final key = 'brew:${brew[3]!.toLowerCase()}';
      return drafts.putIfAbsent(key, () => _Draft(key, root: brew[0], name: brew[3]));
    }
    final root = _appRoot(exePath);
    // a folder of unrelated tools (~/.cargo/bin, ~/.bun/bin): each program is its own app
    if (root != null && !_lastSegment(root).startsWith('.')) {
      final key = 'folder:${root.toLowerCase()}';
      return drafts.putIfAbsent(key, () => _Draft(key, root: root, name: _folderName(root)));
    }
    final key = 'exe:${exePath.toLowerCase()}';
    return drafts.putIfAbsent(key, () => _Draft(key, name: _lastSegment(exePath)));
  }
}

/// The folder's name without its version tail and extension (protoc-28.3 -> protoc, Python.framework -> Python).
String _folderName(String root) => _lastSegment(
  root,
).replaceAll(RegExp(r'\.(app|framework)$', caseSensitive: false), '').replaceAll(RegExp(r'[-_ ]v?\d+(\.\d+)+.*$'), '');

List<DesktopApp> _scanMacos() => _pool(() {
  final c = _Collector();
  _collectBundles(c);
  _collectPath(c);
  for (final path in _listRunning().keys) {
    final draft = c.forExe(path, create: !_isSystem(path));
    draft?.sources.add(DesktopAppSource.running);
    draft?.exePaths.add(path);
  }
  return _merge(c.drafts.values.toList());
});

DesktopApp? _fromFileMacos(String path) => _pool(() {
  final c = _Collector();
  final _Draft? draft;
  if (path.toLowerCase().endsWith('.app')) {
    draft = Directory(path).existsSync() ? c.bundle(path) : null;
    // the whole app, as Browse brings on Windows: its helpers and services are bundles inside it
    draft?.exePaths.addAll(_nestedPrograms(path));
  } else {
    final String exe;
    try {
      exe = File(path).resolveSymbolicLinksSync(); // Homebrew links to its Cellar, as in the scan
    } catch (_) {
      return null;
    }
    draft = _isBinary(exe) ? (c.forExe(exe)?..exePaths.add(exe)) : null;
  }
  draft?.sources.add(DesktopAppSource.picked);
  return draft == null ? null : _merge(c.drafts.values.toList()).firstOrNull;
});

/// The programs of the bundles inside an app (helpers, XPC services, login items), nearest first, a few levels deep
/// and at most [limit]. A nested bundle isn't searched in turn.
List<String> _nestedPrograms(String app, {int depth = 8, int limit = 60}) {
  final found = <String>[];
  var level = [Directory('$app/Contents')];
  for (var d = 0; d <= depth && level.isNotEmpty && found.length < limit; d++) {
    final next = <Directory>[];
    for (final dir in level) {
      final List<FileSystemEntity> entries;
      try {
        entries = dir.listSync(followLinks: false)..sort((a, b) => a.path.compareTo(b.path));
      } on FileSystemException {
        continue;
      }
      // a framework keeps its old versions after an update: only the one Versions/Current points to runs
      String? current;
      if (_lastSegment(dir.path) == 'Versions') {
        try {
          current = _lastSegment(Link('${dir.path}/Current').targetSync());
        } on FileSystemException {
          current = null;
        }
      }
      for (final e in entries.whereType<Directory>()) {
        if (current != null && _lastSegment(e.path) != current) continue;
        final low = e.path.toLowerCase();
        if (!low.endsWith('.app') && !low.endsWith('.xpc')) {
          next.add(e);
        } else if (found.length < limit) {
          final exe = _bundleInfo(e.path).exe;
          if (exe != null && File(exe).existsSync()) found.add(exe);
        }
      }
    }
    level = next;
  }
  return found;
}

/// App bundles in the Applications folders, and one folder deeper (`/Applications/Utilities`, a vendor's
/// folder of apps).
void _collectBundles(_Collector c) {
  for (final dir in ['/Applications', '/System/Applications', '$_home/Applications']) {
    for (final entry in _list(dir)) {
      final bundles = entry.path.toLowerCase().endsWith('.app')
          ? [entry.path]
          : [
              for (final inner in _list(entry.path))
                if (inner.path.toLowerCase().endsWith('.app')) inner.path,
            ];
      // a dot name hides the bundle from Finder and Launchpad (a driver's installer helper)
      for (final path in bundles.where((p) => !_lastSegment(p).startsWith('.'))) {
        final draft = c.bundle(path);
        if (draft == null) continue;
        final store = File('$path/Contents/_MASReceipt/receipt').existsSync();
        draft.sources.add(store ? DesktopAppSource.store : DesktopAppSource.startMenu);
      }
    }
  }
}

List<Directory> _list(String dir) {
  try {
    return Directory(dir).listSync().whereType<Directory>().toList();
  } catch (_) {
    return const [];
  }
}

/// Command-line tools in the PATH folders a terminal gets: `/etc/paths`, `/etc/paths.d`, Homebrew and the
/// usual per-user tool folders. macOS's own folders (/usr/bin, …) are skipped like the rest of macOS.
void _collectPath(_Collector c) {
  final dirs = <String>{
    '/opt/homebrew/bin',
    '/opt/homebrew/sbin',
    '/usr/local/bin',
    '/opt/local/bin',
    for (final sub in ['.local/bin', 'bin', '.cargo/bin', 'go/bin', '.bun/bin', '.deno/bin']) '$_home/$sub',
  };
  for (final file in [File('/etc/paths'), ..._files('/etc/paths.d')]) {
    try {
      dirs.addAll(file.readAsLinesSync().map((l) => l.trim()).where((l) => l.startsWith('/')));
    } catch (_) {}
  }
  for (final dir in dirs) {
    if (_isSystem('$dir/')) continue;
    for (final file in _files(dir)) {
      final String exe;
      try {
        exe = file.resolveSymbolicLinksSync(); // Homebrew links to its Cellar
      } catch (_) {
        continue;
      }
      if (_isSystem(exe) || !_isBinary(exe) || !_brewRequested(exe)) continue;
      c.forExe(exe)
        ?..sources.add(DesktopAppSource.path)
        ..exePaths.add(exe);
    }
  }
}

/// False for a Homebrew formula installed only as another's dependency (brotli, xz): libraries the user never
/// asked for. Such a formula still shows up when its program runs.
bool _brewRequested(String exe) {
  final brew = _homebrew.firstMatch(exe);
  if (brew == null || brew[2]!.toLowerCase() != 'cellar') return true;
  final version = exe.substring(brew[0]!.length + 1).split('/').first;
  try {
    final receipt = jsonDecode(File('${brew[0]}/$version/INSTALL_RECEIPT.json').readAsStringSync());
    return receipt is! Map || receipt['installed_on_request'] != false;
  } catch (_) {
    return true;
  }
}

Iterable<File> _files(String dir) {
  try {
    return Directory(dir).listSync().whereType<File>();
  } catch (_) {
    return const [];
  }
}

/// An executable file that isn't a script.
bool _isBinary(String path) {
  final file = File(path);
  final stat = file.statSync();
  if (stat.type != FileSystemEntityType.file || stat.mode & 0x49 == 0) return false;
  try {
    final head = file.openSync();
    final bytes = head.readSync(2);
    head.closeSync();
    return !(bytes.length == 2 && bytes[0] == 0x23 && bytes[1] == 0x21); // #!
  } catch (_) {
    return false;
  }
}

/// Joins drafts whose folders nest (a formula's helper folder into the formula), then installs with the same
/// name (Claude Code's CLI + Claude.app, Python.framework + the python formula).
List<DesktopApp> _merge(List<_Draft> drafts) {
  int depth(_Draft d) => d.isBundle || d.roots.isEmpty ? 1 << 20 : d.roots.first.length;
  drafts.sort((a, b) => depth(a).compareTo(depth(b)));
  final kept = <_Draft>[];
  for (final d in drafts) {
    final parent = d.isBundle || d.roots.isEmpty
        ? null
        : kept
              .where(
                (k) =>
                    !k.isBundle &&
                    k.roots.isNotEmpty &&
                    d.roots.first.toLowerCase().startsWith('${k.roots.first.toLowerCase()}/'),
              )
              .firstOrNull;
    if (parent == null) {
      kept.add(d);
      continue;
    }
    parent.sources.addAll(d.sources);
    parent.exePaths.addAll(d.exePaths);
  }
  int rank(_Draft d) => d.sources.contains(DesktopAppSource.store)
      ? 0
      : d.sources.contains(DesktopAppSource.startMenu)
      ? 1
      : d.isBundle
      ? 2
      : d.roots.isNotEmpty
      ? 3
      : 4;
  final groups = <String, List<_Draft>>{};
  for (final d in kept) {
    groups.putIfAbsent((d.name ?? d.key).toLowerCase(), () => []).add(d);
  }
  return [
    for (final g in groups.values)
      () {
        // on a tie, a properly cased name ("Python") beats a folder's lower-case one ("python")
        int lower(_Draft d) => d.name == d.name?.toLowerCase() ? 1 : 0;
        g.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : lower(a) - lower(b));
        return DesktopApp(
          keys: [for (final d in g) d.key],
          name: g.first.name ?? g.first.key,
          roots: {for (final d in g) ...d.roots},
          exePaths: {for (final d in g) ...d.exePaths},
          matchNames: const {},
          sources: {for (final d in g) ...d.sources},
          iconSource: g.map((d) => d.iconSource).nonNulls.firstOrNull ?? g.first.exePaths.firstOrNull,
        );
      }(),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

// ---------------------------------------------------------------------------------------------------
// Objective-C (Info.plist, display names, icons)
// ---------------------------------------------------------------------------------------------------

typedef _Id = Pointer<Void>;

final _objc = DynamicLibrary.open('/usr/lib/libobjc.A.dylib');
final _appKit = DynamicLibrary.open('/System/Library/Frameworks/AppKit.framework/AppKit');
final _cg = DynamicLibrary.open('/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics');

final _getClass = _objc.lookupFunction<_Id Function(Pointer<Utf8>), _Id Function(Pointer<Utf8>)>('objc_getClass');
final _registerSel = _objc.lookupFunction<_Id Function(Pointer<Utf8>), _Id Function(Pointer<Utf8>)>('sel_registerName');
final _poolPush = _objc.lookupFunction<_Id Function(), _Id Function()>('objc_autoreleasePoolPush');
final _poolPop = _objc.lookupFunction<Void Function(_Id), void Function(_Id)>('objc_autoreleasePoolPop');

// objc_msgSend, cast to each call shape used here
final _msgSend = _objc.lookup<NativeFunction<Void Function()>>('objc_msgSend');
final _send0 = _msgSend.cast<NativeFunction<_Id Function(_Id, _Id)>>().asFunction<_Id Function(_Id, _Id)>();
final _send1 = _msgSend.cast<NativeFunction<_Id Function(_Id, _Id, _Id)>>().asFunction<_Id Function(_Id, _Id, _Id)>();
final _send3 = _msgSend
    .cast<NativeFunction<_Id Function(_Id, _Id, _Id, _Id, _Id)>>()
    .asFunction<_Id Function(_Id, _Id, _Id, _Id, _Id)>();
final _sendBool = _msgSend.cast<NativeFunction<Int8 Function(_Id, _Id)>>().asFunction<int Function(_Id, _Id)>();
final _sendBool1 = _msgSend
    .cast<NativeFunction<Int8 Function(_Id, _Id, _Id)>>()
    .asFunction<int Function(_Id, _Id, _Id)>();

final _classes = <String, _Id>{};
final _selectors = <String, _Id>{};

_Id _class(String name) => _classes[name] ??= using((a) {
  _appKit.handle; // loads AppKit and Foundation, so their classes exist
  return _getClass(name.toNativeUtf8(allocator: a));
});

_Id _sel(String name) => _selectors[name] ??= using((a) => _registerSel(name.toNativeUtf8(allocator: a)));

/// Runs [f] in an autorelease pool: this isolate's thread has none, so autoreleased objects would leak.
T _pool<T>(T Function() f) {
  final pool = _poolPush();
  try {
    return f();
  } finally {
    _poolPop(pool);
  }
}

_Id _nsString(String s) =>
    using((a) => _send1(_class('NSString'), _sel('stringWithUTF8String:'), s.toNativeUtf8(allocator: a).cast()));

bool _isKind(_Id obj, String className) =>
    obj != nullptr && _sendBool1(obj, _sel('isKindOfClass:'), _class(className)) != 0;

String? _dartString(_Id obj) {
  if (!_isKind(obj, 'NSString')) return null;
  final utf8 = _send0(obj, _sel('UTF8String'));
  return utf8 == nullptr ? null : utf8.cast<Utf8>().toDartString();
}

/// What the bundle's Info.plist says, and the name Finder shows (in the user's language).
({String? id, String? exe, bool backgroundOnly, String? name}) _bundleInfo(String path) => _pool(() {
  // a Mac app keeps it in Contents; an iPhone app on Apple silicon in its wrapped bundle
  var info = nullptr.cast<Void>();
  for (final plist in ['$path/Contents/Info.plist', '$path/WrappedBundle/Info.plist']) {
    info = _send1(_class('NSDictionary'), _sel('dictionaryWithContentsOfFile:'), _nsString(plist));
    if (info != nullptr) break;
  }
  _Id value(String key) => info == nullptr ? nullptr : _send1(info, _sel('objectForKey:'), _nsString(key));
  bool flag(String key) {
    final v = value(key);
    return (_isKind(v, 'NSNumber') || _isKind(v, 'NSString')) && _sendBool(v, _sel('boolValue')) != 0;
  }

  final exe = _dartString(value('CFBundleExecutable'));
  final fileManager = _send0(_class('NSFileManager'), _sel('defaultManager'));
  final name = _dartString(_send1(fileManager, _sel('displayNameAtPath:'), _nsString(path)));
  return (
    id: _dartString(value('CFBundleIdentifier')),
    exe: exe == null
        ? null
        : File('$path/Contents/MacOS/$exe').existsSync()
        ? '$path/Contents/MacOS/$exe'
        : '$path/WrappedBundle/$exe',
    backgroundOnly: flag('LSBackgroundOnly'),
    name: name?.replaceAll(RegExp(r'\.app$', caseSensitive: false), ''),
  );
});

// ---- icons ----

final class _CGRect extends Struct {
  @Double()
  external double x;
  @Double()
  external double y;
  @Double()
  external double width;
  @Double()
  external double height;
}

final _colorSpaceCreate = _cg.lookupFunction<_Id Function(), _Id Function()>('CGColorSpaceCreateDeviceRGB');
final _colorSpaceRelease = _cg.lookupFunction<Void Function(_Id), void Function(_Id)>('CGColorSpaceRelease');
final _bitmapContextCreate = _cg
    .lookupFunction<
      _Id Function(_Id, Size, Size, Size, Size, _Id, Uint32),
      _Id Function(_Id, int, int, int, int, _Id, int)
    >('CGBitmapContextCreate');
final _contextRelease = _cg.lookupFunction<Void Function(_Id), void Function(_Id)>('CGContextRelease');
final _setInterpolation = _cg.lookupFunction<Void Function(_Id, Int32), void Function(_Id, int)>(
  'CGContextSetInterpolationQuality',
);
final _drawImage = _cg.lookupFunction<Void Function(_Id, _CGRect, _Id), void Function(_Id, _CGRect, _Id)>(
  'CGContextDrawImage',
);

/// The icon Finder shows for [path] (an app bundle or a program), as PNG.
Uint8List? _iconPng(String path, int size) => _pool(
  () => using((a) {
    final workspace = _send0(_class('NSWorkspace'), _sel('sharedWorkspace'));
    final image = _send1(workspace, _sel('iconForFile:'), _nsString(path));
    if (image == nullptr) return null;
    final rect = a<_CGRect>()
      ..ref.width = size.toDouble()
      ..ref.height = size.toDouble();
    // the image's best representation for this size (an .icns holds several)
    final cgImage = _send3(image, _sel('CGImageForProposedRect:context:hints:'), rect.cast(), nullptr, nullptr);
    if (cgImage == nullptr) return null;
    final pixels = a<Uint8>(size * size * 4);
    final colorSpace = _colorSpaceCreate();
    const premultipliedLast = 1;
    final context = _bitmapContextCreate(pixels.cast(), size, size, 8, size * 4, colorSpace, premultipliedLast);
    _colorSpaceRelease(colorSpace);
    if (context == nullptr) return null;
    _setInterpolation(context, 3); // high
    _drawImage(context, rect.ref, cgImage);
    _contextRelease(context);
    // premultiplied RGBA -> straight RGBA for PNG
    final bytes = Uint8List(size * size * 4);
    for (var i = 0; i < bytes.length; i += 4) {
      final alpha = pixels[i + 3];
      int straight(int c) => alpha == 0 ? 0 : (c * 255 ~/ alpha).clamp(0, 255);
      bytes[i] = straight(pixels[i]);
      bytes[i + 1] = straight(pixels[i + 1]);
      bytes[i + 2] = straight(pixels[i + 2]);
      bytes[i + 3] = alpha;
    }
    return img.encodePng(img.Image.fromBytes(width: size, height: size, bytes: bytes.buffer, numChannels: 4));
  }),
);

// ---------------------------------------------------------------------------------------------------
// running programs and their network state (libproc)
// ---------------------------------------------------------------------------------------------------

final _listAllPids = _libc.lookupFunction<Int32 Function(_Id, Int32), int Function(_Id, int)>('proc_listallpids');
final _pidPath = _libc.lookupFunction<Int32 Function(Int32, _Id, Uint32), int Function(int, _Id, int)>('proc_pidpath');
final _pidInfo = _libc
    .lookupFunction<Int32 Function(Int32, Int32, Uint64, _Id, Int32), int Function(int, int, int, _Id, int)>(
      'proc_pidinfo',
    );
final _pidFdInfo = _libc
    .lookupFunction<Int32 Function(Int32, Int32, Int32, _Id, Int32), int Function(int, int, int, _Id, int)>(
      'proc_pidfdinfo',
    );

/// Every running program: path -> has a live TCP connection. Only the user's own programs can be checked
/// for connections; root daemons always read as offline.
Map<String, bool> _listRunning() => using((a) {
  const maxPids = 8192;
  final pids = a<Int32>(maxPids);
  final count = _listAllPids(pids.cast(), maxPids * 4);
  final path = a<Uint8>(4096);
  final socket = a<Uint8>(_socketInfoSize);
  final out = <String, bool>{};
  for (var i = 0; i < count && i < maxPids; i++) {
    final pid = pids[i];
    if (pid <= 0 || _pidPath(pid, path.cast(), 4096) <= 0) continue;
    final p = path.cast<Utf8>().toDartString();
    out[p] = (out[p] ?? false) || _hasLiveTcp(pid, socket);
  }
  return out;
});

// <sys/proc_info.h>, offsets measured on macOS 26 arm64 (stable since 10.x: libproc is a fixed ABI)
const _listFds = 1; // PROC_PIDLISTFDS
const _fdSocketInfo = 3; // PROC_PIDFDSOCKETINFO
const _fdTypeSocket = 2; // PROX_FDTYPE_SOCKET
const _kindTcp = 2; // SOCKINFO_TCP
const _tcpEstablished = 4; // TSI_S_ESTABLISHED
const _socketInfoSize = 792; // sizeof(struct socket_fdinfo)
const _kindOffset = 256; // psi.soi_kind
const _vflagOffset = 288; // psi.soi_proto.pri_tcp.tcpsi_ini.insi_vflag
const _remoteOffset = 296; // ... .insi_faddr
const _stateOffset = 344; // psi.soi_proto.pri_tcp.tcpsi_state

/// Whether [pid] has an established TCP connection to a non-loopback address.
bool _hasLiveTcp(int pid, Pointer<Uint8> socket) => using((a) {
  final size = _pidInfo(pid, _listFds, 0, nullptr, 0);
  if (size <= 0) return false;
  final fds = a<Uint8>(size + 256); // files may open between the two calls
  final got = _pidInfo(pid, _listFds, 0, fds.cast(), size + 256);
  // struct proc_fdinfo: int32 fd, uint32 type
  final rows = fds.cast<Int32>();
  for (var i = 0; i < got ~/ 8; i++) {
    if (rows[i * 2 + 1] != _fdTypeSocket) continue;
    if (_pidFdInfo(pid, rows[i * 2], _fdSocketInfo, socket.cast(), _socketInfoSize) < _socketInfoSize) continue;
    if ((socket + _kindOffset).cast<Int32>().value != _kindTcp) continue;
    if ((socket + _stateOffset).cast<Int32>().value != _tcpEstablished) continue;
    final remote = socket + _remoteOffset;
    final ipv4 = socket[_vflagOffset] & 1 != 0;
    // an IPv4 address sits in the last 4 bytes (in4in6_addr); IPv6 loopback is ::1
    final loopback = ipv4
        ? remote[12] == 127 || remote[12] == 0
        : List.generate(15, (j) => remote[j]).every((b) => b == 0) && remote[15] <= 1;
    if (!loopback) return true;
  }
  return false;
});
