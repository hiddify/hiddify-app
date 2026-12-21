import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';

void main() {
  late Server server;
  late ClientChannel channel;

  Future<CoreClient> serve(List<CoreInfoResponse> afterRestart, {CoreInfoResponse? answer}) async {
    server = Server.create(services: [_Core(afterRestart, answer: answer)]);
    await server.serve(address: '127.0.0.1', port: 0);
    channel = ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    return CoreClient(channel);
  }

  tearDown(() async {
    await channel.shutdown();
    await server.shutdown();
  });

  final stop = [
    CoreInfoResponse(coreState: CoreStates.STOPPING),
    CoreInfoResponse(coreState: CoreStates.STOPPED),
  ];

  // Restart is answered at once with STOPPING; a restart whose start then failed was taken as done
  // (the widget's reload said 'restarted' with no core running).
  test('a restart whose start fails after the answer is a failure', () async {
    final client = await serve([
      ...stop,
      CoreInfoResponse(coreState: CoreStates.STARTING),
      CoreInfoResponse(coreState: CoreStates.STOPPED, messageType: MessageType.START_SERVICE, message: 'port in use'),
    ]);
    final outcome = await restartAndConfirm(client, StartRequest(configPath: 'p'));
    expect(outcome.coreState, CoreStates.STOPPED);
    expect(outcome.messageType, MessageType.START_SERVICE);
    expect(outcome.message, 'port in use');
  });

  test('the running state told first and the stop are not the outcome', () async {
    final client = await serve([
      ...stop,
      CoreInfoResponse(coreState: CoreStates.STARTING),
      CoreInfoResponse(coreState: CoreStates.WAITING),
    ]);
    final outcome = await restartAndConfirm(client, StartRequest(configPath: 'p'));
    expect(outcome.coreState, CoreStates.WAITING);
    expect(outcome.messageType, MessageType.EMPTY);
  });

  test('a refusal in the answer is the outcome', () async {
    final client = await serve(
      const [],
      answer: CoreInfoResponse(coreState: CoreStates.STARTED, messageType: MessageType.UNEXPECTED_ERROR, message: 'no'),
    );
    final outcome = await restartAndConfirm(client, StartRequest(configPath: 'p'));
    expect(outcome.messageType, MessageType.UNEXPECTED_ERROR);
  });
}

/// A running core: its status stream first tells STARTED, and after a Restart the [afterRestart]
/// states.
class _Core extends Service {
  _Core(this.afterRestart, {this.answer}) {
    $addMethod(
      ServiceMethod<StartRequest, CoreInfoResponse>(
        'Restart',
        _restart,
        false,
        false,
        StartRequest.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
    $addMethod(
      ServiceMethod<Empty, CoreInfoResponse>(
        'CoreInfoListener',
        _listen,
        false,
        true,
        Empty.fromBuffer,
        (response) => response.writeToBuffer(),
      ),
    );
  }

  final List<CoreInfoResponse> afterRestart;
  final CoreInfoResponse? answer;
  final _states = StreamController<CoreInfoResponse>.broadcast();

  @override
  String get $name => 'hcore.Core';

  Future<CoreInfoResponse> _restart(ServiceCall call, Future<StartRequest> request) async {
    await request;
    // answered at once; the outcome follows on the status stream
    Timer(const Duration(milliseconds: 50), () => afterRestart.forEach(_states.add));
    return answer ?? CoreInfoResponse(coreState: CoreStates.STOPPING, messageType: MessageType.EMPTY);
  }

  Stream<CoreInfoResponse> _listen(ServiceCall call, Future<Empty> request) async* {
    await request;
    yield CoreInfoResponse(coreState: CoreStates.STARTED);
    yield* _states.stream;
  }
}
