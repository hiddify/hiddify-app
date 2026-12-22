import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The widget's engine makes a service for each update and lives on after it (home_widget_background).
/// Each one left its status stream open to the running connection, or opened it again every second.
void main() {
  late Server server;
  late _Connection connection;
  late ClientChannel channel;
  late HiddifyCoreService service;

  Future<void> follow({required bool cutStreams}) async {
    connection = _Connection(cutStreams: cutStreams);
    server = Server.create(services: [connection]);
    await server.serve(address: '127.0.0.1', port: 0);
    channel = ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    service = container.read(Provider((ref) => HiddifyCoreService(ref, core: _Core(CoreClient(channel)))));
    await service.startListeningStatus('bg', service.core.bgClient);
    await connection.opened.future.timeout(const Duration(seconds: 5));
  }

  tearDown(() async {
    await channel.shutdown();
    await server.shutdown();
  });

  test('a disposed service ends its status stream', () async {
    await follow(cutStreams: false);
    await service.dispose();
    await connection.closed.future.timeout(const Duration(seconds: 5));
  });

  test('a disposed service does not open a cut stream again', () async {
    await follow(cutStreams: true);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await service.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    expect(connection.streams, 1);
  });
}

class _Core extends CoreInterface {
  _Core(CoreClient client) {
    bgClient = client;
  }

  @override
  Stream<CoreStatus>? get managedStatus => Stream.value(const CoreStatus.started());
}

class _Connection extends CoreServiceBase {
  _Connection({required this.cutStreams});

  final bool cutStreams;
  final opened = Completer<void>();
  final closed = Completer<void>();
  int streams = 0;

  @override
  Stream<CoreInfoResponse> coreInfoListener(ServiceCall call, Empty request) {
    streams++;
    if (!opened.isCompleted) opened.complete();
    if (cutStreams) return Stream.value(CoreInfoResponse(coreState: CoreStates.STARTED));
    final states = StreamController<CoreInfoResponse>(onCancel: closed.complete);
    states.add(CoreInfoResponse(coreState: CoreStates.STARTED));
    return states.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
