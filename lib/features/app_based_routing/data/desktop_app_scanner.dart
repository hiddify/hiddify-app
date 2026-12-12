import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:hiddify/features/app_based_routing/data/linux_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/data/macos_app_scanner.dart';
import 'package:image/image.dart' as img;
import 'package:win32/win32.dart';
import 'package:win32_registry/win32_registry.dart';
import 'package:xml/xml.dart';

/// Where an app was found. One app can come from several places.
enum DesktopAppSource { startMenu, store, path, running, picked }

/// One app on a desktop platform, as the app-based routing list shows it.
///
/// One app can live in several places: installs with the same name are one app (Claude Code's CLI and the
/// copy bundled with the Claude app). Each place is matched its own way:
/// - an own folder ([roots]), so helper programs inside it (nekoray's `nekobox_core.exe`) count too;
/// - a store app by its exe names ([matchNames]), because its folder name changes with every update;
/// - a loose exe in a shared folder by its exact path ([exePaths]).
class DesktopApp {
  const DesktopApp({
    required this.keys,
    required this.name,
    required this.roots,
    required this.exePaths,
    required this.matchNames,
    required this.sources,
    required this.iconSource,
  });

  /// Stable ids of every place, the main one first: `folder:<root>`, `store:<package family>` or
  /// `exe:<path>`, all lower case.
  final List<String> keys;
  final String name;
  final Set<String> roots;

  /// Every exe known for this app (all places).
  final Set<String> exePaths;

  /// Lower-case exe names matched wherever they run: the store apps' exes.
  final Set<String> matchNames;
  final Set<DesktopAppSource> sources;

  /// What [DesktopAppScanner.icon] draws: the app's main exe, or `shell:AppsFolder\<app id>` for a store
  /// app (its Start menu tile icon).
  final String? iconSource;

  String get key => keys.first;

  /// Whether a running program at [path] belongs to this app.
  bool owns(String path) {
    // paths ignore case on Windows only; Linux and macOS use '/'
    final sep = Platform.pathSeparator;
    String norm(String s) => Platform.isWindows ? s.toLowerCase() : s;
    final p = norm(path);
    if (roots.any((r) => p.startsWith('${norm(r)}$sep'))) return true;
    if (exePaths.any((e) => norm(e) == p)) return true;
    return matchNames.contains(p.substring(p.lastIndexOf(sep) + 1).toLowerCase());
  }

  @override
  String toString() => '$name $keys ${sources.map((s) => s.name).join('+')}';
}

/// Lists the apps installed on this computer and the programs running now.
abstract interface class DesktopAppScanner {
  /// All apps, merged from every source. Slow (about a second): call it once when the list opens.
  Future<List<DesktopApp>> scan();

  /// Running programs: full path -> true when it has a live TCP connection. Fast (about 10 ms): call it
  /// again while the list is open to keep the online marks fresh.
  Future<Map<String, bool>> runningPrograms();

  /// The app's icon as PNG, [size] pixels square; null when it has none. Load it lazily, per visible row.
  Future<Uint8List?> icon(String iconSource, {int size = 48});

  /// Every icon of [iconSources] at once, by source; much faster than one [icon] call each (one isolate).
  Future<Map<String, Uint8List>> icons(Iterable<String> iconSources, {int size = 48});

  /// The app of a file the user picked (Windows: an exe or a shortcut; macOS: an app bundle or a program;
  /// Linux: a program or an AppImage), grouped the way [scan] groups it; null when the file isn't a program.
  Future<DesktopApp?> fromFile(String path);

  static DesktopAppScanner? forPlatform() => Platform.isWindows
      ? WindowsAppScanner()
      : Platform.isLinux
      ? LinuxAppScanner()
      : Platform.isMacOS
      ? MacosAppScanner()
      : null;
}

class WindowsAppScanner implements DesktopAppScanner {
  @override
  Future<List<DesktopApp>> scan() => Isolate.run(_scanWindows);

  @override
  Future<Map<String, bool>> runningPrograms() => Isolate.run(_runningWindows);

  @override
  Future<Uint8List?> icon(String iconSource, {int size = 48}) => Isolate.run(() => _iconPng(iconSource, size));

  @override
  Future<Map<String, Uint8List>> icons(Iterable<String> iconSources, {int size = 48}) {
    final sources = iconSources.toSet().toList();
    return Isolate.run(() => {for (final s in sources) s: ?_iconPng(s, size)});
  }

  @override
  Future<DesktopApp?> fromFile(String path) => Isolate.run(() => _fromFileWindows(path));
}

// ---------------------------------------------------------------------------------------------------
// Windows
// ---------------------------------------------------------------------------------------------------

final _env = Platform.environment;
final _windowsDir = _env['SystemRoot']!.toLowerCase();

/// Folders that hold unrelated programs: never an app's own folder.
final _sharedFolders = {
  _env['SystemRoot'],
  _env['ProgramFiles'],
  _env['ProgramFiles(x86)'],
  _env['ProgramData'],
  _env['USERPROFILE'],
  '${_env['USERPROFILE']}\\Desktop',
  '${_env['USERPROFILE']}\\Downloads',
  '${_env['USERPROFILE']}\\Documents',
  _env['APPDATA'],
  _env['LOCALAPPDATA'],
  '${_env['LOCALAPPDATA']}\\Programs',
}.nonNulls.map((e) => e.toLowerCase()).toSet();

/// Folder names that only sort files inside an app and never name it: bin, x64, version numbers, hashes
/// and GUIDs (claude-code\2.1.330\9424831ad51c). Skipping them keeps an app's key the same across updates.
final _innerFolder = RegExp(
  '^(bin|bin32|bin64|x64|x86|amd64|arm64|win32|win64|app|application|cmd|usr|lib|libexec|tools|bundle|hosted|current|platform|resources|dist|release)\$'
  r'|^v?\d+(\.\d+)+([-_+].*)?$|^app-\d'
  r'|^[0-9a-f]{8,}$|^\{?[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\}?$',
  caseSensitive: false,
);

/// Background parts of Windows outside C:\Windows: Defender, the WebView2 runtime many apps share.
const _windowsHelperFolders = [
  r'\microsoft\windows defender\',
  r'\microsoft\edgewebview\',
  r'\common files\microsoft shared\',
];

final _shortcutNoise = RegExp('uninstall|remove|help|readme|website|documentation|release notes', caseSensitive: false);

bool _isShared(String dir) {
  final d = dir.toLowerCase();
  return _sharedFolders.contains(d) || d.startsWith(_windowsDir) || d.length <= 3;
}

String _lastSegment(String path) => path.substring(path.lastIndexOf('\\') + 1);

String _parent(String path) => path.substring(0, path.lastIndexOf('\\'));

/// The app's own folder: walk up from the exe's folder past bin / x64 / version folders, but never into a
/// shared folder. Null when the exe sits right in a shared folder.
String? _appRoot(String exePath) {
  var dir = _parent(exePath);
  if (_isShared(dir)) return null;
  while (_innerFolder.hasMatch(_lastSegment(dir)) && !_isShared(_parent(dir))) {
    dir = _parent(dir);
  }
  return dir;
}

/// One app being collected: everything known about it before the final merge.
class _Draft {
  _Draft(this.key, this.root);
  final String key;
  String? root;
  final names = <DesktopAppSource, List<String>>{};
  final exePaths = <String>{};
  final processNames = <String>{};

  /// Set by the source that knows the app best: the Start menu's target exe or the store app's tile.
  String? iconSource;

  void add(DesktopAppSource source, String? name, {String? exePath, Iterable<String> processNames = const []}) {
    final list = names.putIfAbsent(source, () => []);
    if (name != null && !list.contains(name)) list.add(name);
    if (exePath != null) {
      exePaths.add(exePath);
      this.processNames.add(_lastSegment(exePath).toLowerCase());
    }
    this.processNames.addAll(processNames.map((e) => e.toLowerCase()));
  }
}

class _Collector {
  final drafts = <String, _Draft>{};

  _Draft forExe(String exePath) {
    // an exe inside a store package folder (WindowsApps\Name_1.2.3.0_x64__publisher) belongs to that store app
    final store = RegExp(r'\\windowsapps\\([^\\_]+)_[^\\]*_([^\\_]+)\\', caseSensitive: false).firstMatch(exePath);
    if (store != null) {
      final draft = drafts['store:${store[1]!.toLowerCase()}_${store[2]!.toLowerCase()}'];
      if (draft != null) return draft;
    }
    final root = _appRoot(exePath);
    final key = root != null ? 'folder:${root.toLowerCase()}' : 'exe:${exePath.toLowerCase()}';
    return drafts.putIfAbsent(key, () => _Draft(key, root));
  }

  _Draft forStore(String family, String root) =>
      drafts.putIfAbsent('store:${family.toLowerCase()}', () => _Draft('store:${family.toLowerCase()}', root));
}

List<DesktopApp> _scanWindows() {
  CoInitializeEx(COINIT_APARTMENTTHREADED);
  final c = _Collector();
  _collectStartMenu(c);
  _collectStore(c);
  _collectPath(c);
  for (final path in _listRunning().keys) {
    final low = path.toLowerCase();
    if (low.startsWith(_windowsDir) || _windowsHelperFolders.any(low.contains)) continue;
    final draft = c.forExe(path);
    // a running program from a store package with no app in the list (Widgets runtime, Start feed) is part
    // of Windows, not something to pick
    if (low.contains(r'\windowsapps\') && !draft.key.startsWith('store:')) {
      if (draft.names.isEmpty) c.drafts.remove(draft.key);
      continue;
    }
    draft.add(DesktopAppSource.running, null, exePath: path);
  }
  return _merge(c.drafts.values.toList());
}

DesktopApp? _fromFileWindows(String path) {
  var exe = path;
  if (exe.toLowerCase().endsWith('.lnk')) {
    CoInitializeEx(COINIT_APARTMENTTHREADED);
    exe = _shortcutTarget(exe) ?? '';
  }
  if (!exe.toLowerCase().endsWith('.exe') || !File(exe).existsSync()) return null;
  final draft = _Collector().forExe(exe)..add(DesktopAppSource.picked, null, exePath: exe);
  draft.iconSource ??= exe;
  // the app is found by its folder: every program in it comes along (the user unticks the ones they don't want)
  final root = draft.root;
  if (root != null) {
    for (final other in _programsUnder(root)) {
      draft.add(DesktopAppSource.picked, null, exePath: other);
    }
  }
  return _merge([draft]).firstOrNull;
}

/// The programs in an app's own folder and below it, nearest first (level by level), a few levels deep and at most
/// [limit], so a folder that holds a whole toolset (Git's usrin) brings its main programs, not a flood.
/// Uninstallers are left out.
List<String> _programsUnder(String root, {int depth = 4, int limit = 60}) {
  final found = <String>[];
  var level = [Directory(root)];
  for (var d = 0; d <= depth && level.isNotEmpty && found.length < limit; d++) {
    final next = <Directory>[];
    for (final dir in level) {
      final List<FileSystemEntity> entries;
      try {
        entries = dir.listSync(followLinks: false)..sort((a, b) => a.path.compareTo(b.path));
      } on FileSystemException {
        continue;
      }
      for (final e in entries) {
        if (e is Directory) {
          next.add(e);
        } else if (e is File && found.length < limit) {
          final name = _lastSegment(e.path).toLowerCase();
          if (name.endsWith('.exe') && !name.startsWith('unins') && !_shortcutNoise.hasMatch(name)) found.add(e.path);
        }
      }
    }
    level = next;
  }
  return found;
}

/// Start menu shortcuts of all users and this user: name + target exe.
void _collectStartMenu(_Collector c) {
  final dirs = [
    '${_env['ProgramData']}\\Microsoft\\Windows\\Start Menu\\Programs',
    '${_env['APPDATA']}\\Microsoft\\Windows\\Start Menu\\Programs',
  ];
  for (final dir in dirs.map(Directory.new).where((d) => d.existsSync())) {
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      if (!file.path.toLowerCase().endsWith('.lnk')) continue;
      final name = _lastSegment(file.path).replaceAll(RegExp(r'\.lnk$', caseSensitive: false), '');
      if (_shortcutNoise.hasMatch(name)) continue;
      final target = _shortcutTarget(file.path);
      if (target == null || !target.toLowerCase().endsWith('.exe')) continue;
      // MSI "advertised" shortcuts point to an icon stub in C:\Windows\Installer, system tools live in C:\Windows
      if (target.toLowerCase().startsWith(_windowsDir) || !File(target).existsSync()) continue;
      final draft = c.forExe(target)..add(DesktopAppSource.startMenu, name, exePath: target);
      draft.iconSource ??= target;
    }
  }
}

String? _shortcutTarget(String lnkPath) => using((a) {
  // the arena releases both COM objects when done
  final link = a.com<IShellLink>(ShellLink);
  final file = a.adopt(IPersistFile.from(link));
  final buf = PWSTR(a<Uint16>(MAX_PATH).cast());
  try {
    file.load(a.pcwstr(lnkPath), STGM_READ);
    link.getPath(buf, MAX_PATH, nullptr, 0);
  } on WindowsException {
    return null;
  }
  return buf.toDartString();
});

/// Microsoft Store (MSIX) apps: the registry lists each installed package and its folder; the package's
/// manifest names its apps and their exes. One app per package, holding all of its exes.
void _collectStore(_Collector c) {
  final RegistryKey key;
  try {
    key = CURRENT_USER.open(
      r'Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages',
    );
  } catch (_) {
    return;
  }
  for (final fullName in key.keys) {
    final sub = key.open(fullName);
    final root = sub.getString('PackageRootFolder');
    final registryName = sub.getString('DisplayName');
    sub.close();
    // only real store apps; C:\Windows\SystemApps holds parts of Windows itself
    if (root == null || !root.toLowerCase().contains(r'\windowsapps\')) continue;
    final manifest = File('$root\\AppxManifest.xml');
    if (!manifest.existsSync()) continue;
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(manifest.readAsStringSync());
    } catch (_) {
      continue;
    }
    final family = '${fullName.split('_').first}_${fullName.split('_').last}';
    final packageName = fullName.split('_').first;
    for (final app in doc.findAllElements('Application')) {
      final exe = app.getAttribute('Executable');
      final visual = app.descendantElements.where((e) => e.localName == 'VisualElements').firstOrNull;
      if (exe == null || !exe.toLowerCase().endsWith('.exe') || visual?.getAttribute('AppListEntry') == 'none') {
        continue;
      }
      final name = _storeName(visual?.getAttribute('DisplayName'), registryName, fullName, packageName);
      final draft = c.forStore(family, root)..add(DesktopAppSource.store, name, exePath: '$root\\$exe');
      // the tile icon Start shows, by the app's id (family!App)
      draft.iconSource ??= 'shell:AppsFolder\\$family!${app.getAttribute('Id')}';
    }
  }
  key.close();
}

/// Store names are often resource references (`ms-resource:AppName`) that Windows resolves for us.
/// The app's name first, then the package's (from the registry); the package id only when neither resolves.
String _storeName(String? manifestName, String? registryName, String fullName, String packageName) {
  for (final name in [manifestName, registryName].nonNulls) {
    final resolved = _resolveStoreString(name, fullName, packageName);
    if (resolved != null && resolved.isNotEmpty) return resolved;
  }
  return packageName;
}

/// Resolves `ms-resource:` references. A relative one (`AppName/Text`) lives under the package's
/// `Resources` map, an absolute one (`/Strings/Name`) under the package root; a few packages keep their
/// strings outside `Resources`, so the bare path is tried last.
String? _resolveStoreString(String value, String fullName, String packageName) {
  if (value.startsWith('@{')) return _loadIndirectString(value);
  if (!value.startsWith('ms-resource:')) return value;
  final res = value.substring('ms-resource:'.length);
  final candidates = res.startsWith('//')
      ? ['ms-resource:$res']
      : res.startsWith('/')
      ? ['ms-resource://$packageName$res']
      : ['ms-resource://$packageName/Resources/$res', 'ms-resource://$packageName/$res'];
  for (final uri in candidates) {
    final resolved = _loadIndirectString('@{$fullName?$uri}');
    if (resolved != null) return resolved;
  }
  return null;
}

final _loadIndirect = DynamicLibrary.open('shlwapi.dll')
    .lookupFunction<
      Int32 Function(Pointer<Utf16>, Pointer<Utf16>, Uint32, Pointer<Void>),
      int Function(Pointer<Utf16>, Pointer<Utf16>, int, Pointer<Void>)
    >('SHLoadIndirectString');

String? _loadIndirectString(String source) => using((a) {
  final out = a<Uint16>(1024).cast<Utf16>();
  return _loadIndirect(source.toNativeUtf16(allocator: a), out, 1024, nullptr) == 0 ? out.toDartString() : null;
});

/// Tools added to PATH (user + system, as stored in the registry, not this process's own PATH).
void _collectPath(_Collector c) {
  final dirs = <String>{};
  for (final (hive, path) in [
    (LOCAL_MACHINE, r'SYSTEM\CurrentControlSet\Control\Session Manager\Environment'),
    (CURRENT_USER, 'Environment'),
  ]) {
    try {
      final key = hive.open(path);
      dirs.addAll(key.getString('Path', expandPaths: true)?.split(';') ?? []);
      key.close();
    } catch (_) {}
  }
  for (final raw in dirs) {
    final dir = raw.trim().replaceAll(RegExp(r'[\\/]+$'), '');
    final low = dir.toLowerCase();
    // Windows itself, Store aliases (the Store list has those apps), and shims: chocolatey/scoop launchers
    // whose real program runs from another folder, so a rule on them would never match
    if (dir.isEmpty || low.startsWith(_windowsDir) || low.endsWith(r'\microsoft\windowsapps')) continue;
    if (low.contains(r'\chocolatey\bin') || low.contains(r'\scoop\shims')) continue;
    final folder = Directory(dir);
    if (!folder.existsSync()) continue;
    for (final file in folder.listSync().whereType<File>()) {
      if (!file.path.toLowerCase().endsWith('.exe')) continue;
      var exe = file.path;
      try {
        exe = file.resolveSymbolicLinksSync(); // WinGet\Links holds links to the real exe
      } catch (_) {}
      // a folder of unrelated tools (~\.local\bin, ~\.cargo\bin): each exe is its own app
      final root = _appRoot(exe);
      final draft = root != null && _lastSegment(root).startsWith('.')
          ? c.drafts.putIfAbsent('exe:${exe.toLowerCase()}', () => _Draft('exe:${exe.toLowerCase()}', null))
          : c.forExe(exe);
      draft.add(DesktopAppSource.path, null, exePath: exe);
    }
  }
}

/// Joins drafts whose folders nest (Git\cmd into Git, Python\Scripts into Python) and picks each name.
List<DesktopApp> _merge(List<_Draft> drafts) {
  drafts.sort((a, b) => (a.root?.length ?? 1 << 20).compareTo(b.root?.length ?? 1 << 20));
  final kept = <_Draft>[];
  for (final d in drafts) {
    final parent = d.root == null || d.key.startsWith('store:')
        ? null
        : kept
              .where(
                (k) =>
                    k.root != null &&
                    !k.key.startsWith('store:') &&
                    d.root!.toLowerCase().startsWith('${k.root!.toLowerCase()}\\'),
              )
              .firstOrNull;
    if (parent == null) {
      kept.add(d);
      continue;
    }
    for (final MapEntry(key: source, value: names) in d.names.entries) {
      parent.names.putIfAbsent(source, () => []).addAll(names.where((n) => !parent.names[source]!.contains(n)));
    }
    parent.exePaths.addAll(d.exePaths);
    parent.processNames.addAll(d.processNames);
    parent.iconSource ??= d.iconSource;
  }
  final apps = [
    for (final d in kept)
      DesktopApp(
        keys: [d.key],
        name: _pickName(d),
        roots: {if (d.root != null && !d.key.startsWith('store:')) d.root!},
        exePaths: d.exePaths,
        matchNames: d.key.startsWith('store:') ? d.processNames : {},
        sources: d.names.keys.toSet(),
        iconSource: d.iconSource ?? _mainExe(d),
      ),
  ];
  return _joinSameName(apps)..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// Installs with the same name are one app: Claude Code's CLI + the copy in the Claude app, Go + the
/// user's Go tools, Lenovo Vantage + its add-in. The best-known place leads (a store app, then one with a
/// Start menu shortcut) and gives the name, the main key and the icon.
List<DesktopApp> _joinSameName(List<DesktopApp> apps) {
  int rank(DesktopApp a) => a.key.startsWith('store:')
      ? 0
      : a.sources.contains(DesktopAppSource.startMenu)
      ? 1
      : a.roots.isNotEmpty
      ? 2
      : 3;
  final groups = <String, List<DesktopApp>>{};
  for (final a in apps) {
    groups.putIfAbsent(a.name.toLowerCase(), () => []).add(a);
  }
  return [
    for (final g in groups.values)
      if (g.length == 1)
        g.first
      else
        () {
          // on a tie, a properly cased name ("Go" from Program Files) beats a folder's lower-case one ("go")
          g.sort(
            (a, b) => rank(a) != rank(b)
                ? rank(a) - rank(b)
                : (a.name == a.name.toLowerCase() ? 1 : 0) - (b.name == b.name.toLowerCase() ? 1 : 0),
          );
          return DesktopApp(
            keys: [for (final a in g) ...a.keys],
            name: g.first.name,
            roots: {for (final a in g) ...a.roots},
            exePaths: {for (final a in g) ...a.exePaths},
            matchNames: {for (final a in g) ...a.matchNames},
            sources: {for (final a in g) ...a.sources},
            iconSource: g.map((a) => a.iconSource).nonNulls.firstOrNull,
          );
        }(),
  ];
}

/// The root folder's name without its version tail (protoc-28.3-win64 -> protoc).
String? _folderName(_Draft d) =>
    d.root == null ? null : _lastSegment(d.root!).replaceAll(RegExp(r'[-_ ]v?\d+(\.\d+)+.*$'), '');

/// The exe named like its folder is the main one (protoc.exe in protoc-28.3-win64), else the first by name.
String? _mainExe(_Draft d) {
  final folder = _folderName(d)?.toLowerCase();
  return d.exePaths.where((e) => _lastSegment(e).toLowerCase() == '$folder.exe').firstOrNull ??
      (d.exePaths.toList()..sort()).firstOrNull;
}

/// Start menu names first (common words of all, "Git Bash" + "Git CMD" -> "Git"), then the store name,
/// then the exe's product name, then the folder's name.
String _pickName(_Draft d) {
  final names = d.names[DesktopAppSource.startMenu] ?? d.names[DesktopAppSource.store] ?? const [];
  if (names.length == 1) return names.first;
  if (names.length > 1) {
    final words = names.map((n) => n.split(' ')).toList();
    final common = <String>[];
    for (var i = 0; words.every((w) => w.length > i && w[i] == words.first[i]); i++) {
      common.add(words.first[i]);
    }
    return common.isNotEmpty ? common.join(' ') : (names.toList()..sort((a, b) => a.length - b.length)).first;
  }
  final folder = _folderName(d);
  final main = _mainExe(d);
  final product = main == null ? null : _productName(main);
  if (product != null) return product;
  if (folder != null && folder.isNotEmpty && !folder.contains('@')) return folder;
  return main == null ? d.key : _lastSegment(main).replaceAll(RegExp(r'\.exe$', caseSensitive: false), '');
}

/// ProductName (or FileDescription) from the exe's version info. Code-like names
/// ("Lenovo.Vantage.AddinHost.Amd64") and Windows' own are skipped.
String? _productName(String exePath) => using((a) {
  final path = a.pcwstr(exePath);
  final size = GetFileVersionInfoSize(path, null).value;
  if (size == 0) return null;
  final data = a<Uint8>(size);
  if (!GetFileVersionInfo(path, size, data.cast()).value) return null;
  final ptr = a<Pointer<Void>>();
  final len = a<Uint32>();
  if (!VerQueryValue(data.cast(), a.pcwstr(r'\VarFileInfo\Translation'), ptr, len) || len.value < 4) {
    return null;
  }
  final t = ptr.value.cast<Uint16>();
  final lang = '${t[0].toRadixString(16).padLeft(4, '0')}${t[1].toRadixString(16).padLeft(4, '0')}';
  for (final field in ['ProductName', 'FileDescription']) {
    final query = a.pcwstr('\\StringFileInfo\\$lang\\$field');
    if (!VerQueryValue(data.cast(), query, ptr, len) || len.value <= 1) continue;
    final value = ptr.value.cast<Utf16>().toDartString().trim();
    if (value.isEmpty || value.contains('Operating System') || (!value.contains(' ') && value.contains('.'))) continue;
    return value;
  }
  return null;
});

// ---- running programs and their network state ----

Map<String, bool> _runningWindows() => _listRunning();

/// Every running program (what Task Manager shows): path -> has a live TCP connection.
Map<String, bool> _listRunning() {
  final online = _pidsWithTcp();
  final out = <String, bool>{};
  using((a) {
    const max = 8192;
    final pids = a<Uint32>(max);
    final bytes = a<Uint32>();
    if (!EnumProcesses(pids, max * 4, bytes).value) return;
    for (var i = 0; i < bytes.value ~/ 4; i++) {
      final path = _processPath(pids[i]);
      // a program whose file was deleted or replaced while it runs (an update) has no file to route by
      if (path != null && File(path).existsSync()) out[path] = (out[path] ?? false) || online.contains(pids[i]);
    }
  });
  return out;
}

String? _processPath(int pid) => using((a) {
  // QUERY_LIMITED_INFORMATION also opens processes running as admin (nekobox_core)
  final handle = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid).value;
  if (handle == nullptr) return null;
  final buf = PWSTR(a<Uint16>(1024).cast());
  final len = a<Uint32>()..value = 1024;
  final ok = QueryFullProcessImageName(handle, PROCESS_NAME_WIN32, buf, len).value;
  CloseHandle(handle);
  return ok ? buf.toDartString() : null;
});

final _getExtendedTcpTable = DynamicLibrary.open('iphlpapi.dll')
    .lookupFunction<
      Uint32 Function(Pointer<Void>, Pointer<Uint32>, Int32, Uint32, Int32, Uint32),
      int Function(Pointer<Void>, Pointer<Uint32>, int, int, int, int)
    >('GetExtendedTcpTable');

/// Pids with an established TCP connection to a non-loopback address (IPv4 and IPv6).
Set<int> _pidsWithTcp() {
  const established = 5;
  const ownerPidAll = 5;
  const afInet = 2;
  const afInet6 = 23;
  final out = <int>{};
  void read(int family, int rowBytes, void Function(Pointer<Uint8> row) onRow) => using((a) {
    final size = a<Uint32>();
    _getExtendedTcpTable(nullptr, size, 0, family, ownerPidAll, 0);
    size.value += 4096; // connections may open between the two calls
    final buf = a<Uint8>(size.value);
    if (_getExtendedTcpTable(buf.cast(), size, 0, family, ownerPidAll, 0) != 0) return;
    for (var i = 0; i < buf.cast<Uint32>().value; i++) {
      onRow(buf + 4 + i * rowBytes);
    }
  });
  // MIB_TCPROW_OWNER_PID: state, localAddr, localPort, remoteAddr, remotePort, pid
  read(afInet, 24, (row) {
    final r = row.cast<Uint32>();
    if (r[0] == established && r[3] != 0 && (r[3] & 0xff) != 127) out.add(r[5]);
  });
  // MIB_TCP6ROW_OWNER_PID: localAddr[16], scope, port, remoteAddr[16], scope, port, state, pid
  read(afInet6, 56, (row) {
    final remote = row + 24;
    final loopback = List.generate(15, (i) => remote[i]).every((b) => b == 0) && remote[15] == 1;
    if ((row + 48).cast<Uint32>().value == established && !loopback) out.add((row + 52).cast<Uint32>().value);
  });
  return out;
}

// ---- icons ----

/// Asks the Windows shell for the icon it shows for [source] (an exe, or a store app as
/// `shell:AppsFolder\<app id>`) and returns it as PNG.
Uint8List? _iconPng(String source, int size) {
  CoInitializeEx(COINIT_APARTMENTTHREADED);
  return using((a) {
    final want = a<SIZE>()
      ..ref.cx = size
      ..ref.cy = size;
    final HBITMAP bitmap;
    try {
      // the arena releases the factory when done
      final images = a.adopt(SHCreateItemFromParsingName<IShellItemImageFactory>(a.pcwstr(source), null));
      bitmap = images.getImage(want.ref, SIIGBF_ICONONLY);
    } on WindowsException {
      return null;
    }
    try {
      final info = a<BITMAP>();
      if (GetObject(HGDIOBJ(bitmap), sizeOf<BITMAP>(), info) == 0) return null;
      final width = info.ref.bmWidth;
      final height = info.ref.bmHeight.abs();
      final header = a<BITMAPINFO>();
      header.ref.bmiHeader
        ..biSize = sizeOf<BITMAPINFOHEADER>()
        ..biWidth = width
        ..biHeight =
            -height // top-down rows
        ..biPlanes = 1
        ..biBitCount = 32
        ..biCompression = BI_RGB;
      final pixels = a<Uint8>(width * height * 4);
      final dc = GetDC(null);
      final rows = GetDIBits(dc, bitmap, 0, height, pixels.cast(), header, DIB_RGB_COLORS);
      ReleaseDC(null, dc);
      if (rows == 0) return null;
      // the shell hands out premultiplied BGRA; PNG wants straight RGBA
      final bytes = Uint8List(width * height * 4);
      for (var i = 0; i < bytes.length; i += 4) {
        final alpha = pixels[i + 3];
        int straight(int c) => alpha == 0 ? 0 : (c * 255 ~/ alpha).clamp(0, 255);
        bytes[i] = straight(pixels[i + 2]);
        bytes[i + 1] = straight(pixels[i + 1]);
        bytes[i + 2] = straight(pixels[i]);
        bytes[i + 3] = alpha;
      }
      final image = img.Image.fromBytes(width: width, height: height, bytes: bytes.buffer, numChannels: 4);
      return img.encodePng(image);
    } finally {
      DeleteObject(HGDIOBJ(bitmap));
    }
  });
}
