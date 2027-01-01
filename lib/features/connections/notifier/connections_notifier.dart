import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/chain/notifier/chain_hop_filters.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connections/model/route_test_query.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/validators.dart';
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

/// The route test shown: its fields, and their result (null before the test and after a change of a
/// field, loading while it runs).
class RouteTestState {
  const RouteTestState(this.query, [this.result]);

  final RouteTestQuery query;
  final AsyncValue<RouteTestResponse>? result;
}

/// The route test: null while its card is closed. The fields are kept here with their result, not in
/// the page: the page can be open twice (from home or the side menu, and from the routing options) and
/// both show the same test, and its search box tests with the same fields as the card.
@riverpod
class RouteTestNotifier extends _$RouteTestNotifier with AppLogger {
  @override
  RouteTestState? build() {
    // connecting or disconnecting changes what answers the test, and how much of it
    ref.listen(serviceRunningProvider, (_, _) {
      if (state case final test?) state = RouteTestState(test.query);
    });
    return null;
  }

  /// Shows the card, with empty fields when it was closed.
  void open() => state ??= const RouteTestState(RouteTestQuery());

  /// Changes the fields. The result was of the old ones, so it goes; so does one still to come.
  void edit(RouteTestQuery query) {
    if (query != state?.query) state = RouteTestState(query);
  }

  /// Tests another site, or an IP address alone, from the same program, port and network. Each goes in
  /// its own field; the other field was of the old test, so it goes.
  Future<void> testSite(String target) {
    final query = state?.query ?? const RouteTestQuery();
    final site = target.trim();
    final address = _bareAddress(site);
    edit(
      address != null
          ? query.copyWith(target: '', address: address)
          : query.copyWith(target: site, address: site == query.target ? null : ''),
    );
    return test();
  }

  /// Where a connection as the fields say would go: by the running core, or, while not connected, by the
  /// active profile and the settings as they are now.
  Future<void> test() async {
    final query = state?.query;
    if (query == null || query.isEmpty) return;
    final running = state = RouteTestState(query, const AsyncLoading());
    AsyncValue<RouteTestResponse> result;
    try {
      final offline = ref.read(serviceRunningProvider) ? null : await _whatWouldRun();
      if (!ref.mounted) return;
      result = (await ref.read(hiddifyCoreServiceProvider).testRoute(query, offline: offline).run()).match(
        (error) => AsyncError<RouteTestResponse>(error, StackTrace.current),
        AsyncData<RouteTestResponse>.new,
      );
    } catch (e, stackTrace) {
      // testRoute turns only gRPC errors into a Left: anything else would leave the test loading
      loggy.warning("route test failed", e, stackTrace);
      result = AsyncError<RouteTestResponse>(e, stackTrace);
    }
    // closed, changed or tested again meanwhile
    if (!ref.mounted || !identical(state, running)) return;
    state = RouteTestState(query, result);
  }

  void close() => state = null;

  /// The profile and the options a connect would start with.
  Future<({String configPath, SingboxConfigOption options})> _whatWouldRun() async {
    final paths = ref.read(profilePathResolverProvider);
    final settings = ref.read(configOptionRepositoryProvider);
    final profile = await ref.read(activeProfileProvider.future);
    if (profile == null) throw const NoProfileToTest();
    final options = settings
        .fullOptionsOverrided(profile.profileOverride())
        .getOrElse((failure) => throw failure);
    return (
      configPath: paths.file(profile.id).path,
      options: await withChainProfileContentFrom(options, paths, ref.read(chainHopFiltersProvider).of),
    );
  }
}

/// The IP address [text] is, without the brackets of an IPv6 one; null when it is anything else, also
/// an address with a port.
String? _bareAddress(String text) {
  final address = text.startsWith('[') && text.endsWith(']') ? text.substring(1, text.length - 1) : text;
  return !address.contains('/') && isIpOrCidr(address) ? address : null;
}

/// A route is tested while not connected, and there is no profile to test it with.
class NoProfileToTest implements Exception {
  const NoProfileToTest();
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
