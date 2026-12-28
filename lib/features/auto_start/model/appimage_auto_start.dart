import 'dart:io';

import 'package:path/path.dart' as p;

const _env = '/usr/bin/env';

/// The `Exec` value that starts the AppImage file [appImage] from a desktop entry.
///
/// Quoted as linux/packaging/appimage/AppRun quotes it: `Exec` quoting is decoded after the entry's
/// own string escapes, so both layers are escaped, and a percent sign is kept apart from a field
/// code. `env` is the program, as GIO looks for that path before it reads `%%`.
String appImageExec(String appImage) {
  final escaped = appImage
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('`', r'\`')
      .replaceAll(r'$', r'\$')
      .replaceAll(r'\', r'\\')
      .replaceAll('%', '%%')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
  return '$_env "$escaped"';
}

/// The AppImage file that [executable] runs from, null when it is in none.
///
/// `APPIMAGE` alone does not say so: a program that an AppImage starts (an editor, a terminal) inherits that
/// one's variables. Its `APPDIR` is where the AppImage is mounted, which holds only its own programs.
String? runningAppImage(Map<String, String> environment, String executable) {
  final appImage = environment['APPIMAGE'] ?? '';
  final appDir = environment['APPDIR'] ?? '';
  if (appImage.isEmpty || appDir.isEmpty) return null;
  var mount = appDir;
  try {
    // as the path of the executable is, when the temporary folder is a link
    mount = Directory(appDir).resolveSymbolicLinksSync();
  } on FileSystemException {
    // as it is named
  }
  return p.isWithin(mount, executable) ? appImage : null;
}

/// The auto start entry of [appName], where launch_at_startup keeps it on Linux.
File linuxAutoStartEntry(String appName) =>
    File(p.join(Platform.environment['HOME'] ?? '', '.config', 'autostart', '$appName.desktop'));

/// Whether the auto start [entry] has to be written again by the AppImage that [exec] starts.
///
/// Older versions wrote [executable], the program inside the AppImage's temporary mount, which is gone
/// once the app closes: the switch stayed on and nothing started at login. An entry of an AppImage that
/// was moved or replaced follows the one that runs. One of an installed copy, or changed by the user, stays.
bool isStaleAppImageEntry(String entry, {required String exec, required String executable}) {
  final current = RegExp(r'^Exec=(.*)$', multiLine: true).firstMatch(entry)?.group(1)?.trim();
  if (current == null || current == exec) return false;
  if (current.startsWith('$_env "/') && current.endsWith('"')) return true;
  if (!p.isAbsolute(current) || p.basename(current) != p.basename(executable)) return false;
  return p.isWithin(p.dirname(executable), current) || !File(current).existsSync();
}
