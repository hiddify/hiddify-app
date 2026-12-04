import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Going to the background closes the app's own core and coming back sets it up again. A setup
/// that ran while the close was still on its way kept a server the close then stopped, and every
/// call to the core was refused after that (hiddify/Hiddify-Manager#5723).
void main() {
  late Directory dir;
  late Server server;
  late _Core core;
  late ProviderContainer container;
  final events = <String>[];
  late Completer<void> release;

  setUp(() async {
    events.clear();
    release = Completer<void>();
    server = Server.create(services: [_Closes(events, () => release.future)]);
    await server.serve(address: '127.0.0.1', port: 0);
    core = _Core(events, server.port!);
    dir = Directory.systemTemp.createTempSync('front-order');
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

  test('a setup asked for while the core is being closed runs once the close has ended', () async {
    final service = container.read(_service);
    final closed = service.closeFront();
    while (!events.contains('close')) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final setUp = service.setup().run();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    release.complete();
    await closed;
    expect((await setUp).isRight(), isTrue);
    expect(events, ['close', 'close', 'setup']);
  });

  test('a failed setup does not hold up the close after it', () async {
    core.failSetup = true;
    release.complete();
    final service = container.read(_service);
    expect((await service.setup().run()).isLeft(), isTrue);
    await service.closeFront().timeout(const Duration(seconds: 5));
    expect(events, ['setup', 'close', 'close']);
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

/// A core whose Close waits for the test to let it end.
class _Closes extends Service {
  _Closes(this.events, this.wait) {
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
  }

  final List<String> events;
  final Future<void> Function() wait;

  @override
  String get $name => 'hcore.Core';

  Future<Empty> _close(ServiceCall call, Future<CloseRequest> request) async {
    await request;
    events.add('close');
    await wait();
    return Empty();
  }
}
