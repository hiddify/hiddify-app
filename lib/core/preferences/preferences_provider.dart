import 'dart:io';

import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/file_preferences_store.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

part 'preferences_provider.g.dart';

@Riverpod(keepAlive: true)
Future<SharedPreferences> sharedPreferences(Ref ref) async {
  final logger = appLogger('preferences');
  SharedPreferences? sharedPreferences;

  logger.debug("initializing preferences");
  try {
    if (PlatformUtils.isWindows && Environment.isPortable) {
      SharedPreferences.setPrefix(_portablePrefix);
      if (await AppDirectories.portableDirectory() case final portableDir?) {
        SharedPreferencesStorePlatform.instance = FilePreferencesStore.open(
          portableDir,
          migrateFrom: _installedWindowsPreferences(),
          migratePrefix: _portablePrefix,
        );
      }
    }
    sharedPreferences = await SharedPreferences.getInstance();
  } catch (e) {
    logger.error("error initializing preferences", e);
    if (!PlatformUtils.isWindows && !PlatformUtils.isLinux) {
      rethrow;
    }
    // The portable copy has a file of its own: whatever is wrong with it, the installed app's is left alone.
    // https://github.com/flutter/flutter/issues/89211
    if (!(PlatformUtils.isWindows && Environment.isPortable)) {
      final directory = await getApplicationSupportDirectory();
      FilePreferencesStore.putAsideBroken(File(p.join(directory.path, FilePreferencesStore.fileName)));
    }
  }

  return sharedPreferences ??= await SharedPreferences.getInstance();
}

/// The portable zip once kept its settings in the installed build's file, under this prefix; they
/// now live in its own folder, and the prefix stays so that move needs no renaming.
const _portablePrefix = 'portable.';

/// The file the Windows plugin writes (path_provider_windows: `%APPDATA%\<CompanyName>\<ProductName>`
/// from windows/runner/Runner.rc). Built here because asking path_provider for it creates the folder.
File? _installedWindowsPreferences() {
  final appData = Platform.environment['APPDATA'];
  if (appData == null) return null;
  return File(p.join(appData, 'Hiddify', 'hiddify', FilePreferencesStore.fileName));
}
