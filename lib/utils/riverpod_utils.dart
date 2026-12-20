import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';

extension RefLifeCycle on Ref {
  void disposeDelay(Duration duration) {
    final link = keepAlive();
    Timer? timer;

    onCancel(() {
      timer?.cancel();
      timer = Timer(duration, link.close);
    });

    onDispose(() {
      timer?.cancel();
    });

    onResume(() {
      timer?.cancel();
    });
  }

  /// Runs [action] with this provider held alive, and for [linger] after it ends. A provider that
  /// nobody listens to (a `ref.read` from a background task) is disposed once its [disposeDelay]
  /// ends, however long the action it runs takes; the `ref` the action then uses throws an
  /// `UnmountedRefException`. The [linger] keeps the state the action left for the caller that
  /// reads it next, as the [disposeDelay] does.
  Future<T> keepAliveWhile<T>(Future<T> Function() action, {required Duration linger}) async {
    final link = keepAlive();
    try {
      return await action();
    } finally {
      Timer(linger, link.close);
    }
  }
}
