import 'dart:async';
import 'dart:collection';

import 'package:grpc/grpc.dart';

extension CancelOnUnsubscribe<T> on ResponseStream<T> {
  /// This call as a stream whose cancellation also cancels the call.
  ///
  /// grpc-dart ties a subscription's cancel to the call only once the call's HTTP/2 stream is
  /// open. A subscription cancelled before that, which a quick re-listen does, left the call
  /// open with nobody reading it: the core kept sending into it, and once the unread data filled
  /// the connection's flow-control window (64 KB) no other call on the channel got an answer.
  /// Connect, disconnect and the proxy list then all waited forever.
  ///
  /// A pause is not passed on to the call, for the same reason: http2 gives the window back only
  /// for data its listener took, so a paused call stalls every other call on the channel once
  /// the core has sent 64 KB into it. Riverpod 3 pauses a provider's stream whenever nothing
  /// visible listens to it (the home page under the proxies page, a provider kept alive after
  /// its page closed), and an asyncMap pauses its source while it works. One proxy list is
  /// hundreds of KB, so the proxies page then showed no proxies and selecting one timed out.
  /// The call is read on instead, and while the listener is paused only the last [keep] events
  /// are held for it, the oldest dropped: the core's streams send whole states, and a listener
  /// that comes back wants the latest one.
  Stream<T> get cancelOnUnsubscribe => cancelOnUnsubscribeKeeping(1);

  /// [cancelOnUnsubscribe], holding up to [keep] events while the listener is paused.
  Stream<T> cancelOnUnsubscribeKeeping(int keep) {
    assert(keep > 0);
    StreamSubscription<T>? subscription;
    final held = Queue<T>();
    late final StreamController<T> controller;
    void flush() {
      while (held.isNotEmpty) {
        controller.add(held.removeFirst());
      }
    }

    controller = StreamController<T>(
      onListen: () {
        subscription = listen(
          (event) {
            if (!controller.isPaused) return controller.add(event);
            held.add(event);
            if (held.length > keep) held.removeFirst();
          },
          // the controller keeps an error added while paused, so the events held before it go
          // first: a listener that comes back sees them in the order they came
          onError: (Object error, StackTrace stackTrace) {
            flush();
            controller.addError(error, stackTrace);
          },
          onDone: () {
            // the controller keeps what is added while paused, and delivers it before the close
            flush();
            controller.close();
          },
        );
      },
      onResume: flush,
      onCancel: () {
        held.clear();
        final cancelled = subscription?.cancel();
        // also before the HTTP/2 stream exists: the call then never sends its request
        unawaited(cancel().catchError((Object _) {}));
        return cancelled;
      },
    );
    return controller.stream;
  }
}
