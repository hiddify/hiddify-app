import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/db/provider/db_providers.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/crash_report/data/app_diagnostics.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A core that answers as the real one: the state at once, then the stream stays open.
class _Core extends CoreServiceBase {
  _Core(this.state);

  final CoreStates state;

  @override
  Stream<CoreInfoResponse> coreInfoListener(ServiceCall call, Empty request) async* {
    yield CoreInfoResponse(coreState: state);
    await Completer<void>().future;
  }

  @override
  Future<SystemInfo> getSystemInfo(ServiceCall call, Empty request) async => SystemInfo(goroutines: 182);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _DesktopCore extends CoreInterface {
  _DesktopCore(CoreClient front, CoreClient background) {
    fgClient = front;
    bgClient = background;
  }

  @override
  Stream<CoreStatus>? get managedStatus => const Stream.empty();
}

class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // hiddify-app#3161: the app's own core is stopped while the background service runs the tunnel, and
  // the report told only the first
  test('a report tells the state of the core that runs the tunnel', () async {
    Future<CoreClient> serve(CoreStates state) async {
      final server = Server.create(services: [_Core(state)]);
      await server.serve(address: '127.0.0.1', port: 0);
      final channel = ClientChannel(
        '127.0.0.1',
        port: server.port!,
        options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
      );
      addTearDown(() async {
        await channel.terminate();
        await server.shutdown();
      });
      return CoreClient(channel);
    }

    final dir = Directory.systemTemp.createTempSync('app-diagnostics');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    final core = _DesktopCore(await serve(CoreStates.STOPPED), await serve(CoreStates.STARTED));
    final container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        dbProvider.overrideWith((ref) => Db(NativeDatabase.memory())),
        hiddifyCoreServiceProvider.overrideWith((ref) => HiddifyCoreService(ref, core: core)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appDirectoriesProvider.future);
    await container.read(sharedPreferencesProvider.future);

    final info = await collectAppDiagnostics(container.read(Provider((ref) => ref)));

    expect(info['core'], containsPair('state', 'STARTED'));
    expect(info['core'], containsPair('goroutines', 182));
  });
}
