import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/http_client/dio_http_client.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/app_update/data/deb_installer.dart';
import 'package:hiddify/features/app_update/data/github_release_parser.dart';
import 'package:hiddify/features/app_update/model/install_kind.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/app_update/notifier/app_updater.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/native_abi.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _payload = 'trusted update';
const _sha256 = '3e815a6f9d8c44b0c2fc5d26f77545bb0d4378f1693d3dc425e654261f8780fc';

String _assetName(InstallKind kind) =>
    switch (kind) {
      InstallKind.androidApk => 'Hiddify-Android-arm64.apk',
      InstallKind.linuxDeb => 'Hiddify-Debian-${isLinuxArm64 ? 'arm64' : 'x64'}.deb',
      _ => 'Hiddify-Linux-x64.AppImage',
    };

RemoteVersionEntity _release(InstallKind kind, Object? digest, {int size = 14}) => GithubReleaseParser.parse({
  'tag_name': 'v9.9.9',
  'html_url': 'https://github.com/hiddify/hiddify-app/releases/tag/v9.9.9',
  'published_at': '2026-11-01T00:00:00Z',
  'assets': [
    {
      'name': _assetName(kind),
      'browser_download_url': 'https://example.invalid/${_assetName(kind)}',
      'size': size,
      'digest': digest,
    },
  ],
})!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const platform = MethodChannel('com.hiddify.app/platform');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temporary;
  late PathProviderPlatform originalPaths;
  late _DownloadClient client;
  late List<String> installations;
  late List<AppUpdaterState> states;
  late SharedPreferences preferences;
  late bool allowed; // to install apps
  late int pkexecExit;
  late List<String> restarts;
  ProviderContainer? container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    allowed = true;
    pkexecExit = 0;
    restarts = [];
    temporary = await Directory.systemTemp.createTemp('hiddify-update-digest-');
    originalPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _Paths(temporary.path);
    client = _DownloadClient();
    installations = [];
    states = [];
    messenger.setMockMethodCallHandler(platform, (call) async {
      if (call.method == 'supported_abis') return ['arm64-v8a'];
      if (call.method == 'can_install_apks') return allowed;
      if (call.method == 'install_apk') {
        if (!allowed) return 'permission';
        final path = call.arguments as String;
        installations.add(await File(path).readAsString());
        return 'started';
      }
      throw StateError('Unexpected platform method: ${call.method}');
    });
  });

  tearDown(() async {
    container?.dispose();
    container = null;
    messenger.setMockMethodCallHandler(platform, null);
    PathProviderPlatform.instance = originalPaths;
    await temporary.delete(recursive: true);
  });

  /// Where [kind]'s downloads go: the app's cache on Android, its own cache folder elsewhere.
  String updatesOf(InstallKind kind) =>
      kind == InstallKind.androidApk ? '${temporary.path}/updates' : '${temporary.path}/app-cache/updates';

  AppUpdater updater(InstallKind kind, {String version = '6.0.0'}) {
    container = ProviderContainer(
      overrides: [
        installKindProvider.overrideWithValue(kind),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        appInfoProvider.overrideWith(() => _AppInfo(version)),
        httpClientProvider.overrideWithValue(client),
        // the update is downloaded by the core, not by this HTTP client
        hiddifyCoreServiceProvider.overrideWith((ref) => _Core(ref, client)),
        debInstallerProvider.overrideWithValue(DebInstaller(run: (_, arguments) async {
          expect(arguments.last, _sha256);
          installations.add(await File(arguments[arguments.length - 2]).readAsString());
          return ProcessResult(1, pkexecExit, '', 'E: broken');
        })),
        restartIntoProvider.overrideWithValue((executable) async => restarts.add(executable)),
      ],
    );
    container!.listen(appUpdaterProvider, (_, next) => states.add(next));
    return container!.read(appUpdaterProvider.notifier);
  }

  for (final kind in [InstallKind.androidApk, InstallKind.linuxAppImage]) {
    group('$kind', () {
      test('a same-size modified payload is rejected before installation', () async {
        client.payload = 'altered update';
        expect(utf8.encode(client.payload).length, utf8.encode(_payload).length);
        await updater(kind).update(_release(kind, 'sha256:$_sha256'));

        expect(container!.read(appUpdaterProvider), isA<AppUpdaterFailed>());
        expect(states.whereType<AppUpdaterInstalling>(), isEmpty);
        expect(installations, isEmpty);
        expect(client.downloads, 1);
        expect(File('${updatesOf(kind)}/$_sha256/${_assetName(kind)}').existsSync(), isFalse);
      });

      for (final digest in <Object?>[null, '', 'md5:$_sha256', 'sha256:abc', 'sha256:${'z' * 64}', 42]) {
        test('missing or invalid digest ($digest) fails before downloading', () async {
          await updater(kind).update(_release(kind, digest));

          expect(container!.read(appUpdaterProvider), isA<AppUpdaterFailed>());
          expect(states.whereType<AppUpdaterInstalling>(), isEmpty);
          expect(installations, isEmpty);
          expect(client.downloads, 0);
        });
      }
    });
  }

  for (final size in [0, 14]) {
    test('a verified Android payload reaches the installer with declared size $size', () async {
      await updater(InstallKind.androidApk).update(_release(InstallKind.androidApk, 'sha256:$_sha256', size: size));

      expect(container!.read(appUpdaterProvider), isNot(isA<AppUpdaterFailed>()));
      expect(installations, [_payload]);
      expect(client.downloads, 1);
    });
  }

  test('uppercase SHA-256 hexadecimal is accepted', () async {
    await updater(InstallKind.androidApk).update(_release(InstallKind.androidApk, 'sha256:${_sha256.toUpperCase()}'));
    expect(installations, [_payload]);
  });

  test('a valid digest does not bypass a declared-size mismatch', () async {
    await updater(InstallKind.androidApk).update(_release(InstallKind.androidApk, 'sha256:$_sha256', size: 15));
    expect(container!.read(appUpdaterProvider), isA<AppUpdaterFailed>());
    expect(states.whereType<AppUpdaterInstalling>(), isEmpty);
    expect(installations, isEmpty);
  });

  test('asset identity includes the release digest', () {
    final original = _release(InstallKind.androidApk, 'sha256:$_sha256').assets.single;
    final changed = _release(InstallKind.androidApk, 'sha256:${'0' * 64}').assets.single;
    expect(original, isNot(changed));
    expect(original, _release(InstallKind.androidApk, 'sha256:$_sha256').assets.single);
  });

  group('a downloaded update is not downloaded again (hiddify-app#2956)', () {
    final release = _release(InstallKind.androidApk, 'sha256:$_sha256');
    final binding = TestWidgetsFlutterBinding.instance;
    tearDown(() => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));

    test('after the installer opened, the update is ready and installs again without a download', () async {
      final notifier = updater(InstallKind.androidApk);
      await notifier.update(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());

      await notifier.update(release);
      expect(installations, [_payload, _payload]);
      expect(client.downloads, 1);
    });

    test('a download ending in the background opens the installer when the app comes back', () async {
      final notifier = updater(InstallKind.androidApk);
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await notifier.update(release);
      expect(installations, isEmpty);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());

      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      // the app looks at the file on disk first, which no number of pumps waits for
      for (var waited = 0; installations.isEmpty && waited < 500; waited++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(installations, [_payload]);
      expect(client.downloads, 1);
    });

    test('the dialog finds this release downloaded by an earlier run', () async {
      final file = File('${temporary.path}/updates/$_sha256/${_assetName(InstallKind.androidApk)}');
      await file.create(recursive: true);
      await file.writeAsString(_payload);
      final notifier = updater(InstallKind.androidApk);

      await notifier.findDownloaded(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());
      await notifier.update(release);
      expect(installations, [_payload]);
      expect(client.downloads, 0);
    });

    test('nothing downloaded: the dialog offers the update', () async {
      final notifier = updater(InstallKind.androidApk);
      await notifier.findDownloaded(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterIdle>());
    });

    test('the downloads of other releases are removed', () async {
      final old = File('${temporary.path}/updates/${'0' * 64}/${_assetName(InstallKind.androidApk)}.part');
      await old.create(recursive: true);
      final flat = File('${temporary.path}/updates/${_assetName(InstallKind.androidApk)}');
      await flat.writeAsString('old');

      await updater(InstallKind.androidApk).update(release);
      expect(old.parent.existsSync(), isFalse);
      expect(flat.existsSync(), isFalse);
      expect(installations, [_payload]);
    });

    test('a second tap while the first one starts neither downloads nor installs twice', () async {
      final notifier = updater(InstallKind.androidApk);
      await Future.wait([notifier.update(release), notifier.update(release)]);
      expect(client.downloads, 1);
      expect(installations, [_payload]);

      // ready now: a double tap on "Install" opens one installer
      await Future.wait([notifier.update(release), notifier.update(release)]);
      expect(client.downloads, 1);
      expect(installations, [_payload, _payload]);
    });

    test('ready for an earlier release is not shown as this one downloaded', () async {
      final notifier = updater(InstallKind.androidApk);
      await notifier.update(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());

      final newer = _release(InstallKind.androidApk, 'sha256:${'1' * 64}');
      await notifier.findDownloaded(newer);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterIdle>());

      // the same release stays ready
      await notifier.update(release);
      await notifier.findDownloaded(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());
    });
  });

  // Android 11 ends the app when the user lets it install apps: the next run goes on
  group('the app was ended while it waited for the permission (hiddify-app#3125)', () {
    final release = _release(InstallKind.androidApk, 'sha256:$_sha256');

    setUp(() async {
      allowed = false;
      await updater(InstallKind.androidApk).update(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterNeedsPermission>());
      expect(installations, isEmpty);
      container!.dispose();
    });

    test('with the permission given, the installer opens without a download, once', () async {
      allowed = true;
      await updater(InstallKind.androidApk).resumeInstall();
      expect(installations, [_payload]);
      expect(client.downloads, 1);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());

      container!.dispose();
      await updater(InstallKind.androidApk).resumeInstall();
      expect(installations, [_payload], reason: 'the next start asks nothing');
    });

    test('without the permission nothing opens, then or later', () async {
      await updater(InstallKind.androidApk).resumeInstall();
      allowed = true;
      await container!.read(appUpdaterProvider.notifier).resumeInstall();
      expect(installations, isEmpty);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterIdle>());
    });

    test('a file that changed since is not installed', () async {
      allowed = true;
      await File(
        '${temporary.path}/updates/$_sha256/${_assetName(InstallKind.androidApk)}',
      ).writeAsString('altered update');
      await updater(InstallKind.androidApk).resumeInstall();
      expect(installations, isEmpty);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterIdle>());
    });

    test('a file the system removed, or an app updated since, opens nothing', () async {
      allowed = true;
      await updater(InstallKind.androidApk, version: '9.9.9').resumeInstall();
      expect(installations, isEmpty);

      container!.dispose();
      allowed = false;
      await updater(InstallKind.androidApk).update(release);
      container!.dispose();
      allowed = true;
      await Directory('${temporary.path}/updates').delete(recursive: true);
      await updater(InstallKind.androidApk).resumeInstall();
      expect(installations, isEmpty);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterIdle>());
    });
  });

  group('the Debian package is installed by the app (hiddify-app#3140)', () {
    final release = _release(InstallKind.linuxDeb, 'sha256:$_sha256');

    test('installed: the new version is started', () async {
      await updater(InstallKind.linuxDeb).update(release);
      expect(installations, [_payload]);
      expect(restarts, ['/usr/bin/hiddify']);
    });

    test('the password prompt closed: still ready, and installs again without a download', () async {
      pkexecExit = 126;
      final notifier = updater(InstallKind.linuxDeb);
      await notifier.update(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterReady>());
      expect(restarts, isEmpty);

      pkexecExit = 0;
      await notifier.update(release);
      expect(client.downloads, 1);
      expect(restarts, hasLength(1));
    });

    test('apt-get failed: the failure is shown and the app goes on', () async {
      pkexecExit = 100;
      await updater(InstallKind.linuxDeb).update(release);
      expect(container!.read(appUpdaterProvider), isA<AppUpdaterFailed>());
      expect(restarts, isEmpty);
    });
  });

  test('the link to share is the file for this device, else the release page', () async {
    final release = _release(InstallKind.androidApk, 'sha256:$_sha256');
    expect(
      await updater(InstallKind.androidApk).downloadLink(release),
      'https://example.invalid/Hiddify-Android-arm64.apk',
    );
    container!.dispose();
    expect(await updater(InstallKind.windowsPortable).downloadLink(release), release.url);
  });

  test('on desktop the update goes to the app cache and leaves the shared temp folder alone', () async {
    final foreign = File('${temporary.path}/updates/other-app/data');
    await foreign.create(recursive: true);
    final old = File('${updatesOf(InstallKind.linuxAppImage)}/${'0' * 64}/old.AppImage');
    await old.create(recursive: true);
    final notifier = updater(InstallKind.linuxAppImage);
    client.payload = 'altered update'; // rejected before it installs: the AppImage would replace this run
    await notifier.update(_release(InstallKind.linuxAppImage, 'sha256:$_sha256'));

    expect(client.downloads, 1);
    expect(foreign.existsSync(), isTrue);
    expect(old.parent.existsSync(), isFalse);
  });
}

class _AppInfo extends AppInfo {
  _AppInfo(this.version);

  final String version;

  @override
  Future<AppInfoEntity> build() => SynchronousFuture(
    AppInfoEntity(
      name: 'Hiddify',
      version: version,
      beta: '',
      buildNumber: '60000',
      release: Release.general,
      operatingSystem: 'android',
      operatingSystemVersion: '11',
      environment: Environment.prod,
    ),
  );
}

/// The app asks the core to download the update. This one writes [client]'s payload and reports success.
class _Core extends HiddifyCoreService {
  _Core(Ref ref, this.client) : super(ref, core: CoreInterface());

  final _DownloadClient client;

  @override
  Future<DownloadFileProgress> downloadFile(
    String url,
    String path, {
    required String userAgent,
    void Function(int received, int total)? onProgress,
    Future<void>? cancel,
    bool httpsMirrorOnly = false,
  }) async {
    expect(httpsMirrorOnly, isTrue, reason: 'an update must not come through an http mirror');
    await client.download(url, path, onReceiveProgress: onProgress);
    final length = await File(path).length();
    return DownloadFileProgress(
      received: Int64(length),
      total: Int64(length),
      done: true,
      error: FetchUrlError.FETCH_URL_ERROR_NONE,
      statusCode: 200,
    );
  }
}

class _Paths extends PathProviderPlatform {
  _Paths(this.path);
  final String path;

  @override
  Future<String?> getTemporaryPath() async => path;

  /// The desktop cache, apart from the temp folder: the update must not go to the shared one.
  @override
  Future<String?> getApplicationCachePath() async => "$path/app-cache";
}

class _DownloadClient extends DioHttpClient {
  _DownloadClient() : super(timeout: const Duration(seconds: 1), userAgent: 'regression-test', debug: false);
  String payload = _payload;
  int downloads = 0;

  @override
  Future<Response> download(
    String url,
    String path, {
    CancelToken? cancelToken,
    String? userAgent,
    Map<String, String> headers = const {},
    ({String username, String password})? credentials,
    bool proxyOnly = false,
    ProgressCallback? onReceiveProgress,
    bool retry = true,
  }) async {
    downloads++;
    final bytes = utf8.encode(payload);
    await File(path).writeAsBytes(bytes);
    onReceiveProgress?.call(bytes.length, bytes.length);
    return Response(requestOptions: RequestOptions(path: url), statusCode: 200);
  }
}
