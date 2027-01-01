import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/http_client/github_download.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/features/app_update/data/deb_installer.dart';
import 'package:hiddify/features/app_update/model/install_kind.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/native_abi.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_updater.g.dart';

/// How this copy of the app was installed (InstallKind.detect).
@Riverpod(keepAlive: true)
InstallKind installKind(Ref ref) => InstallKind.detect(ref.watch(appInfoProvider).requireValue.release);

/// Where an update stands once the user asked for it.
sealed class AppUpdaterState {
  const AppUpdaterState();
}

class AppUpdaterIdle extends AppUpdaterState {
  const AppUpdaterIdle();
}

/// [progress] from 0 to 1; null while the size is not known yet.
class AppUpdaterDownloading extends AppUpdaterState {
  const AppUpdaterDownloading(this.progress);
  final double? progress;
}

/// The installer runs, or a file downloaded before is checked for it; on desktop the app quits
/// for the installer.
class AppUpdaterInstalling extends AppUpdaterState {
  const AppUpdaterInstalling();
}

/// The update is downloaded and its installer starts without downloading it again: the installer
/// was closed without installing, the app was in the background when the download ended (Android
/// does not let an app there open it), or the dialog found the file of this release downloaded
/// before. Installing [file] checks its SHA-256 first.
class AppUpdaterReady extends AppUpdaterState {
  const AppUpdaterReady(this.file);
  final File file;
}

/// Android asks the user to let this app install apps first; the settings page is open. [file] is
/// the verified download, installed as soon as the user comes back with the permission.
class AppUpdaterNeedsPermission extends AppUpdaterState {
  const AppUpdaterNeedsPermission(this.file);
  final File file;
}

class AppUpdaterFailed extends AppUpdaterState {
  const AppUpdaterFailed(this.error);
  final Object error;
}

/// Downloads the update for this install and starts its installer: the APK for the device, the
/// Windows setup, the AppImage (which takes the running one's place) or the macOS disk image;
/// the Debian package it installs itself (DebInstaller). Other installs, and a release without the
/// file, open the release page.
///
/// A download that breaks is continued by the next one: the core keeps what came beside the file
/// (`<file>.part`) and asks the server only for the rest. Each release has a folder named by its
/// SHA-256, so only the same file is continued, and the folders of other releases are removed.
@Riverpod(keepAlive: true)
class AppUpdater extends _$AppUpdater with AppLogger {
  static const _platform = MethodChannel('com.hiddify.app/platform');

  /// The link to the app that the Debian package makes.
  static const _debExecutable = '/usr/bin/hiddify';

  CancelToken? _cancel;
  AppLifecycleListener? _resumeListener;

  @override
  AppUpdaterState build() {
    ref.onDispose(_stopWaitingForResume);
    return const AppUpdaterIdle();
  }

  /// Updates to [release]; false when this install can not, and the release page should open.
  Future<bool> update(RemoteVersionEntity release) async {
    if (state is AppUpdaterDownloading || state is AppUpdaterInstalling) return true;
    // the APK is already here: only the installer has to start again
    if (state case AppUpdaterNeedsPermission(:final file) when file.existsSync()) {
      await _retryInstall(file);
      return true;
    }
    final kind = ref.read(installKindProvider);
    // busy before the first await: a second tap meanwhile must not start a second download (both
    // writing the same .part) or a second installer
    final before = state;
    state = before is AppUpdaterReady ? const AppUpdaterInstalling() : const AppUpdaterDownloading(null);
    try {
      final asset = await _assetFor(kind, release);
      if (asset == null) {
        state = before;
        return false;
      }
      _stopWaitingForResume();
      final file = await _download(kind, asset);
      state = const AppUpdaterInstalling();
      await _install(kind, file);
      return true;
    } catch (error, stackTrace) {
      if (error is DioException && CancelToken.isCancel(error)) {
        state = const AppUpdaterIdle();
        return true;
      }
      loggy.warning("could not update to ${release.version}", error, stackTrace);
      state = AppUpdaterFailed(error);
      return true;
    }
  }

  /// Shows [release] as ready to install when its file was downloaded whole before, e.g. by a run
  /// of the app that the system ended since. Only its size is checked here; its SHA-256 when the
  /// user installs it.
  Future<void> findDownloaded(RemoteVersionEntity release) async {
    if (state is! AppUpdaterIdle && state is! AppUpdaterReady) return;
    final kind = ref.read(installKindProvider);
    final asset = await _assetFor(kind, release);
    final file = asset == null || _digestOf(asset) == null ? null : await _fileFor(kind, asset);
    // ready from an earlier release (its installer was opened and closed): not this release's
    // file, whose folder is named by its own SHA-256
    if (state case AppUpdaterReady(file: final ready) when ready.path != file?.path) reset();
    if (asset == null || file == null) return;
    try {
      if (!file.existsSync() || (asset.size > 0 && await file.length() != asset.size)) return;
    } on FileSystemException {
      return;
    }
    if (state is AppUpdaterIdle) state = AppUpdaterReady(file);
  }

  /// Where the user can download [release] with another app: the file for this install, else the
  /// release page.
  Future<String> downloadLink(RemoteVersionEntity release) async =>
      (await _assetFor(ref.read(installKindProvider), release))?.url ?? release.url;

  /// Opens the installer an earlier run waited for the permission to open. Android 11 ends the app
  /// when the user gives that permission, and what waited for it in memory went with it: the app
  /// started anew on its home page (hiddify-app#3125). Called once at the start, and the note is
  /// used once, whatever comes of it.
  Future<void> resumeInstall() async {
    if (ref.read(installKindProvider) != InstallKind.androidApk) return;
    final note = _pendingInstall.read();
    if (note.isEmpty) return;
    await _pendingInstall.write('');
    // of another version of the app: it was updated since
    if (!note.startsWith(_pendingInstallPrefix)) return;
    final file = File(note.substring(_pendingInstallPrefix.length));
    try {
      // without the permission, or with the cache emptied since, the next check offers the update
      final allowed = await _platform.invokeMethod<bool>('can_install_apks');
      if (allowed != true || !file.existsSync() || state is! AppUpdaterIdle) return;
      state = const AppUpdaterInstalling();
      // its folder is named by its SHA-256 (_fileFor)
      if (await _matches(file, 0, 'sha256:${p.basename(file.parent.path)}')) {
        await _install(InstallKind.androidApk, file);
      } else {
        state = const AppUpdaterIdle();
      }
    } catch (error, stackTrace) {
      loggy.warning("could not go on with the update", error, stackTrace);
      state = const AppUpdaterIdle(); // no dialog is open to show a failure
    }
  }

  /// The verified download whose installer waits for the permission: the version of the app that
  /// downloaded it ([_pendingInstallPrefix]) and its path; empty for none.
  PreferencesEntry<String, dynamic> get _pendingInstall => PreferencesEntry(
    preferences: ref.read(sharedPreferencesProvider).requireValue,
    key: 'pending_update_install',
    defaultValue: '',
  );

  String get _pendingInstallPrefix => '${ref.read(appInfoProvider).requireValue.presentVersion}\n';

  void cancel() => _cancel?.cancel();

  void reset() {
    _stopWaitingForResume();
    state = const AppUpdaterIdle();
  }

  Future<void> _retryInstall(File file) async {
    try {
      state = const AppUpdaterInstalling();
      await _install(InstallKind.androidApk, file);
    } catch (error, stackTrace) {
      loggy.warning("could not start the installer", error, stackTrace);
      state = AppUpdaterFailed(error);
    }
  }

  /// Back from the settings page with the permission given, the installer starts by itself.
  void _waitForPermission(File file) {
    _stopWaitingForResume();
    _resumeListener = AppLifecycleListener(
      onResume: () async {
        if (state is! AppUpdaterNeedsPermission) return _stopWaitingForResume();
        final allowed = await _platform.invokeMethod<bool>('can_install_apks').catchError((_) => false);
        if (allowed != true || state is! AppUpdaterNeedsPermission) return;
        _stopWaitingForResume();
        await _retryInstall(file);
      },
    );
  }

  /// The download ended while the app was in the background, where Android does not open the
  /// installer for it: the call seemed to work, and the dialog offered "Update now" again
  /// (hiddify-app#2956). The installer opens when the user comes back.
  void _installOnResume(File file) {
    _stopWaitingForResume();
    state = AppUpdaterReady(file);
    _resumeListener = AppLifecycleListener(
      onResume: () async {
        _stopWaitingForResume();
        if (state case AppUpdaterReady(file: final ready) when ready.path == file.path && file.existsSync()) {
          await _retryInstall(file);
        }
      },
    );
  }

  void _stopWaitingForResume() {
    _resumeListener?.dispose();
    _resumeListener = null;
  }

  Future<ReleaseAsset?> _assetFor(InstallKind kind, RemoteVersionEntity release) async {
    if (!kind.installsItself) return null;
    final abis = kind == InstallKind.androidApk ? await _supportedAbis() : const <String>[];
    return kind.assetIn(release, abis: abis, arm64: isLinuxArm64);
  }

  static String? _digestOf(ReleaseAsset asset) {
    final digest = asset.digest;
    if (digest == null || digest.length != 71 || !RegExp(r'^sha256:[0-9a-fA-F]{64}$').hasMatch(digest)) return null;
    return digest;
  }

  /// Where [asset] is downloaded: in a folder named by its SHA-256, inside an `updates` folder only
  /// this app uses, since the downloads of other releases are removed from it. On Android in the
  /// app's cache, which the installer may read (res/xml/update_paths.xml); elsewhere in the app's
  /// own cache folder, not the system's temp folder, which other apps and users share (`/tmp` on
  /// Linux).
  static Future<File> _fileFor(InstallKind kind, ReleaseAsset asset) async {
    final cache = kind == InstallKind.androidApk ? await getTemporaryDirectory() : await getApplicationCacheDirectory();
    final updates = p.join(cache.path, 'updates');
    return File(p.join(updates, _digestOf(asset)!.substring(7).toLowerCase(), asset.name));
  }

  /// Removes what is beside [directory]: the downloads of other releases, whole or broken.
  static Future<void> _removeOtherDownloads(Directory directory) async {
    try {
      await for (final entry in directory.parent.list()) {
        if (!p.equals(entry.path, directory.path)) await entry.delete(recursive: true);
      }
    } on FileSystemException {
      // what can not go now goes with the next download
    }
  }

  Future<File> _download(InstallKind kind, ReleaseAsset asset) async {
    final digest = _digestOf(asset);
    if (digest == null) {
      throw StateError('${asset.name}: the release has no valid SHA-256 digest; the update was not downloaded.');
    }
    final file = await _fileFor(kind, asset);
    await file.parent.create(recursive: true);
    await _removeOtherDownloads(file.parent);
    if (file.existsSync()) {
      // downloaded before and not installed yet: checked, not downloaded again
      state = const AppUpdaterInstalling();
      if (await _matches(file, asset.size, digest)) return file;
      await file.delete();
    }
    state = const AppUpdaterDownloading(null);
    final cancel = _cancel = CancelToken();
    // in the core, which tries a mirror (the user's GitHub proxy) where GitHub is blocked, and
    // continues what an earlier download left
    final DownloadFileProgress result;
    try {
      result = await ref
          .read(hiddifyCoreServiceProvider)
          .downloadFile(
            asset.url,
            file.path,
            userAgent: ref.read(httpClientProvider).userAgent,
            cancel: cancel.whenCancel.then((_) {}),
            httpsMirrorOnly: true,
            onProgress: (received, total) {
              final size = total > 0 ? total : asset.size;
              state = AppUpdaterDownloading(size > 0 ? (received / size).clamp(0, 1) : null);
            },
          );
    } catch (_) {
      // the call ends with a gRPC cancel; the user's cancel is told as before
      if (cancel.cancelError case final cancellation?) throw cancellation;
      rethrow;
    }
    if (cancel.cancelError case final cancellation?) throw cancellation;
    if (result.error != FetchUrlError.FETCH_URL_ERROR_NONE || result.statusCode < 200 || result.statusCode > 299) {
      final detail = result.error == FetchUrlError.FETCH_URL_ERROR_NONE
          ? 'HTTP ${result.statusCode}'
          : '${result.error.name}: ${result.errorDetail}';
      // no answer at all, or a refusal or server error after the mirrors: GitHub is blocked here
      final code = result.statusCode;
      if (result.error != FetchUrlError.FETCH_URL_ERROR_NONE || code == 403 || code == 429 || code == 451 || code >= 500) {
        throw GithubUnreachable(detail);
      }
      throw Exception('${asset.name}: $detail');
    }
    final length = await file.length();
    if (asset.size > 0 && length != asset.size) {
      await file.delete();
      throw Exception("${asset.name}: got $length of ${asset.size} bytes");
    }
    // Stream the artifact so verifying an AppImage/APK does not load it all into memory.
    final actualDigest = await sha256.bind(file.openRead()).first;
    if (_cancel?.cancelError case final cancellation?) throw cancellation;
    if (actualDigest.toString() != digest.substring(7).toLowerCase()) {
      await file.delete();
      throw StateError('${asset.name}: SHA-256 verification failed; the update was not installed.');
    }
    return file;
  }

  static Future<bool> _matches(File file, int size, String digest) async {
    try {
      if (size > 0 && await file.length() != size) return false;
      final actual = await sha256.bind(file.openRead()).first;
      return actual.toString() == digest.substring(7).toLowerCase();
    } on FileSystemException {
      return false;
    }
  }

  Future<void> _install(InstallKind kind, File file) async {
    switch (kind) {
      case InstallKind.androidApk:
        if (WidgetsBinding.instance.lifecycleState case final lifecycle?
            when lifecycle != AppLifecycleState.resumed && lifecycle != AppLifecycleState.inactive) {
          return _installOnResume(file);
        }
        final started = await _platform.invokeMethod<String>('install_apk', file.path);
        if (started == 'store') throw StateError("Google Play installed this copy; it updates it.");
        if (started == 'permission') {
          state = AppUpdaterNeedsPermission(file);
          _waitForPermission(file);
          await _pendingInstall.write('$_pendingInstallPrefix${file.path}'); // see resumeInstall
        } else {
          await _pendingInstall.write('');
          // closed without installing, the installer opens again from here, without a download
          state = AppUpdaterReady(file);
        }
      case InstallKind.windowsSetup:
        // the setup closes the app itself (CloseApplications=force) and installs over it
        await Process.start(file.path, const [], mode: ProcessStartMode.detached);
        await _quit();
      case InstallKind.linuxAppImage:
        final running = Platform.environment['APPIMAGE']!;
        // next to the running AppImage, so taking its place is a rename on one file system
        final next = File('$running.new');
        await file.copy(next.path);
        await Process.run('chmod', ['755', next.path]);
        await next.rename(running);
        await ref.read(restartIntoProvider)(running);
      case InstallKind.linuxDeb:
        // its folder is named by its SHA-256 (_fileFor)
        switch (await ref.read(debInstallerProvider).install(file, p.basename(file.parent.path))) {
          case DebInstallResult.installed:
            await ref.read(restartIntoProvider)(_debExecutable);
          case DebInstallResult.refused:
            state = AppUpdaterReady(file);
          case DebInstallResult.unavailable:
            await Process.start('xdg-open', [file.path], mode: ProcessStartMode.detached);
            state = AppUpdaterReady(file);
        }
      case InstallKind.macOS:
        await Process.start('open', [file.path], mode: ProcessStartMode.detached);
        state = AppUpdaterReady(file);
      case InstallKind.store || InstallKind.windowsPortable || InstallKind.linuxOther:
        throw StateError("$kind does not install itself");
    }
  }

  Future<List<String>> _supportedAbis() async {
    try {
      return await _platform.invokeListMethod<String>('supported_abis') ?? const [];
    } on PlatformException {
      return const [];
    }
  }

  Future<void> _quit() => ref.read(windowNotifierProvider.notifier).exit();
}
