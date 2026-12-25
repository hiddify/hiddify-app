import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reset_tunnel_notifier.g.dart';

@riverpod
class ResetTunnelNotifier extends _$ResetTunnelNotifier with AppLogger {
  @override
  Future<void> build() async {}

  /// Null once the VPN profile is made anew, else why it is not. iOS asks the user meanwhile, so this may
  /// take long, and nothing may watch it: it is kept until it is done.
  Future<String?> run() async {
    if (_running) return null;
    final link = ref.keepAlive();
    _running = true;
    state = const AsyncLoading();
    try {
      final result = await ref.read(hiddifyCoreServiceProvider).resetTunnel().run();
      final failure = result.match<String?>(
        (error) {
          loggy.warning('error resetting tunnel: $error');
          state = AsyncError(error, StackTrace.current);
          return error;
        },
        (_) {
          state = const AsyncData(null);
          return null;
        },
      );
      return failure;
    } finally {
      _running = false;
      link.close();
    }
  }

  bool _running = false;
}
