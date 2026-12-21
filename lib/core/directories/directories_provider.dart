import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'directories_provider.g.dart';

@Riverpod(keepAlive: true)
class AppDirectories extends _$AppDirectories with InfraLogger {
  final _methodChannel = const MethodChannel("com.hiddify.app/platform");

  @override
  Future<Directories> build() async {
    final Directories dirs;
    if (kIsWeb) {
      return (baseDir: Directory("."), workingDir: Directory("."), tempDir: Directory("."));
    }
    if (PlatformUtils.isIOS) {
      final paths = await _methodChannel.invokeMethod<Map>("get_paths");
      loggy.debug("paths: $paths");
      dirs = (
        baseDir: Directory(paths?["base"]! as String),
        workingDir: Directory(paths?["working"]! as String),
        tempDir: Directory(paths?["temp"]! as String),
      );
    } else if (await portableDirectory() case final portableDir?) {
      dirs = (baseDir: portableDir, workingDir: portableDir, tempDir: await getTemporaryDirectory());
    } else {
      final baseDir = await getApplicationSupportDirectory();
      final workingDir = PlatformUtils.isAndroid ? await _getAndroidWorkingDirectory() : baseDir;
      final tempDir = await getTemporaryDirectory();
      dirs = (baseDir: baseDir, workingDir: workingDir, tempDir: tempDir);
    }

    if (!dirs.baseDir.existsSync()) {
      await dirs.baseDir.create(recursive: true);
    }
    if (!dirs.workingDir.existsSync()) {
      await dirs.workingDir.create(recursive: true);
    }

    return dirs;
  }

  static Future<Directory> _getAndroidWorkingDirectory() async {
    try {
      final extDir = await getExternalStorageDirectory();
      if (extDir == null) return await getApplicationDocumentsDirectory();
      if (extDir.existsSync()) return extDir;
      await extDir.create(recursive: true);
      return extDir;
    } catch (_) {}
    return getApplicationDocumentsDirectory();
  }

  static Future<Directory> getDatabaseDirectory() async {
    if (kIsWeb) {
      return Directory(".");
    }
    if (PlatformUtils.isIOS || PlatformUtils.isMacOS) {
      return await getLibraryDirectory();
    } else if (await portableDirectory() case final portableDir?) {
      return portableDir;
    } else if (PlatformUtils.isWindows || PlatformUtils.isLinux) {
      return await getApplicationSupportDirectory();
    }
    return await getApplicationDocumentsDirectory();
  }

  static Future<Directory?>? _portableDirectory;

  /// Where the Windows portable zip keeps everything it writes, or null for other builds and when
  /// that folder can not be written (the zip unpacked under Program Files): the app then uses the
  /// installed build's folders, as before.
  static Future<Directory?> portableDirectory() => _portableDirectory ??= _resolvePortableDirectory();

  static Future<Directory?> _resolvePortableDirectory() async {
    if (!PlatformUtils.isWindows || !Environment.isPortable) return null;
    final dir = Directory(portableDataPath(p.dirname(Platform.resolvedExecutable)));
    return await checkDirectoryAccess(dir) ? dir : null;
  }

  /// The portable zip unpacks to `Hiddify\app\Hiddify.exe` and keeps its data in `Hiddify\data`,
  /// beside the app folder, so a new release replaces `app` and keeps the data. Zips before that
  /// held the executable at the top, with the data in `hiddify_portable_data` next to it; such a
  /// folder is still used as it is, and one beside a new `app` folder (the new zip unpacked over
  /// the old one) is renamed to `data`.
  ///
  /// The older zip's top folder also held Flutter's own `data` folder (`flutter_assets`,
  /// `icudtl.dat`, `app.so`), which unpacking the new zip over it leaves behind: that one is not
  /// the user's data, so it is moved aside first.
  @visibleForTesting
  static String portableDataPath(String exeDir) {
    // The old flat layout is known by its data folder, whatever the folder of the executable is
    // called: one kept in a folder named "app" is not the new layout.
    final besideExe = p.join(exeDir, _legacyPortableDataName);
    if (p.basename(exeDir).toLowerCase() != 'app' || Directory(besideExe).existsSync()) return besideExe;
    final root = p.dirname(exeDir);
    final data = Directory(p.join(root, 'data'));
    final legacy = Directory(p.join(root, _legacyPortableDataName));
    try {
      if (_isFlutterDataFolder(data)) {
        data.renameSync(p.join(root, 'data.old-app-${DateTime.now().millisecondsSinceEpoch}'));
      }
      if (!data.existsSync() && legacy.existsSync()) legacy.renameSync(data.path);
    } on FileSystemException {
      // in use or read-only: keep the user's data where it is rather than start empty
      if (legacy.existsSync()) return legacy.path;
    }
    return data.path;
  }

  /// The engine's folder of the older zip, never one the app writes its data into.
  static bool _isFlutterDataFolder(Directory dir) => Directory(p.join(dir.path, 'flutter_assets')).existsSync();

  static const _legacyPortableDataName = 'hiddify_portable_data';

  static Future<bool> checkDirectoryAccess(Directory dir) async {
    final testFile = File(p.join(dir.path, 'access_test.txt'));

    try {
      if (!await dir.exists()) await dir.create(recursive: true);
      await testFile.writeAsString('Testing write permission...');
      await testFile.readAsString();
      await testFile.delete();
      return true;
    } catch (_) {
      return false;
    }
  }
}
