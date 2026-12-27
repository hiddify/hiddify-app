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

/// The core ends with an error while the platform's service stays up: the app stops that service by
/// itself. Taken for the user's stop, it removed the kill switch's firewall (hiddify-app#3106).
void main() {
  test('the stop after a failed core is not the stop of the user', () async {
    final server = Server.create(services: [_FailedCore()]);
    await server.serve(address: '127.0.0.1', port: 0);
    final channel = ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    final container = ProviderContainer();
    final core = _Core(CoreClient(channel));
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: core)));
    addTearDown(() async {
      await service.dispose();
      container.dispose();
      await channel.shutdown();
      await server.shutdown();
    });

    await service.startListeningStatus('bg', core.bgClient);
    expect(await core.stopped.future.timeout(const Duration(seconds: 5)), isFalse);

    core.stopped = Completer<bool>();
    await service.stop().run();
    expect(await core.stopped.future, isTrue, reason: 'a disconnect is the user');
  });
}

class _Core extends CoreInterface {
  _Core(CoreClient client) {
    bgClient = client;
  }

  Completer<bool> stopped = Completer<bool>();

  @override
  Stream<CoreStatus>? get managedStatus => Stream.value(const CoreStatus.started());

  @override
  Future<bool> stop({required bool byUser}) async {
    if (!stopped.isCompleted) stopped.complete(byUser);
    return true;
  }
}

class _FailedCore extends CoreServiceBase {
  @override
  Stream<CoreInfoResponse> coreInfoListener(ServiceCall call, Empty request) => Stream.value(
    CoreInfoResponse(coreState: CoreStates.STOPPED, messageType: MessageType.START_SERVICE, message: 'port in use'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
