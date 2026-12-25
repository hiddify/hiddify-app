import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_mobile.dart';
import 'package:hiddify/hiddifycore/core_interface/core_ports.dart';
import 'package:hiddify/hiddifycore/generated/v2/hello/hello.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hello/hello_service.pbgrpc.dart';
import 'package:hiddify/singbox/model/core_status.dart';

/// Two copies of Hiddify on one phone (the personal and the work profile) share the loopback
/// ports: the second one's VPN core moves to a free port (hiddify-app#3025).
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  late Directory dir;
  late Directories directories;
  late CoreInterfaceMobile core;
  MockStreamHandlerEventSink? statusSink;
  final servers = <Server>[];
  int? startPort;
  PlatformException? startError;

  Future<void> serve(int port) async {
    final server = Server.create(services: [_Hello()]);
    await server.serve(address: '127.0.0.1', port: port);
    servers.add(server);
  }

  Future<int> freePort() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    return port;
  }

  File portsFile() => File('${dir.path}/${MobileCorePorts.fileName}');
  int savedBack() => (jsonDecode(portsFile().readAsStringSync()) as Map)['back'] as int;

  setUp(() async {
    HttpOverrides.global = null;
    startPort = null;
    startError = null;
    dir = await Directory.systemTemp.createTemp('core_mobile_test');
    directories = (baseDir: dir, workingDir: dir, tempDir: dir);
    core = CoreInterfaceMobile();
    messenger.setMockMethodCallHandler(CoreInterfaceMobile.methodChannel, (call) async {
      final args = call.arguments;
      if (call.method == 'setup') await serve((args as Map)['grpcPort'] as int);
      if (call.method == 'start' && startError != null) throw startError!;
      if (call.method == 'start') {
        startPort = (args as Map)['grpcPort'] as int;
        await serve(startPort!);
        statusSink!.success({'status': 'Started', 'grpcPort': startPort});
      }
      return null;
    });
    messenger.setMockStreamHandler(
      CoreInterfaceMobile.statusChannel,
      MockStreamHandler.inline(onListen: (_, sink) => statusSink = sink),
    );
    messenger.setMockStreamHandler(CoreInterfaceMobile.alertsChannel, MockStreamHandler.inline(onListen: (_, _) {}));
  });

  tearDown(() async {
    await core.dispose();
    for (final server in servers) {
      await server.shutdown();
    }
    servers.clear();
    await dir.delete(recursive: true);
  });

  Future<void> setUpWithBack(int back) async {
    portsFile().writeAsStringSync(jsonEncode({'front': await freePort(), 'back': back}));
    expect(await core.setup(directories, false, 3), '');
  }

  test('a VPN that iOS does not start says why, at once', () async {
    expect(await core.setup(directories, false, 3), '');
    for (final (code, alert) in [
      ('VPN_PERMISSION', CoreAlert.requestVPNPermission),
      ('SETUP_CONNECTION', CoreAlert.startService),
    ]) {
      startError = PlatformException(code: code, message: 'permission denied');
      final status = await core.setupBackground('p', 'n').timeout(const Duration(seconds: 5));
      expect(status, CoreStatus.stopped(alert: alert, message: 'permission denied'));
    }
  });

  test('follows the service that moved its core when it started without the app', () async {
    await setUpWithBack(await freePort());
    final client = core.bgClient;
    final moved = await freePort();
    final started = core.managedStatus!.firstWhere((s) => s is CoreStarted).then((_) => core.portBack);
    statusSink!.success({'status': 'Started', 'grpcPort': moved});
    expect(await started, moved, reason: 'known by the time Started is heard');
    expect(core.bgClient, isNot(same(client)));
  });

  test('a setup reads a port the service moved to, and does not write the old one back', () async {
    await setUpWithBack(await freePort());
    final moved = await freePort();
    // the widget's engine hears no status, and its app core is set up again for each update
    portsFile().writeAsStringSync(jsonEncode({'front': await freePort(), 'back': moved}));
    expect(await core.setup(directories, false, 3), '');
    expect(core.portBack, moved);
    expect(savedBack(), moved);
  });

  // It listens and takes no connection: once its queue is full, a connection to it times out. As
  // another profile's core does on Android 17, which drops loopback connections between apps.
  Future<int> silentPort() async {
    final holder = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0, backlog: 1);
    addTearDown(holder.close);
    while (await isPortOpen('127.0.0.1', holder.port)) {}
    return holder.port;
  }

  test('a setup moves both cores off ports that are held but do not answer', () async {
    final front = await silentPort();
    final back = await silentPort();
    // set up by this process before, and closed in the background since
    portsFile().writeAsStringSync(jsonEncode({'front': front, 'frontPid': pid, 'back': back}));
    expect(await core.setup(directories, false, 3), '');
    expect(core.portFront, isNot(front));
    // before a start: the options are sent to the VPN's core first
    expect(core.portBack, isNot(back));
    expect(savedBack(), core.portBack);
  });

  test('a start moves off a port taken since the setup', () async {
    final back = await freePort();
    await setUpWithBack(back);
    final holder = await ServerSocket.bind(InternetAddress.loopbackIPv4, back, backlog: 1);
    addTearDown(holder.close);
    while (await isPortOpen('127.0.0.1', back)) {}
    expect(await core.setupBackground('p', 'n'), isA<CoreStarted>());
    expect(startPort, isNot(back));
    expect(core.portBack, startPort);
    expect(savedBack(), startPort);
  });

  test('a setup leaves the port of a running service alone', () async {
    final back = await freePort();
    await setUpWithBack(back);
    statusSink!.success({'status': 'Started', 'grpcPort': back});
    await core.managedStatus!.firstWhere((s) => s is CoreStarted);
    await serve(back);
    expect(await core.setup(directories, false, 3), '');
    expect(core.portBack, back);
  });
}

class _Hello extends HelloServiceBase {
  @override
  Future<HelloResponse> sayHello(ServiceCall call, HelloRequest request) async => HelloResponse();

  @override
  Stream<HelloResponse> sayHelloStream(ServiceCall call, Stream<HelloRequest> request) => const Stream.empty();
}
