import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';

part 'connections_notifier.g.dart';

/// The connections the core carries, as the core lists them every second: null while not
/// connected. Only while the connections page watches it.
@riverpod
class ConnectionsNotifier extends _$ConnectionsNotifier with AppLogger {
  @override
  Stream<ConnectionList?> build() {
    final serviceRunning = ref.watch(serviceRunningProvider);
    // the core gets a new gRPC channel when the app comes back from the background or attaches
    // to the VPN service; the stream of the old one ends
    ref.watch(coreRestartSignalProvider);
    if (!serviceRunning) {
      _resubscribeDelay = _minResubscribeDelay;
      return Stream.value(null);
    }
    Timer? resubscribe;
    ref.onDispose(() => resubscribe?.cancel());
    var received = 0;
    return ref
        .watch(hiddifyCoreServiceProvider)
        .watchConnections()
        .doOnData((_) {
          if (++received > 1) _resubscribeDelay = _minResubscribeDelay;
        })
        .doOnDone(() {
          // gRPC ends the stream when its connection drops or the core stops; opened again,
          // waiting longer while it keeps failing, as the stats do (StatsNotifier)
          loggy.debug("connections stream ended, resubscribing in $_resubscribeDelay");
          resubscribe = Timer(_resubscribeDelay, ref.invalidateSelf);
          final doubled = _resubscribeDelay * 2;
          _resubscribeDelay = doubled < _maxResubscribeDelay ? doubled : _maxResubscribeDelay;
        });
  }

  Duration _resubscribeDelay = _minResubscribeDelay;
  static const _minResubscribeDelay = Duration(seconds: 2);
  static const _maxResubscribeDelay = Duration(seconds: 30);

  /// Closes the connection [id], or every connection when null. Left is why it failed.
  Future<Either<String, Unit>> close(String? id) => ref.read(hiddifyCoreServiceProvider).closeConnection(id).run();
}

/// The last route test: null before the first, loading while it runs.
@riverpod
class RouteTestNotifier extends _$RouteTestNotifier with AppLogger {
  @override
  AsyncValue<RouteTestResponse>? build() => null;

  /// The site of the last test. Kept with its result, not in the page: the page can be open twice (from
  /// home or the side menu, and from the routing options), and both show the same test.
  String get target => _target;
  String _target = '';

  /// Where a connection to [target] would go, from the program [process] when one is given.
  Future<void> test(String target, {String process = ''}) async {
    final trimmed = target.trim();
    if (trimmed.isEmpty) return;
    _target = trimmed;
    state = const AsyncLoading();
    final Either<String, RouteTestResponse> result;
    try {
      result = await ref.read(hiddifyCoreServiceProvider).testRoute(trimmed, process: process.trim()).run();
    } catch (e, stackTrace) {
      // testRoute turns only gRPC errors into a Left: anything else would leave the test loading
      loggy.warning("route test failed", e, stackTrace);
      if (ref.mounted) state = AsyncError<RouteTestResponse>(e, stackTrace);
      return;
    }
    if (!ref.mounted) return;
    state = result.match<AsyncValue<RouteTestResponse>>(
      (error) => AsyncError<RouteTestResponse>(error, StackTrace.current),
      (response) => AsyncData<RouteTestResponse>(response),
    );
  }

  void clear() => state = null;
}

/// Whether [connection] matches what the user typed in the filter: the site, the destination, the
/// program, the rule or a proxy of its chain.
bool connectionMatches(Connection connection, String filter) {
  final query = filter.trim().toLowerCase();
  if (query.isEmpty) return true;
  return [
    connection.host,
    connection.destination,
    connection.process,
    connection.rule,
    connection.protocol,
    ...connection.chain,
  ].any((field) => field.toLowerCase().contains(query));
}

/// A tag as the user reads it: the text after `§` marks hidden parts of a tag (`direct §hide§`).
String displayTag(String tag) {
  final index = tag.indexOf('§');
  return (index < 0 ? tag : tag.substring(0, index)).trim();
}

/// The program's file name, without its folders; the package name on Android.
String programName(String process) {
  if (process.isEmpty) return process;
  final parts = process.split(RegExp(r'[\\/]'));
  return parts.lastWhere((part) => part.isNotEmpty, orElse: () => process);
}
