import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:image/image.dart' as img;

/// The Linux version of [DesktopAppScanner].
///
/// - Apps are the menu's desktop entries (`*.desktop` in the XDG data folders, the user's own first), with
///   their localized name and icon. The entry's program gives the app's own folder (`/opt/google/chrome`,
///   `/usr/lib/firefox`), so helper programs inside it count too; a program in a shared folder (`/usr/bin/vim`)
///   is matched by its exact path.
/// - Flatpak and Snap apps are [DesktopAppSource.store] apps keyed by their id (`flatpak:org.mozilla.firefox`,
///   `snap:firefox`), which updates keep. A Snap app runs from `/snap/<name>/<revision>/…`, so `/snap/<name>` is
///   its root. A Flatpak app runs inside its sandbox, where the system sees it as `/app/…`; its running programs
///   are told apart by the sandbox's `.flatpak-info`.
/// - An AppImage runs from a new `/tmp/.mount_…` folder every launch; its running programs are reported as the
///   `.AppImage` file itself (the `APPIMAGE` variable the runtime sets).
/// - Tools come from PATH folders outside the system's own (`~/.local/bin`, `/usr/local/bin`, `~/go/bin`, …)
///   and the commands of Snap apps (`/snap/bin`).
/// - Running programs come from `/proc`. Programs of the system (`/usr/lib`, `/usr/libexec`, `/usr/sbin`, system
///   snaps) are hidden unless they belong to a listed app; a `/usr/bin` program (ssh, curl, python3) shows only
///   while it is online and started by the user, not by the desktop session itself.
class LinuxAppScanner implements DesktopAppScanner {
  @override
  Future<List<DesktopApp>> scan() => Isolate.run(_scanLinux);

  @override
  Future<Map<String, bool>> runningPrograms() => Isolate.run(() {
    final out = <String, bool>{};
    for (final p in _listProcesses()) {
      out[p.path] = (out[p.path] ?? false) || p.online;
    }
    return out;
  });

  /// Icon folders to look in, best first, per icon size: worked out once (it reads the themes' index files).
  final _iconDirs = <int, Future<List<String>>>{};

  @override
  @override
  Future<Map<String, Uint8List>> icons(Iterable<String> iconSources, {int size = 48}) async => {
    for (final s in iconSources.toSet()) s: ?await icon(s, size: size),
  };

  @override
  Future<Uint8List?> icon(String iconSource, {int size = 48}) async {
    final dirs = await _iconDirs.putIfAbsent(size, () => Isolate.run(() => _iconSearchDirs(size)));
    final (png, svg) = await Isolate.run(() => _findIcon(iconSource, size, dirs));
    return png ?? (svg == null ? null : await _svgToPng(svg, size));
  }

  @override
  Future<DesktopApp?> fromFile(String path) => Isolate.run(() {
    final c = _Collector();
    final exe = _realPath(path);
    // a Snap's or Flatpak's launcher or file stands for the whole package, whatever the file is
    final package = c.forLauncher(path) ?? ((_snapOfPath(exe) ?? _flatpakOfPath(exe)) != null ? c.forExe(exe) : null);
    if (package != null) {
      package.add(DesktopAppSource.picked, null);
    } else if (_isExecutable(exe) && !_isScript(exe)) {
      final draft = c.forProgram(exe)..add(DesktopAppSource.picked, null, exePath: exe);
      // as on Windows, the app is found by its own folder: every program in it comes along (/opt/google/chrome brings
      // chrome_crashpad_handler); the user unticks the ones they don't want
      final root = draft.root;
      if (root != null && draft.key.startsWith('folder:')) {
        for (final other in _programsUnder(root)) {
          draft.add(DesktopAppSource.picked, null, exePath: other);
        }
      }
    } else {
      return null;
    }
    return _merge(c.drafts.values.toList()).firstOrNull;
  });
}

// ---------------------------------------------------------------------------------------------------
// paths
// ---------------------------------------------------------------------------------------------------

final _env = Platform.environment;
final _home = _env['HOME'] ?? '/';
final _dataHome = _env['XDG_DATA_HOME'] ?? '$_home/.local/share';

/// XDG data folders, the user's first. Flatpak's and Snap's exports are added in case the app was started
/// without them in `XDG_DATA_DIRS`.
final _dataDirs = <String>{
  _dataHome,
  ...(_env['XDG_DATA_DIRS'] ?? '/usr/local/share:/usr/share').split(':').where((d) => d.startsWith('/')),
  '$_dataHome/flatpak/exports/share',
  '/var/lib/flatpak/exports/share',
  '/var/lib/snapd/desktop',
}.map(_trimSlash).toList();

/// Running under WSL: its PATH also holds the Windows folders (`/mnt/c/...`), which are not Linux programs.
final _isWsl = _env.containsKey('WSL_DISTRO_NAME') || File('/proc/sys/fs/binfmt_misc/WSLInterop').existsSync();

/// Folders that hold unrelated programs: never an app's own folder.
final _sharedFolders = {
  '/',
  '/usr',
  '/usr/local',
  '/usr/bin',
  '/bin',
  '/usr/sbin',
  '/sbin',
  '/usr/lib',
  '/usr/lib32',
  '/usr/lib64',
  '/lib',
  '/lib64',
  '/usr/libexec',
  '/usr/share',
  '/usr/games',
  '/usr/local/bin',
  '/usr/local/sbin',
  '/usr/local/lib',
  '/usr/local/share',
  '/opt',
  '/snap',
  '/home',
  '/tmp',
  '/var',
  '/var/lib',
  '/etc',
  '/mnt',
  '/media',
  _home,
  '$_home/.local',
  '$_home/.local/bin',
  '$_home/.local/lib',
  '$_home/.local/share',
  '$_home/.config',
  '$_home/bin',
  '$_home/Applications',
  '$_home/AppImages',
  '$_home/Desktop',
  '$_home/Downloads',
  '$_home/Documents',
};

/// `/usr/lib/x86_64-linux-gnu` and its kin hold libraries and helpers of many packages.
final _multiarch = RegExp(r'^/(usr/)?lib/[a-z0-9_]+-linux-gnu[a-z]*$');

/// PATH folders of the system itself: thousands of programs of the distribution, not apps the user added.
const _systemBinFolders = {
  '/usr/bin',
  '/bin',
  '/usr/sbin',
  '/sbin',
  '/usr/games',
  '/usr/local/games',
  '/usr/local/sbin',
  '/usr/lib/wsl/lib',
};

/// Folders of the system's own background programs; a running program there is hidden unless an app owns it.
const _systemFolders = [
  '/usr/lib/',
  '/usr/lib32/',
  '/usr/lib64/',
  '/usr/libexec/',
  '/lib/',
  '/lib64/',
  '/usr/sbin/',
  '/sbin/',
];

/// Snaps that are parts of the system (snapd, base and theme snaps), never an app to pick.
final _systemSnap = RegExp(
  r'^(snapd|snapd-desktop-integration|core\d*|bare|gtk-common-themes|gnome-\d.*|kf\d.*|mesa-.*|gpu-.*)$',
);

/// Folder names that only sort files inside an app and never name it: bin, lib, version numbers, hashes.
/// Skipping them keeps an app's key the same across updates.
final _innerFolder = RegExp(
  r'^(bin|bin32|bin64|sbin|x64|x86|x86_64|amd64|arm64|aarch64|linux|linux64|linux-x64|app|application|cmd|usr|lib|lib64|libexec|share|tools|bundle|current|platform|resources|dist|release|versions)$'
  r'|^v?\d+(\.\d+)+([-_+].*)?$|^app-\d'
  r'|^[0-9a-f]{8,}$|^\{?[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\}?$',
  caseSensitive: false,
);

/// Programs that run other files: an entry that starts one with a script is the script's app, but the
/// interpreter itself is shared by every script, so it is never added to that app.
final _interpreter = RegExp(r'^(python[\d.]*|perl[\d.]*|ruby[\d.]*|node|nodejs|gjs|java|sh|bash|dash|zsh|wine\d*)$');

String _trimSlash(String p) => p.length > 1 && p.endsWith('/') ? _trimSlash(p.substring(0, p.length - 1)) : p;

bool _isShared(String dir) => dir.length <= 1 || _sharedFolders.contains(dir) || _multiarch.hasMatch(dir);

String _lastSegment(String path) => path.substring(path.lastIndexOf('/') + 1);

String _parent(String path) {
  final i = path.lastIndexOf('/');
  return i <= 0 ? '/' : path.substring(0, i);
}

/// The app's own folder: walk up from the program's folder past bin / lib / version folders, but never into
/// a shared folder. Null when the program sits right in a shared folder.
String? _appRoot(String exePath) {
  var dir = _parent(exePath);
  if (_isShared(dir)) return null;
  while (_innerFolder.hasMatch(_lastSegment(dir)) && !_isShared(_parent(dir))) {
    dir = _parent(dir);
  }
  return dir;
}

/// `/snap/<name>/<revision>/...` -> name.
String? _snapOfPath(String path) => RegExp('^/snap/([^/]+)/').firstMatch(path)?[1];

/// A Flatpak's installed files (`.../flatpak/app/<id>/...`) -> id.
String? _flatpakOfPath(String path) => RegExp('/flatpak/app/([^/]+)/').firstMatch(path)?[1];

bool _isExecutable(String path) {
  final stat = FileStat.statSync(path);
  return stat.type == FileSystemEntityType.file && stat.mode & 0x49 != 0; // any x bit (0o111)
}

String? _which(String command) {
  if (command.contains('/')) return File(command).existsSync() ? command : null;
  for (final dir in (_env['PATH'] ?? '/usr/local/bin:/usr/bin:/bin').split(':')) {
    if (dir.isEmpty || (_isWsl && dir.startsWith('/mnt/'))) continue;
    if (_isExecutable('$dir/$command')) return '$dir/$command';
  }
  return null;
}

String _realPath(String path) {
  try {
    return File(path).resolveSymbolicLinksSync();
  } catch (_) {
    return path;
  }
}

// ---------------------------------------------------------------------------------------------------
// collecting
// ---------------------------------------------------------------------------------------------------

/// One app being collected: everything known about it before the final merge.
class _Draft {
  _Draft(this.key, this.root);
  final String key;
  String? root;
  final names = <DesktopAppSource, List<String>>{};
  final exePaths = <String>{};

  /// Set by the source that knows the app best: the desktop entry's `Icon`.
  String? iconSource;

  bool get isPackage => key.startsWith('flatpak:') || key.startsWith('snap:');

  void add(DesktopAppSource source, String? name, {String? exePath}) {
    final list = names.putIfAbsent(source, () => []);
    if (name != null && !list.contains(name)) list.add(name);
    if (exePath != null) exePaths.add(exePath);
  }
}

class _Collector {
  final drafts = <String, _Draft>{};

  String keyForExe(String exePath) {
    final snap = _snapOfPath(exePath);
    if (snap != null) return 'snap:$snap';
    final flatpak = _flatpakOfPath(exePath);
    if (flatpak != null) return 'flatpak:$flatpak';
    final root = _appRoot(exePath);
    return root != null ? 'folder:$root' : 'exe:$exePath';
  }

  _Draft forExe(String exePath) {
    final key = keyForExe(exePath);
    if (key.startsWith('snap:')) return forSnap(key.substring(5));
    if (key.startsWith('flatpak:')) return forFlatpak(key.substring(8));
    return drafts.putIfAbsent(key, () => _Draft(key, key.startsWith('folder:') ? key.substring(7) : null));
  }

  _Draft forSnap(String name) => drafts.putIfAbsent('snap:$name', () => _Draft('snap:$name', '/snap/$name'));

  _Draft forFlatpak(String id) => drafts.putIfAbsent('flatpak:$id', () => _Draft('flatpak:$id', null));

  /// An app that is just this one file, whatever folder it sits in (an AppImage, a script, a tool in ~/.cargo/bin).
  _Draft forFile(String path) => drafts.putIfAbsent('exe:$path', () => _Draft('exe:$path', null));

  /// The package a launcher starts: `/snap/bin/<command>` or Flatpak's `exports/bin/<id>`; null for other files.
  _Draft? forLauncher(String path) {
    final dir = _parent(path);
    if (dir == '/snap/bin') return forSnap(_snapOfCommand(path));
    if (dir.endsWith('/flatpak/exports/bin')) return forFlatpak(_lastSegment(path));
    return null;
  }

  /// A program outside the menu: an AppImage, or one in a folder of unrelated tools (~/.cargo/bin), is an app of
  /// its own; any other belongs to its folder's app.
  _Draft forProgram(String exe) {
    final root = _appRoot(exe);
    return exe.toLowerCase().endsWith('.appimage') || (root != null && _lastSegment(root).startsWith('.'))
        ? forFile(exe)
        : forExe(exe);
  }
}

List<DesktopApp> _scanLinux() {
  final c = _Collector();
  _collectDesktopEntries(c);
  _collectSnapCommands(c);
  _collectPath(c);
  _collectAppImages(c);
  _collectRunning(c);
  return _merge(c.drafts.values.toList());
}

// ---- desktop entries ----

/// The `[Desktop Entry]` group of a `.desktop` file; null when it can't be read.
Map<String, String>? _readDesktopEntry(String path) {
  final List<String> lines;
  try {
    lines = File(path).readAsLinesSync();
  } catch (_) {
    return null;
  }
  final out = <String, String>{};
  var inGroup = false;
  for (final line in lines) {
    if (line.startsWith('[')) {
      if (inGroup) break;
      inGroup = line.trim() == '[Desktop Entry]';
      continue;
    }
    if (!inGroup || line.startsWith('#')) continue;
    final eq = line.indexOf('=');
    if (eq <= 0) continue;
    out.putIfAbsent(line.substring(0, eq).trim(), () => line.substring(eq + 1).trim());
  }
  return inGroup || out.isNotEmpty ? out : null;
}

/// `fa_IR.UTF-8` -> `[fa_IR, fa]`: the keys of the localized `Name[...]` to try, best first.
final _localeKeys = () {
  final raw = _env['LC_ALL'] ?? _env['LC_MESSAGES'] ?? _env['LANG'] ?? '';
  final m = RegExp(r'^([a-z]{2,3})(_[A-Z]{2})?(\.[^@]*)?(@.*)?$').firstMatch(raw);
  if (m == null) return const <String>[];
  final (lang, country, modifier) = (m[1]!, m[2] ?? '', m[4] ?? '');
  return {
    if (country.isNotEmpty && modifier.isNotEmpty) '$lang$country$modifier',
    if (country.isNotEmpty) '$lang$country',
    if (modifier.isNotEmpty) '$lang$modifier',
    lang,
  }.toList();
}();

String? _localized(Map<String, String> entry, String key) {
  for (final l in _localeKeys) {
    final v = entry['$key[$l]'];
    if (v != null && v.isNotEmpty) return v;
  }
  return entry[key];
}

final _currentDesktops = (_env['XDG_CURRENT_DESKTOP'] ?? '').split(':').where((d) => d.isNotEmpty).toSet();

/// Whether the menu of this desktop shows [entry] (`OnlyShowIn` / `NotShowIn`). With no known desktop
/// (WSL, a bare window manager) every entry counts.
bool _shownHere(Map<String, String> entry) {
  if (_currentDesktops.isEmpty) return true;
  List<String> list(String key) => (entry[key] ?? '').split(';').where((d) => d.isNotEmpty).toList();
  final only = list('OnlyShowIn');
  if (only.isNotEmpty && !only.any(_currentDesktops.contains)) return false;
  return !list('NotShowIn').any(_currentDesktops.contains);
}

void _collectDesktopEntries(_Collector c) {
  final seen = <String>{};
  for (final base in _dataDirs) {
    final dir = Directory('$base/applications');
    if (!dir.existsSync()) continue;
    final List<FileSystemEntity> files;
    try {
      files = dir.listSync(recursive: true);
    } catch (_) {
      continue;
    }
    for (final file in files.whereType<File>().where((f) => f.path.endsWith('.desktop'))) {
      // the desktop file id: the user's own entry (even a Hidden one) replaces the system's with the same id
      final id = file.path.substring(dir.path.length + 1).replaceAll('/', '-');
      if (!seen.add(id)) continue;
      final e = _readDesktopEntry(file.path);
      if (e == null || e['Type'] != 'Application' || e['NoDisplay'] == 'true' || e['Hidden'] == 'true') continue;
      if (!_shownHere(e)) continue;
      final name = _localized(e, 'Name');
      if (name == null || name.isEmpty) continue;
      final draft = _draftForEntry(c, e, name);
      if (draft == null) continue;
      draft.iconSource ??= e['Icon'];
    }
  }
}

/// The app a desktop entry starts, by what its `Exec` line runs; null when its program is missing.
_Draft? _draftForEntry(_Collector c, Map<String, String> e, String name) {
  final flatpak = e['X-Flatpak'];
  final args = _execArgs(e['Exec'] ?? '');
  if (flatpak != null || (args.isNotEmpty && _lastSegment(args.first) == 'flatpak' && args.contains('run'))) {
    final id = flatpak ?? args.skip(args.indexOf('run') + 1).firstWhere((a) => !a.startsWith('-'), orElse: () => '');
    if (id.isEmpty) return null;
    // inside the sandbox the app's files are /app; its command is usually /app/bin/<command>
    final command = args.where((a) => a.startsWith('--command=')).firstOrNull?.substring(10);
    return c.forFlatpak(id)
      ..add(DesktopAppSource.store, name, exePath: command == null ? null : '/app/bin/${_lastSegment(command)}');
  }
  final snap =
      e['X-SnapInstanceName'] ??
      (args.isNotEmpty ? RegExp('^/snap/bin/([^.]+)').firstMatch(args.first)?.group(1) : null);
  if (snap != null) return c.forSnap(snap)..add(DesktopAppSource.store, name);
  final tryExec = e['TryExec'];
  if (tryExec != null && _which(tryExec) == null) return null; // the program was uninstalled
  if (args.isEmpty) return null;
  final program = _which(args.first);
  if (program == null) return null;
  final real = _realPath(program);
  final flatpakFolder = _flatpakOfPath(real);
  if (flatpakFolder != null) return c.forFlatpak(flatpakFolder)..add(DesktopAppSource.store, name);
  if (_snapOfPath(real) != null) return c.forExe(real)..add(DesktopAppSource.store, name, exePath: real);
  if (_interpreter.hasMatch(_lastSegment(real))) {
    // `python3 /usr/share/foo/foo.py`: the app is the script; a bare interpreter (the python3.12 entry) is itself
    final script = args.skip(1).where((a) => a.startsWith('/') && File(a).existsSync()).firstOrNull;
    if (script != null) return c.forFile(script)..add(DesktopAppSource.startMenu, name);
  }
  final appImage = real.toLowerCase().endsWith('.appimage');
  return (appImage ? c.forFile(real) : c.forExe(real))..add(DesktopAppSource.startMenu, name, exePath: real);
}

/// Splits an `Exec` line into its arguments (the spec's quoting), drops the `%f`-style field codes and
/// unwraps `env VAR=x prog` and `sh -c "prog ..."`.
List<String> _execArgs(String exec) {
  final args = <String>[];
  final cur = StringBuffer();
  var quoted = false;
  var started = false;
  for (var i = 0; i < exec.length; i++) {
    final ch = exec[i];
    if (quoted) {
      if (ch == r'\' && i + 1 < exec.length) {
        cur.write(exec[++i]);
      } else if (ch == '"') {
        quoted = false;
      } else {
        cur.write(ch);
      }
    } else if (ch == '"') {
      quoted = started = true;
    } else if (ch == ' ' || ch == '\t') {
      if (started) args.add(cur.toString());
      cur.clear();
      started = false;
    } else {
      cur.write(ch);
      started = true;
    }
  }
  if (started) args.add(cur.toString());
  var out = args.where((a) => !RegExp(r'^%[a-zA-Z]$').hasMatch(a)).map((a) => a.replaceAll('%%', '%')).toList();
  while (out.isNotEmpty) {
    final first = _lastSegment(out.first);
    if (first == 'env') {
      out = out.skip(1).skipWhile((a) => a.contains('=') || a.startsWith('-')).toList();
    } else if (RegExp(r'^(sh|bash|dash)$').hasMatch(first) && out.length > 2 && out[1] == '-c') {
      out = _execArgs(out[2]);
    } else {
      break;
    }
  }
  return out;
}

// ---- snap commands, PATH, AppImages ----

/// `/snap/bin` holds a launcher per Snap command (`firefox`, `yq`, `code.url-handler`): Snap command-line
/// tools have no desktop entry, so this is where they show up.
void _collectSnapCommands(_Collector c) {
  final dir = Directory('/snap/bin');
  if (!dir.existsSync()) return;
  for (final entry in dir.listSync(followLinks: false)) {
    final name = _snapOfCommand(entry.path);
    if (_systemSnap.hasMatch(name)) continue;
    c.forSnap(name).add(DesktopAppSource.path, null);
  }
}

/// A `/snap/bin` launcher -> its Snap. An alias links to its command in the same folder
/// (`geckodriver` -> `firefox.geckodriver`); the others link to `/usr/bin/snap`.
String _snapOfCommand(String path) {
  final link = Link(path);
  final target = link.existsSync() ? link.targetSync() : '';
  final command = target.isNotEmpty && !target.contains('/') ? target : _lastSegment(path);
  return command.split('.').first;
}

/// Tools in PATH folders the user or their tools added (`~/.local/bin`, `/usr/local/bin`, `~/go/bin`), not
/// the system's own (`/usr/bin`).
void _collectPath(_Collector c) {
  final dirs = <String>{...(_env['PATH'] ?? '').split(':'), '$_home/.local/bin', '$_home/bin'};
  for (final raw in dirs) {
    final dir = _trimSlash(raw);
    if (!dir.startsWith('/') || _systemBinFolders.contains(dir) || dir == '/snap/bin') continue;
    if (_isWsl && dir.startsWith('/mnt/')) continue;
    // Flatpak's launchers (`flatpak run <id>`): its apps come from their desktop entries
    if (dir.endsWith('/flatpak/exports/bin')) continue;
    final List<FileSystemEntity> files;
    try {
      files = Directory(dir).listSync();
    } catch (_) {
      continue;
    }
    for (final file in files) {
      if (!_isExecutable(file.path)) continue;
      final exe = _realPath(file.path); // ~/.local/bin often links into the tool's own folder
      if (_systemBinFolders.contains(_parent(exe)) || _systemFolders.any(exe.startsWith)) continue;
      if (_isScript(exe)) continue; // a script's traffic comes from its interpreter, never the script
      c.forProgram(exe).add(DesktopAppSource.path, null, exePath: exe);
    }
  }
}

/// The programs in an app's own folder and below it, nearest first (level by level), a few levels deep and at most
/// [limit]. Libraries (`.so`, which have the x bit too) and scripts are left out.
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
        } else if (e is File && found.length < limit && !_library.hasMatch(e.path) && _isExecutable(e.path)) {
          if (!_isScript(e.path)) found.add(e.path);
        }
      }
    }
    level = next;
  }
  return found;
}

final _library = RegExp(r'\.so(\.[\d.]+)?$');

bool _isScript(String path) {
  try {
    final f = File(path).openSync();
    final head = f.readSync(2);
    f.closeSync();
    return head.length == 2 && head[0] == 0x23 && head[1] == 0x21; // #!
  } catch (_) {
    return false;
  }
}

/// AppImages in the folders their managers use (AppImageLauncher: ~/Applications, Gear Lever: ~/AppImages).
void _collectAppImages(_Collector c) {
  for (final dir in ['$_home/Applications', '$_home/AppImages', '$_home/.local/bin'].map(Directory.new)) {
    if (!dir.existsSync()) continue;
    for (final file in dir.listSync().whereType<File>()) {
      if (!file.path.toLowerCase().endsWith('.appimage')) continue;
      c.forFile(file.path).add(DesktopAppSource.path, null, exePath: file.path);
    }
  }
}

// ---- running programs ----

void _collectRunning(_Collector c) {
  final me = _uidOf('self');
  for (final p in _listProcesses()) {
    if (p.flatpak != null) {
      c.forFlatpak(p.flatpak!).add(DesktopAppSource.running, null, exePath: p.path);
      continue;
    }
    final snap = p.snap ?? _snapOfPath(p.path);
    if (snap != null) {
      if (_systemSnap.hasMatch(snap)) continue;
      c.forSnap(snap).add(DesktopAppSource.running, null, exePath: p.path);
      continue;
    }
    if (p.path.toLowerCase().endsWith('.appimage')) {
      c.forFile(p.path).add(DesktopAppSource.running, null, exePath: p.path);
      continue;
    }
    final key = c.keyForExe(p.path);
    final known = c.drafts.containsKey(key) || c.drafts.values.any((d) => d.exePaths.contains(p.path));
    if (!known) {
      if (_systemFolders.any(p.path.startsWith) || _multiarch.hasMatch(_parent(p.path)) || _parent(p.path) == '/') {
        continue;
      }
      // a /usr/bin program (ssh, curl, python3) matters only while it talks to the network, started by the
      // user (a terminal, an app) and not by the desktop session (gnome-shell, pipewire, dbus)
      if (_systemBinFolders.contains(_parent(p.path)) && !(p.online && p.uid == me && !p.sessionService)) continue;
      if (_interpreter.hasMatch(_lastSegment(p.path)) && !p.online) continue;
    }
    (c.drafts.values.where((d) => d.exePaths.contains(p.path)).firstOrNull ?? c.forExe(p.path)).add(
      DesktopAppSource.running,
      null,
      exePath: p.path,
    );
  }
}

class _Process {
  _Process(this.pid, this.path, this.uid, this.cgroup, this.flatpak, this.snap);
  final int pid;

  /// The program as the system reports it (`/proc/<pid>/exe`), or the `.AppImage` file for an AppImage.
  final String path;
  final int? uid;
  final String cgroup;
  final String? flatpak;
  final String? snap;
  bool online = false;

  /// Started by the desktop session itself (its services), not by the user.
  bool get sessionService {
    final unit = _lastSegment(cgroup);
    return cgroup.contains('/session.slice/') ||
        cgroup.contains('/background.slice/') ||
        cgroup.startsWith('/system.slice/') ||
        (unit.endsWith('.service') && !unit.startsWith('app-'));
  }
}

int? _uidOf(String pid) {
  try {
    final line = File('/proc/$pid/status').readAsLinesSync().firstWhere((l) => l.startsWith('Uid:'));
    return int.tryParse(line.split(RegExp(r'\s+'))[1]);
  } catch (_) {
    return null;
  }
}

String _readText(String path) {
  try {
    return File(path).readAsStringSync();
  } catch (_) {
    return '';
  }
}

/// Every running program: own processes by their real program; other users' (root) only when their command
/// line names an existing program, since `/proc/<pid>/exe` is closed to us.
List<_Process> _listProcesses() {
  final out = <_Process>[];
  final socketOwners = <String, List<_Process>>{};
  for (final entry in Directory('/proc').listSync()) {
    final pid = _lastSegment(entry.path);
    if (int.tryParse(pid) == null) continue;
    String? path;
    try {
      path = Link('/proc/$pid/exe').targetSync();
    } catch (_) {
      final argv0 = _readText('/proc/$pid/cmdline').split('\x00').first;
      if (argv0.startsWith('/') && File(argv0).existsSync()) path = argv0;
    }
    if (path == null || path.isEmpty) continue; // kernel threads
    // an updated program still running from its old, deleted file
    if (path.endsWith(' (deleted)')) path = path.substring(0, path.length - 10);
    final cgroup = _readText('/proc/$pid/cgroup').split('\n').firstWhere((l) => l.startsWith('0::'), orElse: () => '');
    final cg = cgroup.isEmpty ? '' : cgroup.substring(3);
    String? flatpak;
    final info = _readText('/proc/$pid/root/.flatpak-info');
    if (info.isNotEmpty) {
      flatpak = RegExp(r'^\[Application\][^\[]*?^name=(.+)$', multiLine: true).firstMatch(info)?[1]?.trim();
    }
    flatpak ??= RegExp(r'/app-flatpak-(.+?)-\d+\.scope$').firstMatch(cg)?[1];
    final snap = RegExp(r'/snap\.([^.]+)\.[^/]+\.(scope|service)$').firstMatch(cg)?[1];
    if (path.startsWith('/tmp/.mount_')) {
      final appImage = _readText(
        '/proc/$pid/environ',
      ).split('\x00').where((v) => v.startsWith('APPIMAGE=')).firstOrNull;
      if (appImage != null) path = appImage.substring(9);
    }
    final p = _Process(int.parse(pid), path, _uidOf(pid), cg, flatpak, snap);
    out.add(p);
    try {
      for (final fd in Directory('/proc/$pid/fd').listSync(followLinks: false)) {
        try {
          final target = Link(fd.path).targetSync();
          if (target.startsWith('socket:[')) {
            socketOwners.putIfAbsent(target.substring(8, target.length - 1), () => []).add(p);
          }
        } catch (_) {}
      }
    } catch (_) {} // another user's process
  }
  for (final inode in _onlineSocketInodes()) {
    for (final p in socketOwners[inode] ?? const <_Process>[]) {
      p.online = true;
    }
  }
  return out;
}

/// Socket inodes of established TCP connections to a non-loopback address (IPv4 and IPv6).
Set<String> _onlineSocketInodes() {
  final out = <String>{};
  for (final file in ['/proc/net/tcp', '/proc/net/tcp6']) {
    for (final line in _readText(file).split('\n').skip(1)) {
      final cols = line.trim().split(RegExp(r'\s+'));
      if (cols.length < 10 || cols[3] != '01') continue; // 01 = ESTABLISHED
      final remote = cols[2].split(':').first;
      // addresses are little-endian hex words: 127.x.x.x ends in 7F, ::1 is 0…01000000, ::ffff:127.x ends in 7F
      final loopback = remote.length == 8
          ? remote.endsWith('7F')
          : remote == '00000000000000000000000001000000' ||
                (remote.startsWith('0000000000000000FFFF0000') && remote.endsWith('7F'));
      if (!loopback && cols[9] != '0') out.add(cols[9]);
    }
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------
// merging and naming
// ---------------------------------------------------------------------------------------------------

/// Joins drafts whose folders nest (`/opt/google/chrome/nacl` into `/opt/google/chrome`) and picks each name.
List<DesktopApp> _merge(List<_Draft> drafts) {
  drafts.sort((a, b) => (a.root?.length ?? 1 << 20).compareTo(b.root?.length ?? 1 << 20));
  final kept = <_Draft>[];
  for (final d in drafts) {
    final parent = d.root == null || d.isPackage
        ? null
        : kept.where((k) => k.root != null && !k.isPackage && d.root!.startsWith('${k.root!}/')).firstOrNull;
    if (parent == null) {
      kept.add(d);
      continue;
    }
    for (final MapEntry(key: source, value: names) in d.names.entries) {
      parent.names.putIfAbsent(source, () => []).addAll(names.where((n) => !parent.names[source]!.contains(n)));
    }
    parent.exePaths.addAll(d.exePaths);
    parent.iconSource ??= d.iconSource;
  }
  final apps = [
    for (final d in kept)
      DesktopApp(
        keys: [d.key],
        name: _pickName(d),
        roots: {if (d.root != null) d.root!},
        exePaths: d.exePaths,
        matchNames: const {},
        sources: d.names.keys.toSet(),
        iconSource: d.iconSource ?? _mainExe(d),
      ),
  ];
  return _joinSameName(apps)..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// Installs with the same name are one app (a .deb and a Snap of the same browser). The best-known place
/// leads (a Flatpak/Snap, then one with a menu entry) and gives the name, the main key and the icon.
List<DesktopApp> _joinSameName(List<DesktopApp> apps) {
  int rank(DesktopApp a) => a.key.startsWith('flatpak:') || a.key.startsWith('snap:')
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
            matchNames: const {},
            sources: {for (final a in g) ...a.sources},
            iconSource: g.map((a) => a.iconSource).nonNulls.firstOrNull,
          );
        }(),
  ];
}

/// A file or folder name without its version and platform tail (`Obsidian-1.5.3.AppImage` -> `Obsidian`,
/// `node-v20.1.0-linux-x64` -> `node`).
String _bareName(String name) => name
    .replaceAll(RegExp(r'\.appimage$', caseSensitive: false), '')
    .replaceAll(RegExp(r'[-_ ](v?\d+(\.\d+)+|x86_64|amd64|aarch64|arm64|linux).*$', caseSensitive: false), '');

/// The draft's id-like name: a Snap's or Flatpak's id, or its root folder's name.
String? _folderName(_Draft d) {
  if (d.key.startsWith('snap:')) return d.key.substring(5);
  if (d.key.startsWith('flatpak:')) return d.key.substring(8).split('.').last;
  return d.root == null ? null : _bareName(_lastSegment(d.root!));
}

/// The program named like its folder is the main one (`/opt/foo/foo`), else the first by name.
String? _mainExe(_Draft d) {
  final folder = _folderName(d);
  return d.exePaths.where((e) => _lastSegment(e) == folder).firstOrNull ?? (d.exePaths.toList()..sort()).firstOrNull;
}

/// Menu names first (common words of all, "LibreOffice Writer" + "LibreOffice Calc" -> "LibreOffice"), then
/// the folder's or package's name, then the program's.
String _pickName(_Draft d) {
  final names = d.names[DesktopAppSource.store] ?? d.names[DesktopAppSource.startMenu] ?? const [];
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
  if (folder != null && folder.isNotEmpty) return folder;
  final main = _mainExe(d);
  return main == null ? d.key : _bareName(_lastSegment(main));
}

// ---------------------------------------------------------------------------------------------------
// icons
// ---------------------------------------------------------------------------------------------------

/// Icon theme folders that may hold an app icon, best first for [size]: the user's theme and the themes it
/// inherits, then hicolor (where apps put their own icons); in each theme PNG folders closest in size, then
/// scalable (SVG) ones. Last comes `/usr/share/pixmaps`.
List<String> _iconSearchDirs(int size) {
  final bases = <String>{
    '$_home/.icons',
    for (final d in _dataDirs) '$d/icons',
  }.where((b) => Directory(b).existsSync()).toList();

  final themes = <String>[];
  void addTheme(String name) {
    if (name.isEmpty || themes.contains(name)) return;
    themes.add(name);
    for (final b in bases) {
      final index = _readDesktopEntryGroup('$b/$name/index.theme', 'Icon Theme');
      if (index == null) continue;
      for (final parent in (index['Inherits'] ?? '').split(',')) {
        addTheme(parent.trim());
      }
      break;
    }
  }

  addTheme(_currentIconTheme() ?? '');
  addTheme('hicolor');

  final out = <String>[];
  for (final theme in themes) {
    // the theme's folders from its index, each with its size
    final dirs = <(String, int, bool)>[]; // (sub folder, size, scalable)
    for (final b in bases) {
      final file = File('$b/$theme/index.theme');
      if (!file.existsSync()) continue;
      final groups = _readIniGroups(file.path);
      final main = groups['Icon Theme'] ?? const {};
      for (final sub in {...(main['Directories'] ?? '').split(','), ...(main['ScaledDirectories'] ?? '').split(',')}) {
        final g = groups[sub.trim()];
        if (g == null) continue;
        final scale = int.tryParse(g['Scale'] ?? '1') ?? 1;
        if (scale != 1) continue;
        dirs.add((sub.trim(), int.tryParse(g['Size'] ?? '') ?? 0, g['Type'] == 'Scalable'));
      }
      break;
    }
    if (dirs.isEmpty) {
      // a theme folder with no index (Flatpak's exported hicolor): the usual layout
      for (final s in [16, 22, 24, 32, 48, 64, 96, 128, 256, 512]) {
        dirs.add(('${s}x$s/apps', s, false));
      }
      dirs.add(('scalable/apps', 0, true));
    }
    // PNGs: the smallest at least [size], then the biggest below it; SVGs last
    int score((String, int, bool) d) => d.$3 ? 1 << 20 : (d.$2 >= size ? d.$2 - size : 1 << 16 | (size - d.$2));
    dirs.sort((a, b) => score(a).compareTo(score(b)));
    for (final (sub, _, _) in dirs) {
      for (final b in bases) {
        final dir = '$b/$theme/$sub';
        if (!out.contains(dir) && Directory(dir).existsSync()) out.add(dir);
      }
    }
  }
  out.add('/usr/share/pixmaps');
  return out;
}

/// The desktop's icon theme: GNOME's setting, else GTK's or KDE's config file.
String? _currentIconTheme() {
  try {
    final r = Process.runSync('gsettings', ['get', 'org.gnome.desktop.interface', 'icon-theme']);
    final name = (r.stdout as String).trim().replaceAll("'", '');
    if (r.exitCode == 0 && name.isNotEmpty && (_env['XDG_CURRENT_DESKTOP'] ?? '').toUpperCase() != 'KDE') return name;
  } catch (_) {}
  final kde = _readDesktopEntryGroup('$_home/.config/kdeglobals', 'Icons')?['Theme'];
  if (kde != null) return kde;
  for (final gtk in ['gtk-4.0', 'gtk-3.0']) {
    final name = _readDesktopEntryGroup('$_home/.config/$gtk/settings.ini', 'Settings')?['gtk-icon-theme-name'];
    if (name != null) return name;
  }
  return null;
}

Map<String, Map<String, String>> _readIniGroups(String path) {
  final out = <String, Map<String, String>>{};
  Map<String, String>? group;
  for (final line in _readText(path).split('\n')) {
    final t = line.trim();
    if (t.startsWith('[') && t.endsWith(']')) {
      group = out.putIfAbsent(t.substring(1, t.length - 1), () => {});
    } else if (group != null && t.contains('=') && !t.startsWith('#')) {
      final eq = t.indexOf('=');
      group.putIfAbsent(t.substring(0, eq).trim(), () => t.substring(eq + 1).trim());
    }
  }
  return out;
}

Map<String, String>? _readDesktopEntryGroup(String path, String group) => _readIniGroups(path)[group];

/// Finds the icon file for [source]: a desktop entry's `Icon` (a theme name or a file), or a program's path
/// (its file name is tried as a theme icon name). Returns a PNG (resized to [size]) or the SVG's bytes.
(Uint8List?, Uint8List?) _findIcon(String source, int size, List<String> dirs) {
  String? file;
  if (source.startsWith('/') && RegExp(r'\.(png|svg|jpe?g)$', caseSensitive: false).hasMatch(source)) {
    if (File(source).existsSync()) file = source;
  } else {
    final name = source.startsWith('/')
        ? _bareName(_lastSegment(source))
        : source.replaceAll(RegExp(r'\.(png|svg|xpm)$'), '');
    if (name.isEmpty) return (null, null);
    for (final dir in dirs) {
      for (final ext in ['png', 'svg']) {
        if (File('$dir/$name.$ext').existsSync()) {
          file = '$dir/$name.$ext';
          break;
        }
      }
      if (file != null) break;
    }
  }
  if (file == null) return (null, null);
  final bytes = File(file).readAsBytesSync();
  if (file.toLowerCase().endsWith('.svg')) return (null, bytes);
  final image = img.decodeImage(bytes);
  if (image == null) return (null, null);
  if (image.width == size && image.height == size && file.toLowerCase().endsWith('.png')) return (bytes, null);
  return (
    img.encodePng(img.copyResize(image, width: size, height: size, interpolation: img.Interpolation.average)),
    null,
  );
}

/// Draws an SVG icon (most GNOME apps ship only SVG) to a [size] PNG with flutter_svg, centered. It needs the
/// Flutter engine, so it runs on the calling isolate.
Future<Uint8List?> _svgToPng(Uint8List svg, int size) async {
  try {
    final info = await vg.loadPicture(SvgBytesLoader(svg), null);
    final w = info.size.width;
    final h = info.size.height;
    final scale = w <= 0 || h <= 0 ? 1.0 : size / (w > h ? w : h);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..translate((size - w * scale) / 2, (size - h * scale) / 2)
      ..scale(scale)
      ..drawPicture(info.picture);
    info.picture.dispose();
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
