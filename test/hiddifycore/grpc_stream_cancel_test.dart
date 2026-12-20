import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/grpc_stream_cancel.dart';

/// A core whose log stream never ends and keeps sending, like the real one at trace level.
class _ChattyCore extends CoreServiceBase {
  @override
  Stream<LogMessage> logListener(ServiceCall call, LogRequest request) async* {
    final line = 'x' * 1000;
    while (!call.isCanceled) {
      yield LogMessage(message: line);
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// 100 states, then the end of the call.
  @override
  Stream<OutboundGroupList> outboundsInfo(ServiceCall call, Empty request) async* {
    for (var i = 0; i < 100; i++) {
      yield OutboundGroupList(items: [OutboundGroup(tag: '$i')]);
    }
  }

  /// Three states, then the call fails.
  @override
  Stream<OutboundGroupList> mainOutboundsInfo(ServiceCall call, Empty request) async* {
    for (var i = 0; i < 3; i++) {
      yield OutboundGroupList(items: [OutboundGroup(tag: '$i')]);
    }
    throw const GrpcError.unavailable('gone');
  }

  @override
  Future<CoreInfoResponse> stop(ServiceCall call, Empty request) async =>
      CoreInfoResponse(coreState: CoreStates.STOPPING);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late Server server;
  late ClientChannel channel;
  late CoreClient client;

  setUp(() async {
    server = Server.create(services: [_ChattyCore()]);
    await server.serve(address: '127.0.0.1', port: 0);
    channel = ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
    );
    client = CoreClient(channel);
  });

  tearDown(() async {
    await channel.terminate();
    await server.shutdown();
  });

  // The macOS proxy-mode hang: the app re-listened to the log stream twice in a row on every
  // connect, cancelling the first subscription before its call was ready. That call stayed open
  // unread, its data filled the connection's 64 KB window, and Stop then never got an answer.
  test('a stream cancelled before it is ready does not stall the channel', () async {
    for (var i = 0; i < 3; i++) {
      final subscription = client.logListener(LogRequest()).cancelOnUnsubscribe.listen((_) {});
      await subscription.cancel();
    }
    // time for an orphaned stream, if any, to fill the window
    await Future<void>.delayed(const Duration(seconds: 1));

    final response = await client.stop(Empty()).timeout(const Duration(seconds: 3));
    expect(response.coreState, CoreStates.STOPPING);
  });

  // Riverpod 3 pauses a provider's stream while nothing visible listens to it: the proxy list
  // under the proxies page. A pause passed on to the call left its data unread, and the full
  // window then stalled every call on the channel: the page showed no proxies, selecting timed out.
  test('a paused stream does not stall the channel, and resumes with the latest events', () async {
    final received = <LogMessage>[];
    final subscription = client.logListener(LogRequest()).cancelOnUnsubscribe.listen(received.add);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    subscription.pause();
    // well past the 64 KB window: the core sends 1 KB per event as fast as it can
    await Future<void>.delayed(const Duration(seconds: 1));

    final response = await client.stop(Empty()).timeout(const Duration(seconds: 3));
    expect(response.coreState, CoreStates.STOPPING);

    final beforeResume = received.length;
    subscription.resume();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(received.length, greaterThan(beforeResume));
    await subscription.cancel();
  });

  test('while paused only the last events are kept, and the stream still ends', () async {
    final received = <int>[];
    final subscription = client
        .outboundsInfo(Empty())
        .cancelOnUnsubscribeKeeping(2)
        .listen((list) => received.add(int.parse(list.items.single.tag)));
    subscription.pause();
    // the core sends all of its 100 states and ends the call meanwhile
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final done = Completer<void>();
    subscription.onDone(done.complete);
    subscription.resume();
    await done.future.timeout(const Duration(seconds: 3));
    expect(received, [98, 99]);
    await subscription.cancel();
  });

  // An error that came while the listener was paused used to overtake the states held before it:
  // the listener then saw the failure first and an older state after it, and showed that state.
  test('while paused an error comes after the events held before it', () async {
    final received = <Object>[];
    final subscription = client
        .mainOutboundsInfo(Empty())
        .cancelOnUnsubscribeKeeping(2)
        .listen((list) => received.add(int.parse(list.items.single.tag)), onError: received.add);
    subscription.pause();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final done = Completer<void>();
    subscription.onDone(done.complete);
    subscription.resume();
    await done.future.timeout(const Duration(seconds: 3));
    expect(received.take(2), [1, 2]);
    expect(received.last, isA<GrpcError>());
    expect(received, hasLength(3));
    await subscription.cancel();
  });

  test('a stream that is read stays usable', () async {
    final messages = await client.logListener(LogRequest()).cancelOnUnsubscribe.take(200).toList();
    expect(messages, hasLength(200));
    final response = await client.stop(Empty()).timeout(const Duration(seconds: 3));
    expect(response.coreState, CoreStates.STOPPING);
  });
}
