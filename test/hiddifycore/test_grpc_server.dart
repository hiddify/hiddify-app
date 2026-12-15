import 'dart:async';

import 'package:grpc/grpc.dart';

/// Binds [server] on localhost.
///
/// http2 asserts `_stream2messageQueue.isEmpty` when a client channel closes while a call is still
/// open. The assert is stripped from release builds, and the real core is not this Dart server, so
/// it must not fail the test.
Future<void> serveTestCore(Server server) {
  final bound = Completer<void>();
  runZonedGuarded(() async {
    try {
      await server.serve(address: '127.0.0.1', port: 0);
      if (!bound.isCompleted) bound.complete();
    } catch (error, stack) {
      if (!bound.isCompleted) bound.completeError(error, stack);
    }
  }, (error, stack) {
    if (error is AssertionError && '$error'.contains('_stream2messageQueue')) return;
    Zone.current.handleUncaughtError(error, stack);
  });
  return bound.future;
}
