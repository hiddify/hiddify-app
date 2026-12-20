import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/desktop_control/desktop_actions.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/grpc_client_identity.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/grpc_stream_cancel.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_control_notifier.g.dart';

/// The file the command line reads to reach this app's core, under the base folder's `grpc/`
/// (hiddify-core cmd/cmd_app.go AppControlFile).
const appControlFile = 'app-control.json';

/// Control of the running app from the command line: `HiddifyCli app status|connect|...`
/// (hiddify-core cmd/cmd_app.go). The core relays each request (AppControl) to this listener,
/// which does what the app's own buttons do and answers with a text for the terminal.
///
/// Desktop only. The listener lives on the front core's channel, which is replaced whenever the core
/// is set up again; it subscribes again on [coreRestartSignalProvider] and when its stream ends.
@Riverpod(keepAlive: true)
class AppControlNotifier extends _$AppControlNotifier with AppLogger {
  static const _minResubscribeDelay = Duration(seconds: 2);
  static const _maxResubscribeDelay = Duration(seconds: 60);
  Duration _resubscribeDelay = _minResubscribeDelay;

  @override
  Future<void> build() async {
    if (!PlatformUtils.isDesktop) return;
    ref.watch(coreRestartSignalProvider);
    final core = ref.read(hiddifyCoreServiceProvider).core;
    if (!core.isInitialized()) return;
    final directories = await ref.read(appDirectoriesProvider.future);
    final endpoint = await core.appControlEndpoint(directories);
    if (endpoint == null) return;
    await _writeControlFile(directories.baseDir.path, endpoint.address, endpoint.serverCertificatePem);

    final client = core.fgClient;
    Timer? resubscribe;
    final subscription = client
        .appControlListener(Empty())
        .cancelOnUnsubscribeKeeping(8)
        .listen(
          (request) {
            _resubscribeDelay = _minResubscribeDelay;
            unawaited(
              _answer(request).then((response) => client.appControlReply(response)).catchError((Object e) {
                loggy.debug("app control: reply to [${request.command}] failed", e);
                return Empty();
              }),
            );
          },
          // a gRPC stream ends after its error: onDone then listens again
          onError: (Object e) => loggy.debug("app control listener failed", e),
          onDone: () {
            // the channel was replaced or the core went away: listen again, waiting longer while
            // it keeps failing
            resubscribe = Timer(_resubscribeDelay, ref.invalidateSelf);
            final doubled = _resubscribeDelay * 2;
            _resubscribeDelay = doubled < _maxResubscribeDelay ? doubled : _maxResubscribeDelay;
          },
        );
    ref.onDispose(() {
      resubscribe?.cancel();
      unawaited(subscription.cancel());
    });
  }

  /// Writes where the core listens and its certificate, for the command line. The client key
  /// beside it is made readable by this user alone first: whoever holds it controls the app, so
  /// when that fails nothing is written and the command line control stays off (the error).
  Future<void> _writeControlFile(String baseDir, String address, String serverCertificatePem) async {
    final dir = p.join(baseDir, 'grpc');
    // a key made by an older version may still be readable by others
    await restrictToOwner(File(p.join(dir, GrpcClientIdentity.privateKeyFile)));
    final file = File(p.join(dir, appControlFile));
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({'address': address, 'server_certificate': serverCertificatePem}),
      flush: true,
    );
    await temporary.rename(file.path);
  }

  Future<AppControlResponse> _answer(AppControlRequest request) async {
    loggy.info("app control: ${request.command} ${request.args.join(' ')}");
    try {
      final (ok, message) = await _run(request.command, request.args);
      return AppControlResponse(id: request.id, ok: ok, message: message);
    } catch (e, st) {
      loggy.warning("app control: ${request.command} failed", e, st);
      return AppControlResponse(id: request.id, ok: false, message: '$e');
    }
  }

  Future<(bool, String)> _run(String command, List<String> args) async {
    final argument = args.join(' ').trim();
    switch (command) {
      case 'status':
        return (true, await _status());
      case 'connect':
        return _refusedOr(await connectFromDesktop(ref), await _connectionAfterwards());
      case 'disconnect':
        return _refusedOr(await disconnectFromDesktop(ref), await _connectionAfterwards());
      case 'toggle':
        return _refusedOr(await toggleConnectionFromDesktop(ref), await _connectionAfterwards());
      case 'profiles':
        final profiles = await _profiles();
        return (true, profiles.map((e) => '${e.active ? '*' : ' '} ${e.name}  (${e.id})').join('\n'));
      case 'profile':
        final profiles = await _profiles();
        final found = matchByName(profiles, argument, id: (e) => e.id, name: (e) => e.name);
        if (found.error != null) return (false, found.error!);
        await selectProfile(ref.read, found.item!.id);
        return (true, 'Active profile: ${found.item!.name}');
      case 'proxies':
        final group = await _mainGroup();
        if (group == null) return (false, 'Not connected');
        final proxies = group.items.where((e) => e.isVisible);
        return (true, proxies.map((e) => '${e.tag == group.selected ? '*' : ' '} ${_proxyLine(e)}').join('\n'));
      case 'proxy':
        final group = await _mainGroup();
        if (group == null) return (false, 'Not connected');
        final found = matchByName(
          group.items.where((e) => e.isVisible).toList(),
          argument,
          id: (e) => e.tag,
          name: (e) => e.tagDisplay.isEmpty ? e.tag : e.tagDisplay,
        );
        if (found.error != null) return (false, found.error!);
        final refusal = await selectProxyFromDesktop(ref, group.tag, found.item!.tag);
        return _refusedOr(refusal, 'Selected: ${_proxyName(found.item!)}');
      case 'mode':
        final mode = ServiceMode.values.where((e) => e.key == argument || e.name == argument).firstOrNull;
        if (mode == null) {
          return (false, 'Unknown mode "$argument"; one of: ${ServiceMode.choices.map((e) => e.key).join(', ')}');
        }
        return _refusedOr(await setServiceModeFromDesktop(ref, mode), 'Mode: ${mode.key}');
      default:
        return (false, 'Unknown command "$command"; one of: $commands');
    }
  }

  static const commands = 'status, connect, disconnect, toggle, profiles, profile, proxies, proxy, mode';

  static (bool, String) _refusedOr(DesktopRefusal refusal, String done) =>
      refusal == null ? (true, done) : (false, refusal);

  Future<String> _connectionAfterwards() async {
    final t = await ref.read(translationsProvider.future);
    final status = await ref.read(connectionNotifierProvider.future);
    if (status case Disconnected(:final connectionFailure?)) {
      final failure = connectionFailure.present(t);
      return '${connectionStatusText(status)}: ${failure.message ?? failure.type}';
    }
    return connectionStatusText(status);
  }

  Future<String> _status() async {
    final status = await ref.read(connectionNotifierProvider.future);
    final profiles = await _profiles();
    final active = profiles.where((e) => e.active).firstOrNull;
    final lines = [
      'Connection: ${connectionStatusText(status)}',
      'Profile: ${active?.name ?? '-'}',
      'Mode: ${ref.read(ConfigOptions.serviceMode).key}',
    ];
    if (status.isRunning) {
      final group = await _mainGroup();
      final selected = group?.items.where((e) => e.tag == group.selected).firstOrNull;
      if (selected != null) lines.add('Proxy: ${_proxyLine(selected)}');
    }
    return lines.join('\n');
  }

  Future<List<ProfileEntity>> _profiles() async {
    final repo = await ref.read(profileRepositoryProvider.future);
    final result = await repo.watchAll().first;
    return result.getOrElse((err) => throw err);
  }

  /// The main group of the running connection's proxies; null when not connected.
  Future<OutboundGroup?> _mainGroup() async {
    if (!ref.read(serviceRunningProvider)) return null;
    final list = await ref
        .read(proxyRepositoryProvider)
        .watchProxies()
        .firstWhere((e) => e.isRight())
        .timeout(const Duration(seconds: 10));
    return list.getOrElse((_) => OutboundGroupList()).items.firstOrNull;
  }

  static String _proxyName(OutboundInfo proxy) => proxy.tagDisplay.isEmpty ? proxy.tag : proxy.tagDisplay;

  static String _proxyLine(OutboundInfo proxy) {
    final delay = proxy.urlTestDelay;
    final ping = delay <= 0 ? '' : (delay >= 65000 ? '  timeout' : '  ${delay}ms');
    return '${_proxyName(proxy)}$ping';
  }
}

/// The item of [items] that [query] names: the one whose id is [query], else whose name is (case
/// does not matter), else the only one whose name contains it. An error says why none was picked.
@visibleForTesting
({T? item, String? error}) matchByName<T>(
  List<T> items,
  String query, {
  required String Function(T) id,
  required String Function(T) name,
}) {
  if (query.isEmpty) return (item: null, error: 'Give a name');
  for (final item in items) {
    if (id(item) == query) return (item: item, error: null);
  }
  final lower = query.toLowerCase();
  final exact = items.where((e) => name(e).toLowerCase() == lower).toList();
  if (exact.length == 1) return (item: exact.single, error: null);
  final partial = exact.isNotEmpty ? exact : items.where((e) => name(e).toLowerCase().contains(lower)).toList();
  if (partial.length == 1) return (item: partial.single, error: null);
  if (partial.isEmpty) return (item: null, error: 'Nothing matches "$query"');
  return (item: null, error: 'Several match "$query": ${partial.take(10).map(name).join(', ')}');
}

/// The connection's state in the terminal's words (the app's own texts are for its buttons).
@visibleForTesting
String connectionStatusText(ConnectionStatus status) => switch (status) {
  Disconnected() => 'Disconnected',
  Connecting() => 'Connecting',
  Connected() => 'Connected',
  Waiting() => 'Connected, looking for a working proxy',
  NoAvailableProxies() => 'Connected, no proxy works',
  Disconnecting() => 'Disconnecting',
  HotReloading() => 'Applying changes',
};
