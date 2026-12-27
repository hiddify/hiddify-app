import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart' hide Response;
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/admin_permission_refused.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_desktop_tun.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_grpc_server.dart';

/// A VPN in the service, whose engine is confirmed before the app asks the service where the system
/// proxy goes (hiddify-app#3080).
void main() {
  late Directory dir;
  late Server coreServer;
  late Server serviceServer;
  late ClientChannel coreChannel;
  late _Core core;
  late _Service service;
  late CoreInterfaceDesktopTun interface;
  late SingboxConfigOption options;
  late List<CoreStatus> statuses;
  late List<List<String>> cli;
  late StreamSubscription<CoreStatus> subscription;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('service_system_proxy');
    await File('${dir.path}/control.secret').writeAsString('s' * 32);
    await File('${dir.path}/profile.json').writeAsString('{}');
    core = _Core();
    service = _Service();
    coreServer = Server.create(services: [core]);
    serviceServer = Server.create(services: [service]);
    await serveTestCore(coreServer);
    await serveTestCore(serviceServer);
    coreChannel = ClientChannel(
      '127.0.0.1',
      port: coreServer.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    cli = [];
    interface = CoreInterfaceDesktopTun(
      servicePort: serviceServer.port!,
      serviceDataDir: dir.path,
      workingDirectory: dir,
      runCli: (args) async => cli.add(args),
    );
    interface.fgClient = CoreClient(coreChannel);
    interface.bgClient = interface.fgClient;
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        rulesNotifierProvider.overrideWith(_NoRules.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    options = container.read(ConfigOptions.singboxConfigOptions);
    statuses = [];
    subscription = interface.managedStatus.listen(statuses.add);
  });

  tearDown(() async {
    service.release();
    await subscription.cancel();
    await interface.stop(byUser: true);
    await interface.dispose();
    await coreChannel.shutdown();
    await coreServer.shutdown();
    await serviceServer.shutdown();
    await dir.delete(recursive: true);
  });

  Future<void> start({required bool tun}) async {
    interface.useAdminBgService = !tun;
    await interface.setOptions(options.copyWith(enableTun: tun));
    interface.useAdminBgService = !tun;
    await interface.startManaged('${dir.path}/profile.json', 'profile', false);
  }

  test('a slow service keeps its VPN, and the system proxy is set with its first answer', () async {
    service.hold();
    await start(tun: true);
    await pumpEventQueue();
    expect(statuses.last, isA<CoreStarted>());
    expect(core.systemProxy, isEmpty);

    service.release();
    await _until(() => core.systemProxy.isNotEmpty);
    expect(core.systemProxy, ['127.0.0.1:12334']);
    expect(statuses.last, isA<CoreStarted>());

    await interface.stop(byUser: true);
    expect(core.systemProxy, ['127.0.0.1:12334', 'off']);
  });

  test('a stop before the late answer leaves the system proxy alone', () async {
    service.hold();
    await start(tun: true);
    // a check is waiting for its answer when the stop comes
    final asked = service.asked;
    await _until(() => service.asked > asked);
    await interface.stop(byUser: true);
    service.release();
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(core.systemProxy, isEmpty);
    expect(statuses.last, isA<CoreStopped>());
  });

  test('a stop while the system proxy is being set restores it after that', () async {
    service.hold();
    await start(tun: true);
    core.holdSet = Completer<void>();
    service.release();
    await _until(() => core.setting);
    final stopped = interface.stop(byUser: true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    core.holdSet!.complete();
    await stopped;
    expect(core.systemProxy, ['127.0.0.1:12334', 'off']);
  });

  test('without a TUN a service that does not answer fails the start, with the reason', () async {
    service.hold();
    await expectLater(start(tun: false), throwsA(predicate((e) => '$e'.contains('did not answer in time'))));
    await pumpEventQueue();
    expect(statuses.last, isA<CoreStopped>());
  });

  // hiddify-app#3106: the service took the app's cleaning up for the user's stop, and removed the
  // kill switch's firewall
  test('a start that fails keeps the kill switch, the stop of the user does not', () async {
    service.fail = true;
    await expectLater(start(tun: true), throwsA(isA<GrpcError>()));
    expect(cli, [
      ['admin_bgservice', 'disconnect', 'keep-killswitch'],
    ]);
    await pumpEventQueue();
    expect(statuses.last, isA<CoreStopped>());

    service.fail = false;
    cli.clear();
    await start(tun: true);
    await interface.stop(byUser: true);
    expect(cli, [
      ['admin_bgservice', 'disconnect'],
    ]);
  });

  // its core failed, or the VPN starts again: the service heard the user's stop, and 5 seconds later
  // the computer was online without the VPN
  test('a stop the app makes by itself keeps the kill switch', () async {
    await start(tun: true);
    await start(tun: true);
    await interface.stop(byUser: false);
    expect(cli, [
      ['admin_bgservice', 'disconnect', 'keep-killswitch'],
      ['admin_bgservice', 'disconnect', 'keep-killswitch'],
    ]);
  });

  test('the user stopping after the app did releases the kill switch', () async {
    if (!Platform.isWindows) Process.runSync('chmod', ['711', dir.path]); // as the service makes it
    await start(tun: true);
    await interface.stop(byUser: false);
    await interface.stop(byUser: true);
    expect(service.stops, 0, reason: 'no rule was ever set');

    await File('${dir.path}/killswitch.json').writeAsString('{}');
    await interface.stop(byUser: false);
    expect(service.stops, 0);
    await interface.stop(byUser: true);
    expect(service.stops, 1);
  });

  test('a start that works although the user stopped it is stopped', () async {
    core.holdEnsure = Completer<void>();
    final started = expectLater(start(tun: true), throwsA(anything));
    await _until(() => core.ensuring);
    await interface.stop(byUser: true);
    core.holdEnsure!.complete();
    await started;
    await pumpEventQueue();
    expect(cli, [
      ['admin_bgservice', 'disconnect'],
    ]);
    expect(statuses.last, const CoreStatus.stopped(), reason: 'no error: the user asked for it');
  });

  // the first start, ending late, took the second one's connection down as "stopped by the user"
  for (final late in ['while the second starts', 'once the second runs']) {
    test('disconnect and connect again: the first start ends $late', () async {
      final first = core.holdEnsure = Completer<void>();
      final started = expectLater(start(tun: true), throwsA(anything));
      await _until(() => core.ensuring);
      await interface.stop(byUser: true);
      expect(service.stops, 1, reason: 'the start on its way in the service is given up');

      core.ensuring = false;
      final second = core.holdEnsure = Completer<void>();
      final again = start(tun: true);
      await _until(() => core.ensuring);
      if (late == 'while the second starts') {
        first.complete();
        await started;
        second.complete();
        await again;
      } else {
        second.complete();
        await again;
        first.complete();
        await started;
      }
      await pumpEventQueue();
      expect(cli, isEmpty);
      expect(interface.usesVpnService, isTrue);
      expect(statuses.last, isA<CoreStarted>());
    });
  }

  test('a start the user stopped before it failed ends as their stop', () async {
    core.holdEnsure = Completer<void>();
    final started = expectLater(start(tun: true), throwsA(anything));
    await _until(() => core.ensuring);
    await interface.stop(byUser: true);
    service.fail = true;
    core.holdEnsure!.complete();
    await started;
    expect(cli, [
      ['admin_bgservice', 'disconnect'],
    ]);
  });

  test('a refused administrator prompt is the choice of the user', () async {
    core.progress = EnsureAdminBgServiceProgress.ENSURE_ADMIN_BG_FAILED_PERMISSION_DENIED;
    await expectLater(start(tun: true), throwsA(isA<AdminPermissionRefused>()));
    expect(cli, [
      ['admin_bgservice', 'disconnect'],
    ]);
  });
}

Future<void> _until(bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 12));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) fail('timed out');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}

class _Service extends HiddifyAdminBGServiceBase {
  Completer<void>? _held;
  int asked = 0;
  /// The user's stops asked over the API.
  int stops = 0;
  bool fail = false;

  void hold() => _held = Completer<void>();

  void release() {
    _held?.complete();
    _held = null;
  }

  @override
  Future<AdminBgResponse> stop(ServiceCall call, AdminBgStopRequest request) async {
    if (!request.keepKillSwitch) stops++;
    return AdminBgResponse(message: 'OK');
  }

  @override
  Future<AdminBgResponse> status(ServiceCall call, Empty request) async {
    asked++;
    if (fail) throw const GrpcError.unavailable('the service went away');
    await _held?.future;
    return AdminBgResponse(message: 'started', systemProxy: '127.0.0.1:12334');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}

class _Core extends CoreServiceBase {
  /// Each change of the system proxy as it was done: the address, or `off`.
  final systemProxy = <String>[];
  Completer<void>? holdSet;
  bool setting = false;
  Completer<void>? holdEnsure;
  bool ensuring = false;
  EnsureAdminBgServiceProgress progress = EnsureAdminBgServiceProgress.ENSURE_ADMIN_BG_SERVICE_CONNECTED;

  @override
  Future<Response> setSystemProxyEnabled(ServiceCall call, SetSystemProxyEnabledRequest request) async {
    if (request.isEnabled) {
      setting = true;
      await holdSet?.future;
    }
    systemProxy.add(request.isEnabled ? request.address : 'off');
    return Response(code: ResponseCode.OK);
  }

  @override
  Stream<EnsureAdminBgServiceEvent> ensureAdminBgService(ServiceCall call, EnsureAdminBgServiceRequest request) async* {
    ensuring = true;
    await holdEnsure?.future;
    yield EnsureAdminBgServiceEvent(progress: progress);
  }

  @override
  Future<CoreInfoResponse> changeHiddifySettings(ServiceCall call, ChangeHiddifySettingsRequest request) async =>
      CoreInfoResponse();

  @override
  Future<CoreInfoResponse> stop(ServiceCall call, Empty request) async => CoreInfoResponse();

  @override
  Future<IsAdminResponse> isAdmin(ServiceCall call, Empty request) async => IsAdminResponse(isAdmin: false);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}
