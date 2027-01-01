import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'test_grpc_server.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every download of the app runs in its own core. Going to the background closes that core, which
/// would cancel a download still running (the update, a subscription just added): the close waits
/// for the last one, and coming back before it ends keeps the core and its channel.
void main() {
  late Directory dir;
  late Server server;
  late _Core core;
  late ProviderContainer container;
  final events = <String>[];
  late Completer<void> answer;

  setUp(() async {
    events.clear();
    answer = Completer<void>();
    server = Server.create(services: [_Downloads(events, () => answer.future)]);
    await serveTestCore(server);
    core = _Core(events, server.port!);
    dir = Directory.systemTemp.createTempSync('front-transfer');
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        _service.overrideWith((ref) => HiddifyCoreService(ref, core: core)),
      ],
    );
    await container.read(appDirectoriesProvider.future);
    await container.read(sharedPreferencesProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await core.shutdown();
    await server.shutdown();
    dir.deleteSync(recursive: true);
  });

  Future<void> fetching() async {
    while (!events.contains('fetch')) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('going to the background during a download closes the core only once it has ended', () async {
    final service = container.read(_service);
    final fetched = service.fetchUrl('https://example.com/sub', userAgent: 'test', timeout: const Duration(seconds: 5));
    await fetching();
    await service.closeFront();
    expect(events, isNot(contains('close')));
    answer.complete();
    expect((await fetched).statusCode, 200);
    while (events.where((e) => e == 'close').length < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(events.where((e) => e == 'setup'), hasLength(1));
  });

  // #3211
  test('what the app then runs does not come through an http mirror, the rest may', () async {
    final service = container.read(_service);
    answer.complete();
    Future<String> mirror(String set, {required bool httpsMirrorOnly}) async {
      await container.read(ConfigOptions.githubProxy.notifier).update(set);
      _Downloads.mirrors.clear();
      await service.fetchUrl(
        'https://api.github.com/a',
        userAgent: 'test',
        timeout: const Duration(seconds: 5),
        httpsMirrorOnly: httpsMirrorOnly,
      );
      return _Downloads.mirrors.single;
    }

    expect(await mirror('http://mirror.example/', httpsMirrorOnly: true), '');
    expect(await mirror('http://mirror.example/', httpsMirrorOnly: false), 'http://mirror.example/');
    expect(await mirror('HTTPS://mirror.example/', httpsMirrorOnly: true), 'HTTPS://mirror.example/');
  });

  test('coming back before the download ends keeps the core and its channel', () async {
    final service = container.read(_service);
    final fetched = service.fetchUrl('https://example.com/sub', userAgent: 'test', timeout: const Duration(seconds: 5));
    await fetching();
    await service.closeFront();
    expect((await service.setup().run()).isRight(), isTrue);
    answer.complete();
    expect((await fetched).statusCode, 200);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // the one setup is the first call's; no close, no new channel
    expect(events, ['setup', 'fetch']);
  });
}

final _service = Provider<HiddifyCoreService>((ref) => throw UnimplementedError());

class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

/// The app's own core: two channels to one server, as on a phone.
class _Core extends CoreInterface {
  _Core(this.events, int port)
    : _fg = ClientChannel(
        '127.0.0.1',
        port: port,
        options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
      ),
      _bg = ClientChannel(
        '127.0.0.1',
        port: port,
        options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
      ) {
    fgClient = CoreClient(_fg);
    bgClient = CoreClient(_bg);
  }

  final List<String> events;
  final ClientChannel _fg;
  final ClientChannel _bg;
  bool failSetup = false;

  @override
  Stream<CoreStatus>? get managedStatus => const Stream.empty();

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async {
    events.add('setup');
    return failSetup ? 'core setup failed' : '';
  }

  @override
  Future<void> shutdown() async {
    await _fg.shutdown();
    await _bg.shutdown();
  }
}

/// A core whose FetchUrl answers when the test lets it; Close is counted.
class _Downloads extends Service {
  _Downloads(this.events, this.wait) {
    $addMethod(
      ServiceMethod<CloseRequest, Empty>(
        'Close',
        _close,
        false,
        false,
        CloseRequest.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
    $addMethod(
      ServiceMethod<FetchUrlRequest, FetchUrlResponse>(
        'FetchUrl',
        _fetch,
        false,
        false,
        FetchUrlRequest.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
  }

  final List<String> events;
  final Future<void> Function() wait;
  static final mirrors = <String>[];

  @override
  String get $name => 'hcore.Core';

  Future<Empty> _close(ServiceCall call, Future<CloseRequest> request) async {
    await request;
    events.add('close');
    return Empty();
  }

  Future<FetchUrlResponse> _fetch(ServiceCall call, Future<FetchUrlRequest> request) async {
    mirrors.add((await request).githubProxy);
    events.add('fetch');
    await wait();
    return FetchUrlResponse(statusCode: 200);
  }
}
