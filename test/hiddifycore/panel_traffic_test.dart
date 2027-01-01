import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' hide Response;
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
import 'test_grpc_server.dart';

/// The VPN's core of a desktop is another program, which counts what its people use on its own. The app shows the whole
/// count, which its own core keeps.
void main() {
  late Directory dir;
  late _Core core;
  late ProviderContainer container;

  Future<HiddifyCoreService> start({bool sharing = true}) async {
    SharedPreferences.setMockInitialValues({'allow-connection-from-lan': sharing});
    container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        _service.overrideWith((ref) => HiddifyCoreService(ref, core: core)),
      ],
    );
    await container.read(appDirectoriesProvider.future);
    await container.read(sharedPreferencesProvider.future);
    final service = container.read(_service);
    expect((await service.setup().run()).isRight(), isTrue);
    return service..currentState = const CoreStatus.started();
  }

  setUp(() {
    core = _Core();
    dir = Directory.systemTemp.createTempSync('panel-traffic');
  });

  tearDown(() async {
    container.dispose();
    await core.shutdown();
    dir.deleteSync(recursive: true);
  });

  test('the count is of every mode, the pages are of the core that runs', () async {
    core.app.counts['sara'] = 7;
    core.engine.counts['sara'] = 100;
    final service = await start();
    for (var i = 0; i < 2; i++) {
      final item = (await service.panelStatus()).traffic.single;
      expect((item.id, item.upload.toInt(), item.page), ('sara', 107, 'page of engine'));
    }
  });

  test('a reset takes what the other core counted until now, and is not undone', () async {
    core.engine.counts['sara'] = 100;
    final service = await start();
    await service.panelResetTraffic('sara');
    expect((await service.panelStatus()).traffic.single.upload.toInt(), 0);
    core.engine.counts['sara'] = 105;
    expect((await service.panelStatus()).traffic.single.upload.toInt(), 5);
    expect(core.engine.resets, 0);
  });

  test('a stop takes over the count first, as the engine is gone after it', () async {
    core.engine.counts['sara'] = 100;
    final service = await start();
    await service.stop().run();
    expect(core.app.counts['sara'], 100);
    expect(core.stoppedAfter, 100);
  });

  test('a stop asks nothing when the connection is not shared', () async {
    core.engine.counts['sara'] = 100;
    final service = await start(sharing: false);
    await service.stop().run();
    expect(core.app.counts['sara'], isNull);
  });

  test('a stop goes on when the engine does not answer', () async {
    core.engine.silent = true;
    final service = await start();
    final watch = Stopwatch()..start();
    expect((await service.stop().run()).isRight(), isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
    expect(service.currentState, isA<CoreStopped>());
  });
}

final _service = Provider<HiddifyCoreService>((ref) => throw UnimplementedError());

class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

/// The app's core and the VPN's, each with a server of its own.
class _Core extends CoreInterface {
  final app = _Panel('app');
  final engine = _Panel('engine');
  final _servers = <Server>[];
  final _channels = <ClientChannel>[];
  int? stoppedAfter;

  @override
  Stream<CoreStatus>? get managedStatus => const Stream.empty();

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async {
    Future<CoreClient> serve(_Panel panel) async {
      final server = Server.create(services: [panel]);
      _servers.add(server);
      await serveTestCore(server);
      final channel = ClientChannel(
        '127.0.0.1',
        port: server.port!,
        options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
      );
      _channels.add(channel);
      return CoreClient(channel);
    }

    fgClient = await serve(app);
    bgClient = await serve(engine);
    return '';
  }

  @override
  Future<bool> stop({bool byUser = true}) async {
    stoppedAfter = app.counts['sara'];
    return true;
  }

  @override
  Future<void> shutdown() async {
    for (final channel in _channels) {
      await channel.shutdown();
    }
    for (final server in _servers) {
      await server.shutdown();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The panel of one core, which merges as hiddify-core does (v2/panel/traffic_together.go).
class _Panel extends CoreServiceBase {
  _Panel(this.name);

  final String name;
  final counts = <String, int>{};
  final _seen = <String, int>{};
  int resets = 0;
  bool silent = false;

  List<PanelTraffic> get _traffic => [
    for (final MapEntry(:key, :value) in counts.entries)
      PanelTraffic(id: key, upload: Int64(value), page: 'page of $name'),
  ];

  @override
  Future<PanelStatusResponse> panelStatus(ServiceCall call, Empty request) async {
    if (silent) await Future<void>.delayed(const Duration(seconds: 5));
    return PanelStatusResponse(store: name, traffic: _traffic);
  }

  @override
  Future<PanelStoreTraffic> panelMergeTraffic(ServiceCall call, PanelStoreTraffic request) async {
    if (request.store != name) {
      for (final item in request.traffic) {
        final count = item.upload.toInt();
        counts[item.id] = (counts[item.id] ?? 0) + count - (_seen[item.id] ?? 0);
        _seen[item.id] = count;
      }
    }
    return PanelStoreTraffic(store: name, traffic: _traffic);
  }

  @override
  Future<Response> panelResetTraffic(ServiceCall call, PanelUserID request) async {
    resets++;
    counts[request.id] = 0;
    return Response();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
