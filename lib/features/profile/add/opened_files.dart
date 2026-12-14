import 'package:flutter/services.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/profile/add/opened_file_reader.dart';
import 'package:hiddify/features/profile/add/profile_files.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'opened_files.g.dart';

/// Takes the files the system opened with the app and offers to add them as profiles, after the
/// user confirms: another app can open a file with Hiddify without the user's tap in Hiddify. The
/// files wait in native code until the intro is done and the app's pages are up.
@Riverpod(keepAlive: true)
class OpenedProfileFiles extends _$OpenedProfileFiles with AppLogger {
  bool _taking = false;
  bool _again = false;

  @override
  void build() {
    if (!PlatformUtils.isAndroid && !PlatformUtils.isWindows) return;
    openedFilesChannel.setMethodCallHandler((call) async {
      if (call.method == 'opened') _takeWhenReady();
    });
    ref.onDispose(() => openedFilesChannel.setMethodCallHandler(null));
    ref.listen(Preferences.introCompleted, (_, _) => _takeWhenReady());
    _takeWhenReady();
  }

  /// Takes the files after the next frame, when the root navigator a sheet opens on is there.
  void _takeWhenReady([int frames = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!ref.mounted || !ref.read(Preferences.introCompleted)) return;
      if (rootNavKey.currentContext == null) {
        // the router builds its navigator a few frames after the first one
        if (frames < 100) _takeWhenReady(frames + 1);
        return;
      }
      _take();
    });
    // a post-frame callback waits for a frame, and an idle app draws none
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _take() async {
    if (_taking) {
      // more files came while the user answers about the ones before
      _again = true;
      return;
    }
    _taking = true;
    try {
      final List<ProfileFile> files;
      try {
        files = await openedFilesFrom(await openedFilesChannel.invokeMethod<Object?>('take'));
      } on MissingPluginException {
        return;
      }
      if (files.isEmpty || !ref.mounted) return;
      loggy.debug("the system opened ${files.length} file(s) with the app");
      // a silent start leaves the window in the tray, and the user must see what is asked
      if (PlatformUtils.isDesktop) await ref.read(windowNotifierProvider.notifier).show();
      await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfileFiles(files);
    } catch (e, st) {
      loggy.warning("could not take the files opened with the app", e, st);
    } finally {
      _taking = false;
      if (_again) {
        _again = false;
        _takeWhenReady();
      }
    }
  }
}
