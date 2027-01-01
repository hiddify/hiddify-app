import 'dart:async';
import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/logger/core_logger.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connections/model/route_test_query.dart';
import 'package:hiddify/features/log/model/log_level.dart' as config_log_level;
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/connection_proxy.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_wrapper_stub.dart'
    if (dart.library.io) 'package:hiddify/hiddifycore/core_interface/core_interface_wrapper.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/grpc_errors.dart';
import 'package:hiddify/hiddifycore/grpc_stream_cancel.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart' as logging;
import 'package:rxdart/rxdart.dart';

/// The request every start, reload and restart sends the core for the profile at [path].
StartRequest coreStartRequest(String path, String name, bool disableMemoryLimit, {bool delayStart = false}) =>
    StartRequest(configPath: path, configName: name, disableMemoryLimit: disableMemoryLimit, delayStart: delayStart);

final _reloadLog = appLogger('core reload');

/// Hot reloads the core behind [client], which keeps it (and its connections) running. False when
/// the core can not (e.g. the TUN inbound changed) or the hot reload failed: the caller restarts
/// it then. The app ([HiddifyCoreService.reload]) and the widget's background tap use it.
Future<bool> hotReloadCore(CoreClient client, StartRequest request) async {
  try {
    final res = await client.hotReload(request);
    if (res.messageType == MessageType.EMPTY) return true;
    _reloadLog.info("hot reload not applied, restarting: ${res.messageType} ${res.message}");
  } on GrpcError catch (e) {
    _reloadLog.warning("hot reload failed, restarting: $e");
  }
  return false;
}

/// Why the core could not read a profile. [needPassword]: it is locked with a password that was not given, or was wrong.
typedef ConfigCheckFailure = ({String message, bool needPassword});

class HiddifyCoreService with InfraLogger {
  HiddifyCoreService(this.ref, {CoreInterface? core}) : core = core ?? getCoreInterface();
  final Ref ref;

  final CoreInterface core;

  CoreStatus currentState = const CoreStatus.stopped();
  final statusController = BehaviorSubject<CoreStatus>();
  final CallOptions? grpcOptions = null; //CallOptions(timeout: const Duration(milliseconds: 10000));
  final Map<String, StreamSubscription?> subscriptions = {};
  OutboundGroupList latest = OutboundGroupList();

  /// The options last sent to the core, which the connection runs with: they tell its mode and port.
  /// Null when this run of the app sent none: the connection was started from the tile, a shortcut
  /// or the widget, or by the app before it was closed.
  SingboxConfigOption? _sentOptions;

  /// What the connection runs with, told by the widget's background engine (home_widget_background):
  /// it does not start the connection, so [_sentOptions] is null there, and hears its status on iOS
  /// alone (once the core is set up); its downloads go through the connection too.
  /// Null when not connected.
  SingboxConfigOption? followed;

  /// How the core's downloads reach the connection while it runs, which they try first
  /// (FetchUrlRequest.proxy and .vpn): where the user's other apps go, the names looked up by the
  /// connection, not by this device (#2905). [noConnectionRoute] when not connected.
  ConnectionRoute get connectionRoute => switch (statusController.valueOrNull) {
    CoreStarted() || CoreWaiting() || CoreNoAvailableProxies() || CoreHotReloading() => connectionRouteOf(
      // the core runs with the settings: it starts from the last ones sent, and a change of them
      // reaches a running core
      _sentOptions ?? followed ?? ref.read(ConfigOptions.singboxConfigOptions),
    ),
    _ => connectionRouteOf(followed),
  };

  // Counts the stops the app sent, so a start knows when a stop came after it.
  final _stopRequests = BehaviorSubject<int>.seeded(0);

  /// How often the connection was asked to stop. A connect compares it after each wait: it must not start what
  /// the user has stopped meanwhile.
  int get stopRequests => _stopRequests.value;

  // Numbers the status listeners. Setting the core up again (when the app comes back) moves it on
  // before the old channel is closed, so the end of the old listener's stream isn't taken for the
  // core stopping; the new listener reports the core's real state first thing.
  int _statusListener = 0;

  // The end of the last setup or close of the app's own core. Going to the background closes the
  // core's server and coming back sets it up again, and neither waited for the other: a quick
  // switch away and back set up while the close was still on its way, found the server still up
  // and kept it, and the close then stopped it. Every call to the core failed after that,
  // refused, until the app was closed (hiddify/Hiddify-Manager#5723).
  Future<void> _frontInOrder = Future.value();

  /// Runs [action] once the setups and closes before it have ended.
  Future<T> _inFrontOrder<T>(Future<T> Function() action) {
    final result = _frontInOrder.then((_) => action());
    _frontInOrder = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  // The core has one set of options, which a start and a reload each read when they are asked for: the
  // options and the call that reads them go together, one pair at a time.
  Future<void> _optionsInOrder = Future.value();

  /// Runs [action], which sends the core options and may call what reads them, once those before it
  /// have ended.
  Future<T> _inOptionsOrder<T>(Future<T> Function() action) {
    final result = _optionsInOrder.then((_) => action());
    _optionsInOrder = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  // The core does not check two profiles at once.
  Future<void> _checksInOrder = Future.value();

  Future<T> _inChecksOrder<T>(Future<T> Function() action) {
    final result = _checksInOrder.then((_) => action());
    _checksInOrder = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// How long the check of a profile may take. The longest take about a minute; a check the core never answers must
  /// not hold back those after it.
  static const _checkLimit = Duration(minutes: 5);

  /// Makes [call], a start, reload or restart of the connection, with the connection's own options:
  /// a profile may have been checked with others since they were sent.
  Future<T> _withConnectionOptions<T>(Future<T> Function() call) => _inOptionsOrder(() async {
    if (_sentOptions case final options?) await _sendToConnection(options);
    return call();
  });

  /// Sends [options] to the core that holds the connection; one that has not started takes the ones
  /// the app's own core has kept.
  Future<void> _sendToConnection(SingboxConfigOption options) async {
    try {
      if (core.managesLifecycle) {
        await core.setOptions(options);
      } else {
        await core.bgClient.changeHiddifySettings(_settings(options));
      }
    } on GrpcError catch (e) {
      if (e.code != StatusCode.unavailable) rethrow;
      loggy.debug("background core is not started yet! $e");
    }
  }

  /// Sends [options] to the app's own core; not reaching it is a failure.
  Future<Either<String, Unit>> _sendToFront(SingboxConfigOption options) async {
    try {
      final res = await _onFront((c) => c.changeHiddifySettings(_settings(options)));
      if (res.messageType != MessageType.EMPTY) return left("${res.messageType} ${res.message}");
      return right(unit);
    } catch (e) {
      return left(e.toString());
    }
  }

  static ChangeHiddifySettingsRequest _settings(SingboxConfigOption options) =>
      ChangeHiddifySettingsRequest(hiddifySettingsJson: jsonEncode(options.toJson()));

  Future<void> init() async {
    await setup()
        .mapLeft((e) {
          loggy.error(e);
          if (PlatformUtils.isIOS) return;
          // a platform that reports the VPN's status itself will not say it again: the VPN may be up
          if (core.managedStatus == null || !statusController.hasValue) {
            statusController.add(const CoreStatus.stopped());
          }
          ref.read(inAppNotificationControllerProvider).showErrorToast(e);
        })
        .map((_) {
          loggy.info("Hiddify-core setup done");
          ref.read(coreRestartSignalProvider.notifier).restart();
        })
        .run();
  }

  /// Whether the app's own core is set up: false until a setup succeeds, and again once going to
  /// the background has closed it.
  bool _frontUp = false;

  /// The downloads running in the app's own core (fetchUrl, downloadFile). Going to the background
  /// does not close the core while one runs: the close would cancel it, and a download of the
  /// update or of a subscription the user just added should go on when they switch to another app.
  int _transfers = 0;

  /// Going to the background left the core open for a running download: it is closed when the
  /// last one ends, or kept, on its channel, when the app comes back first.
  bool _closeDeferred = false;

  /// Runs [transfer], a download in the app's own core, keeping the core open until it ends.
  Future<T> _whileTransferring<T>(Future<T> Function() transfer) async {
    _transfers++;
    try {
      return await transfer();
    } finally {
      _transfers--;
      if (_transfers == 0 && _closeDeferred) unawaited(_inFrontOrder(_closeIfDeferred));
    }
  }

  /// The client of the app's own core, for one call made now. It is taken once the setups and
  /// closes asked for before have ended: going to the background (the file picker is another
  /// screen) closes the core and coming back sets it up on a new channel, and a call made on the
  /// old channel in between waited for a server that was gone, then failed with "Connection
  /// shutting down" when the setup shut that channel (hiddify-app#2796). A core that is closed or
  /// was never set up (its setup failed at start, hiddify-app#2707) is set up first, and so is one
  /// that has gone since its setup (its process was given up on after crashing, desktop), which
  /// only a setup starts again; a failed setup is the error.
  Future<CoreClient> _front() => _inFrontOrder(() async {
    if (!_frontUp || core.frontNeedsSetup) {
      final setupResult = await _setup();
      if (setupResult.getLeft().toNullable() case final failure?) throw CoreSetupFailure(failure);
    }
    return core.fgClient;
  });

  /// Makes [call], a one-shot call, on the app's own core. A core that has gone since its setup
  /// without the app being told (its channel broke: on mobile nothing else notices, as
  /// [CoreInterface.frontNeedsSetup] watches only a desktop core process) is set up again, and the
  /// call made once more on the new channel. Without this every later call failed the same way
  /// until going to the background and back set the core up.
  Future<R> _onFront<R>(Future<R> Function(CoreClient client) call) async {
    final client = await _front();
    try {
      return await call(client);
    } catch (e) {
      if (!_frontGone(client, e)) rethrow;
      loggy.warning("the app's own core was gone, setting it up again: $e");
      return call(await _front());
    }
  }

  /// Whether [error], of a call made on [client], says the app's own core is gone; it is then set
  /// up again by the next call, unless a setup already replaced that client.
  bool _frontGone(CoreClient client, Object error) {
    final gone =
        isCoreGoneError(error) ||
        (error is GrpcError && (error.message ?? '').contains('Connection shutting down'));
    if (gone && identical(client, core.fgClient)) _frontUp = false;
    return gone;
  }

  /// validates config by path and save it
  ///
  /// [path] is used to save validated config
  /// [tempPath] includes base config, possibly invalid
  /// [debug] indicates if debug mode (avoid in prod)

  ///
  /// [hwid] opens an encodify text locked for this device.
  ///
  /// The profile is checked with [options], its own. They do not stay in the core: the connection's
  /// are put back after the check, as the core starts with the last ones it was sent when the system
  /// or a widget starts it. When this run of the app sent none, [connectionOptions] tells them.
  ///
  /// The connection does not wait for the check, which can take a minute: it sends its own options with
  /// each start and reload, and the core reads a profile (`Parse`) the same with any options.
  ///
  /// [password] opens a content locked with one; the failure tells when it needs it, or when it is wrong.
  TaskEither<ConfigCheckFailure, Unit> validateConfigByPath(
    String path,
    String tempPath,
    bool debug, {
    required SingboxConfigOption options,
    Future<SingboxConfigOption?> Function()? connectionOptions,
    String hwid = '',
    String password = '',
    SkippedLinksCallback? onSkipped,
  }) => TaskEither(
    () => _inChecksOrder(() async {
      final sent = await _inOptionsOrder(() => _sendToFront(options));
      if (sent.getLeft().toNullable() case final error?) return left((message: error, needPassword: false));
      try {
        return await _parse(path, tempPath, hwid, password, onSkipped);
      } finally {
        await _inOptionsOrder(() => _putConnectionOptionsBack(connectionOptions));
      }
    }),
  );

  Future<void> _putConnectionOptionsBack(Future<SingboxConfigOption?> Function()? unsent) async {
    try {
      final options = _sentOptions ?? await unsent?.call();
      if (options == null) return;
      if (core.managesLifecycle) return await core.setOptions(options);
      final sent = await _sendToFront(options);
      if (sent.getLeft().toNullable() case final error?) throw StateError(error);
    } catch (error) {
      loggy.warning("could not put the connection's options back: $error");
    }
  }

  Future<Either<ConfigCheckFailure, Unit>> _parse(
    String path,
    String tempPath,
    String hwid,
    String password,
    SkippedLinksCallback? onSkipped,
  ) async {
      final request = ParseRequest(
        tempPath: tempPath,
        configPath: path,
        debug: false,
        hwid: hwid,
        password: password,
      );
      try {
        final response = await _onFront((c) => c.parse(request, options: CallOptions(timeout: _checkLimit)));
        if (response.responseCode != ResponseCode.OK) {
          return left((message: _parseFailure(response), needPassword: response.needPassword));
        }
        if (response.skippedLinks > 0) {
          loggy.warning("${response.skippedLinks} links could not be read, the first: ${response.skippedReason}");
          onSkipped?.call((
            count: response.skippedLinks,
            reason: response.skippedReason,
            links: [
              for (final link in response.skipped)
                (file: null, number: link.number, name: link.name, reason: link.reason),
            ],
          ));
        }
      } catch (e) {
        return left((message: e.toString(), needPassword: false));
      }
      return right(unit);
  }

  /// Turns the encrypted profile at [path] into a plain one with its decryption [password]. The
  /// response tells a wrong password by need_password.
  Future<ParseResponse> unlockConfig(String path, String password) =>
      _onFront((c) => c.parse(ParseRequest(tempPath: path, configPath: path, unlock: true, password: password)));

  /// The diagnostics report the app's own core writes and encrypts (hiddify-core/v2/hcore/
  /// diagnostics.go). A core that cannot be set up throws [CoreSetupFailure], which says why.
  Future<ExportDiagnosticsResponse> exportDiagnostics(ExportDiagnosticsRequest request) async =>
      (await _front()).exportDiagnostics(request);

  /// Decodes an encodify text of any method; [secrets] are tried in order on a locked one.
  Future<EncodifyDecodeResponse> encodifyDecode(String text, List<String> secrets) =>
      _onFront((c) => c.encodifyDecode(EncodifyDecodeRequest(text: text, secrets: secrets)));

  /// Writes [content] as encodify text. [carrier] is the ordinary text the methods that hide data
  /// inside a text (zwc, stealth) hide it in; empty for the one built in for [lang].
  Future<EncodifyEncodeResponse> encodifyEncode(
    String content, {
    String method = '',
    String lang = '',
    String secret = '',
    String carrier = '',
  }) => _onFront(
    (c) => c.encodifyEncode(
      EncodifyEncodeRequest(content: utf8.encode(content), method: method, lang: lang, secret: secret, carrier: carrier),
    ),
  );

  /// Encrypts [content] with the app public key, [mode] fields or full, with an optional
  /// decryption [password].
  Future<ConfigEncryptResponse> configEncrypt(String content, {required String mode, String password = ''}) =>
      _onFront((c) => c.configEncrypt(
        ConfigEncryptRequest(content: utf8.encode(content), mode: mode, password: password),
      ));

  /// The proxies of [content], a config, as share links. An encrypted config is refused, in the response.
  Future<ExportLinksResponse> exportLinks(String content) =>
      _onFront((c) => c.exportLinks(ExportLinksRequest(content: utf8.encode(content))));

  /// The user's GitHub proxy for a download. With [httpsOnly], for what the app then runs (its update and the
  /// SHA-256 that update is checked with), not one with an http address: anyone on the way could change both (#3211).
  String _githubMirror({required bool httpsOnly}) {
    final mirror = ref.read(ConfigOptions.githubProxy).trim();
    if (!httpsOnly || mirror.isEmpty || Uri.tryParse(mirror)?.scheme == 'https') return mirror;
    loggy.info('the GitHub proxy is not https, so the app update does not use it');
    return '';
  }

  /// How [content] is protected, without revealing it; empty content gives the app public key.
  Future<ConfigInspectResponse> configInspect(String content) =>
      _onFront((c) => c.configInspect(ConfigInspectRequest(content: utf8.encode(content))));

  /// Why the core could not read a profile, in its words.
  static String _parseFailure(ParseResponse response) =>
      response.message.isEmpty ? '${response.responseCode}' : response.message;

  /// Downloads [url] in the core, with the TLS handshake of Chrome; [cancel] completing stops it.
  /// A status other than 2xx is a response, not an error. Every download of the app goes through
  /// here: when the direct download gets no answer, the core tries a file on GitHub on jsDelivr
  /// and then through the user's GitHub proxy, and any other https URL again with its TLS
  /// ClientHello fragmented (`FetchUrlResponse.via` tells which way it came).
  /// A subscription that comes with few proxies or none is asked for as [otherUserAgents] too, and the
  /// answer with the most is returned.
  /// With [httpsMirrorOnly] a GitHub proxy with an http address is not used ([_githubMirror]).
  /// A server with the key [trustedKey] is taken whatever its certificate says (TrustedServers).
  Future<FetchUrlResponse> fetchUrl(
    String url, {
    required String userAgent,
    required Duration timeout,
    Map<String, String> headers = const {},
    List<String> otherUserAgents = const [],
    Future<void>? cancel,
    bool httpsMirrorOnly = false,
    String trustedKey = '',
  }) => _whileTransferring(() async {
    final front = _front();
    // a cancel that comes while waiting for the core ends the wait: the core is not asked at all
    final client = cancel == null
        ? await front
        : await Future.any<CoreClient?>([front, cancel.then<CoreClient?>((_) => null)]);
    if (client == null) throw const GrpcError.cancelled('cancelled while waiting for the core');
    final route = connectionRoute;
    final call = client.fetchUrl(
      FetchUrlRequest(
        url: url,
        userAgent: userAgent,
        otherUserAgents: otherUserAgents,
        timeoutMs: timeout.inMilliseconds,
        headers: [for (final MapEntry(:key, :value) in headers.entries) HttpHeader(name: key, value: value)],
        githubProxy: _githubMirror(httpsOnly: httpsMirrorOnly),
        proxy: route.proxy,
        vpn: route.vpn,
        trustedKey: trustedKey,
      ),
    );
    if (cancel != null) unawaited(cancel.then((_) => call.cancel()));
    try {
      return await call;
    } catch (e) {
      _frontGone(client, e);
      rethrow;
    }
  });

  /// Downloads [url] to the file at [path] in the core, the ways [fetchUrl] tries, with no size
  /// limit; [onProgress] is told the bytes received and the size the server announced (-1: none).
  /// [cancel] completing stops it. Returns the last progress, which tells whether the file came.
  /// [httpsMirrorOnly] is as in [fetchUrl].
  Future<DownloadFileProgress> downloadFile(
    String url,
    String path, {
    required String userAgent,
    void Function(int received, int total)? onProgress,
    Future<void>? cancel,
    bool httpsMirrorOnly = false,
  }) => _whileTransferring(() async {
    final front = _front();
    final client = cancel == null
        ? await front
        : await Future.any<CoreClient?>([front, cancel.then<CoreClient?>((_) => null)]);
    if (client == null) throw const GrpcError.cancelled('cancelled while waiting for the core');
    final route = connectionRoute;
    final call = client.downloadFile(
      DownloadFileRequest(
        url: url,
        path: path,
        userAgent: userAgent,
        githubProxy: _githubMirror(httpsOnly: httpsMirrorOnly),
        proxy: route.proxy,
        vpn: route.vpn,
      ),
    );
    if (cancel != null) unawaited(cancel.then((_) => call.cancel()));
    try {
      await for (final progress in call) {
        if (progress.done) return progress;
        onProgress?.call(progress.received.toInt(), progress.total.toInt());
      }
    } catch (e) {
      _frontGone(client, e);
      rethrow;
    }
    throw const GrpcError.unknown('the download ended without a result');
  });

  TaskEither<String, String> generateFullConfigByPath(String path) {
    return TaskEither(() async {
      try {
        final response = await _onFront((c) => c.parse(ParseRequest(configPath: path, debug: false)));
        if (response.responseCode != ResponseCode.OK) return left("${response.responseCode} ${response.message}");
        return right(response.content);
      } catch (e) {
        // a core that could not be set up or reached is this task's failure, not a thrown error
        return left(e.toString());
      }
    });
  }

  /// What the core makes of [content] (proxy links, a subscription body or a config): the sing-box
  /// config as JSON, saved nowhere. A text the core cannot read is the failure, in its words; a protected
  /// profile (its proxies are sealed for that profile alone) is null.
  TaskEither<String, String?> parseContent(String content) {
    return TaskEither(() async {
      try {
        final response = await _onFront((c) => c.parse(ParseRequest(content: content, debug: false)));
        if (response.responseCode != ResponseCode.OK) return left(_parseFailure(response));
        if (response.protection != Protection.PROTECTION_NONE) return right(null);
        return right(response.content);
      } catch (e) {
        return left(e.toString());
      }
    });
  }

  TaskEither<String, Unit> setup() {
    return TaskEither(
      () => _inFrontOrder(() async {
        // back from the background before a running download ended: the core was never closed,
        // and a new channel would cancel the download on the old one
        if (_closeDeferred && _frontUp && !core.frontNeedsSetup) {
          _closeDeferred = false;
          return right(unit);
        }
        _closeDeferred = false;
        return _setup();
      }),
    );
  }

  Future<Either<String, Unit>> _setup() async {
    // the status listener in place stops counting before its channel is replaced
    _statusListener++;
    _frontUp = false;
    try {
      final directories = ref.read(appDirectoriesProvider).requireValue;
      final debug = kDebugMode || ref.read(ConfigOptions.logLevel).isVerbose;
      // 1 = GRPC_NORMAL (mTLS); 3 = GRPC_NORMAL_INSECURE
      final setupResponse = await core.setup(directories, debug, 1);

      if (setupResponse.isNotEmpty) {
        return left(setupResponse);
      }
      _frontUp = true;

      await startListeningLogs("fg", core.fgClient);
      if (core.clientChanges != null && !subscriptions.containsKey('managedClients')) {
        subscriptions['managedClients'] = core.clientChanges!.listen((_) async {
          await startListeningLogs('bg', core.bgClient);
          ref.read(coreRestartSignalProvider.notifier).restart();
        });
      }
      // await startListeningStatus("fg", core.fgClient);
      if (!core.isSingleChannel()) {
        await startListeningLogs("bg", core.bgClient);
      }
      // Prefer managedStatus (already seeded from native VPN sync on mobile) over
      // replaying a stale currentState; publishing Stopped here made the home
      // connect button jump on resume from Recent Apps.
      if (core.managedStatus == null) {
        statusController.add(currentState);
      }
      await startListeningStatus("bg", core.bgClient);
      // ref.read(coreRestartSignalProvider.notifier).restart();
      return right(unit);
    } catch (e) {
      return left(e.toString());
    }
  }

  /// Sends [options], the ones the connection is to run with, to the core.
  TaskEither<String, Unit> changeOptions(SingboxConfigOption options) => TaskEither(
    () => _inOptionsOrder(() async {
      loggy.debug("changing options");
      if (!core.managesLifecycle) {
        // the app's own core keeps them for a start by the system: not reaching it is a failure, not
        // a background core that has not started
        final sent = await _sendToFront(options);
        if (sent.isLeft()) return sent;
      }
      await _sendToConnection(options);
      _sentOptions = options;
      return right(unit);
    }),
  );

  TaskEither<ConnectionFailure, Unit> start(String path, String name, bool disableMemoryLimit) {
    return TaskEither(() async {
      final stops = _stopRequests.value;
      // the last connection's list, or a new one would first show its proxies and flags
      latest = OutboundGroupList();
      statusController.add(currentState = const CoreStatus.starting());
      loggy.debug("starting");
      if (core.managesLifecycle) {
        try {
          if (!await _startManaged(path, name, disableMemoryLimit, stops)) return right(unit);
          await startListeningLogs('bg', core.bgClient);
          ref.read(coreRestartSignalProvider.notifier).restart();
          return right(unit);
        } on StartReplaced {
          return _replaced();
        } catch (error, stackTrace) {
          final failure = ConnectionFailure.fromError(error, stackTrace);
          statusController.add(currentState = const CoreStatus.stopped());
          return left(failure);
        }
      }
      final background = await core.setupBackground(path, name);
      if (background != const CoreStatus.started()) {
        statusController.add(currentState = const CoreStatus.stopped());
        // the user disconnected while the background core was starting, which stopped it: the start
        // was cancelled, it did not fail
        if (_stopRequests.value != stops) return right(unit);
        return left(background.getCoreAlert() ?? const ConnectionFailure.unexpected("failed to start core"));
      }
      // Armed again on every connect, not only when there are two channels.
      // listenSingle drops a subscription for good when its stream errors, and
      // a gRPC connection being terminated does exactly that, so a listener
      // armed once at setup does not survive the engine restarting. Re-listening
      // is idempotent: listenSingle cancels the previous one for the same key.
      await startListeningLogs("fg", core.fgClient);
      if (!core.isSingleChannel()) await startListeningLogs("bg", core.bgClient);
      // the start's outcome arrives only on the status stream, so it must be listened to
      if (!core.isSingleChannel() || !subscriptions.containsKey("bgStatusListener")) {
        await startListeningStatus("bg", core.bgClient);
      }
      // the user disconnected while the start was being prepared
      if (_stopRequests.value != stops) return right(unit);
      try {
        final outcome = await _startAndWait(
          stops,
          (client) => client.start(coreStartRequest(path, name, disableMemoryLimit)),
        );
        ref.read(coreRestartSignalProvider.notifier).restart();
        if (outcome case CoreStopped(alert: _?)) return left(_startFailure(outcome));
      } on GrpcError catch (e) {
        loggy.error("failed to start bg core: $e");
        ref.read(coreRestartSignalProvider.notifier).restart();
        if (e.code == StatusCode.unavailable) {
          return left(const ConnectionFailure.unexpected("background core is not started yet!"));
        }
        return left(ConnectionFailure.unexpected(e.message ?? "failed to start background core"));
      }

      return right(unit);
    });
  }

  /// Sends a start or restart and returns how it ended. The core answers at once and reports the
  /// outcome only on the status stream: STARTING, then STARTED or STOPPED. A restart stops first,
  /// so a STOPPED before STARTING is not the outcome. A stop the app sends after [stops] ends the
  /// wait as stopped: the core then drops the start, possibly without reporting STARTING.
  Future<CoreStatus> _startAndWait(int stops, Future<CoreInfoResponse> Function(CoreClient client) send) async {
    final outcome = Completer<CoreStatus>();
    void complete(CoreStatus status) {
      if (!outcome.isCompleted) outcome.complete(status);
    }

    var starting = false;
    // skips the status the subject replays: it is from before this request
    final statuses = statusController.stream.skip(statusController.hasValue ? 1 : 0).listen((status) {
      if (status is CoreStarting) starting = true;
      // the service is up once it is waiting for a ping; the core goes on to started by itself
      if (status is CoreStarted ||
          status is CoreWaiting ||
          status is CoreNoAvailableProxies ||
          (starting && status is CoreStopped)) {
        complete(status);
      }
    });
    final stopped = _stopRequests.where((n) => n != stops).listen((_) => complete(const CoreStatus.stopped()));
    try {
      final res = await _withConnectionOptions(() async {
        // the user stopped it while a profile was being checked: it is not sent after that stop
        if (_stopRequests.value != stops) return CoreInfoResponse(messageType: MessageType.EMPTY);
        return send(core.bgClient);
      });
      // the core is started only once it is stopped; the app asks again after it reports STOPPED
      if (res.messageType == MessageType.INSTANCE_NOT_STOPPED) {
        return CoreStatus.stopped(alert: CoreAlert.alreadyStarted, message: res.message);
      }
      if (res.messageType == MessageType.ALREADY_STARTED) {
        if (res.coreState == CoreStates.STARTED) return const CoreStatus.started();
        if (res.coreState == CoreStates.WAITING) return const CoreStatus.waiting();
        if (res.coreState == CoreStates.NO_AVAILABLE_PROXIES) return const CoreStatus.noAvailableProxies();
        // a start queued earlier will report the outcome; its STARTING may have gone already
        starting = true;
      }
      return await outcome.future;
    } finally {
      await statuses.cancel();
      await stopped.cancel();
    }
  }

  /// Starts a core that manages its lifecycle. A VPN runs in a core of its own; a proxy mode may run in
  /// the app's own core, which checks the profiles too, so the start and a check take turns.
  /// False when it was stopped, after [stops], while it waited for its turn.
  Future<bool> _startManaged(String path, String name, bool disableMemoryLimit, int stops) {
    Future<bool> start() async {
      if (_stopRequests.value != stops) return false;
      await core.startManaged(path, name, disableMemoryLimit);
      return true;
    }

    return _sentOptions?.enableTun ?? false ? start() : _withConnectionOptions(start);
  }

  /// The end of a start or restart that a newer one took the place of: it did not fail, and the status
  /// is the newer one's.
  Either<T, Unit> _replaced<T>() {
    loggy.info("a newer start took the place of this one");
    return right(unit);
  }

  /// The failure for a start that ended stopped with an alert.
  ConnectionFailure _startFailure(CoreStopped stopped) {
    final message = stopped.message ?? "";
    // before the "denied" below, which would take the system's refusal of the TUN or a port for a missing
    // VPN permission
    final refused = ConnectionFailure.fromCoreMessage(message);
    if (refused != null) return refused;
    final alert = message.contains("denied") ? CoreAlert.requestVPNPermission : stopped.alert;
    return CoreStatus.stopped(alert: alert, message: message).getCoreAlert() ??
        ConnectionFailure.unexpected("failed to start core: $message");
  }

  /// [byUser]: see [CoreInterface.stop].
  TaskEither<String, Unit> stop({bool byUser = true}) {
    return TaskEither(() async {
      loggy.debug("stopping");
      // a start still waiting gives up, whoever manages the core
      _stopRequests.add(_stopRequests.value + 1);
      await _keepPanelTraffic();
      // Mobile (and macOS) publish status via managedStatus from the platform VPN
      // service. Waiting on gRPC stop *before* the platform stop deadlocks: the
      // EventChannel only emits Stopped after MethodChannel stop runs (#2395).
      if (core.managesLifecycle || core.managedStatus != null) {
        try {
          // Bound like _stopAndWait: a hung VPN channel must not leave Disconnecting forever.
          await core.stop(byUser: byUser).timeout(
            const Duration(seconds: 12),
            onTimeout: () {
              loggy.warning("managed core stop timed out after 12s");
              return false;
            },
          );
          statusController.add(currentState = const CoreStatus.stopped());
          return right(unit);
        } catch (error) {
          statusController.add(currentState = const CoreStatus.stopped());
          return left(error.toString());
        }
      }
      var errMsg = "";
      try {
        await _stopAndWait();
      } on GrpcError catch (e) {
        if (e.code == StatusCode.unknown && !(e.message?.contains("HTTP/2") ?? false)) {
          errMsg = e.message ?? "failed to stop core: $e";

          loggy.error("failed to stop bg core: $e");
        }
      } catch (e) {
        loggy.error("failed to stop bg core: $e");
        // left("failed to stop core: $e");
      }
      if (!await core.stop(byUser: byUser)) {}
      statusController.add(currentState = const CoreStatus.stopped());
      if (errMsg.isNotEmpty) return left(errMsg);
      return right(unit);
    });
  }

  /// Sends a stop and waits for the core to report STOPPED; the core answers the call at once.
  /// The wait is bounded, so a core that stops reporting cannot leave the app disconnecting.
  Future<void> _stopAndWait() async {
    final stopped = statusController.stream.skip(statusController.hasValue ? 1 : 0).whereType<CoreStopped>().first;
    final res = await core.bgClient
        .stop(Empty())
        .timeout(
          const Duration(seconds: 8),
          onTimeout: () {
            loggy.warning("gRPC stop timed out after 8s");
            return CoreInfoResponse(messageType: MessageType.EMPTY, coreState: CoreStates.STOPPED);
          },
        );
    // ALREADY_STOPPED while a stop is still running: its STOPPED is yet to come
    if (res.messageType == MessageType.ALREADY_STOPPED && res.coreState == CoreStates.STOPPED) return;
    await stopped.timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        loggy.warning("core did not report stopped in time");
        return const CoreStopped();
      },
    );
  }

  /// Applies a changed config to the running core: first as a hot reload, which keeps the core
  /// (and its connections) running; when the core cannot hot reload it (e.g. the TUN inbound
  /// changed) or the hot reload fails, the core is restarted instead.
  TaskEither<String, Unit> reload(String path, String name, bool disableMemoryLimit) {
    return TaskEither(() async {
      loggy.debug("hot reloading");
      // a connection in the VPN service or a Network Extension reloads there: their control port
      // refuses the core's own hot reload
      final managed = await core.reloadManaged(path, name, disableMemoryLimit);
      if (managed == true) {
        // as after a restart, but the connection stays up: the listeners on the engine follow the
        // reloaded config (its outbounds, its status)
        await startListeningLogs('bg', core.bgClient);
        ref.read(coreRestartSignalProvider.notifier).restart();
        return right(unit);
      }
      if (managed == null &&
          await _withConnectionOptions(
            () => hotReloadCore(core.bgClient, coreStartRequest(path, name, disableMemoryLimit)),
          )) {
        return right(unit);
      }
      return restart(path, name, disableMemoryLimit).run();
    });
  }

  TaskEither<String, Unit> restart(String path, String name, bool disableMemoryLimit) {
    return TaskEither(() async {
      final stops = _stopRequests.value;
      loggy.debug("restarting");
      // as in [start]: the new run would first show the errors of the last one, and the user was asked again for the
      // password or the trust just given
      latest = OutboundGroupList();
      if (core.managesLifecycle) {
        try {
          // a connection in the VPN service restarts there, without being torn down and installed
          // again; otherwise (or moving out of it) it starts anew
          if (await core.restartManaged(path, name, disableMemoryLimit) != true) {
            if (!await _startManaged(path, name, disableMemoryLimit, stops)) return right(unit);
          }
          await startListeningLogs('bg', core.bgClient);
          ref.read(coreRestartSignalProvider.notifier).restart();
          return right(unit);
        } on StartReplaced {
          return _replaced();
        } catch (error) {
          statusController.add(currentState = CoreStatus.stopped(message: error.toString()));
          return left(error.toString());
        }
      }
      // if (!await core.restart(path, name)) {
      try {
        final outcome = await _startAndWait(
          _stopRequests.value,
          (client) => client.restart(coreStartRequest(path, name, disableMemoryLimit, delayStart: true)),
        );
        if (outcome case CoreStopped(alert: _?, :final message)) return left(message ?? "failed to restart core");
      } on GrpcError catch (e) {
        loggy.error("failed to restart bg core: $e");
        if (e.code == StatusCode.unknown && !(e.message?.contains("HTTP/2 error") ?? false)) {
          return left("${e.message}");
        }
      }

      return right(unit);
      // await stop().run();
      // return await start(path, name, disableMemoryLimit).run();
      // }
      // if (!core.isSingleChannel()) {
      //   await startListeningStatus("bg", core.bgClient);
      //   await startListeningLogs("bg", core.bgClient);
      // }
      // return right(unit);
    });
  }

  /// The error of [resetTunnel] when the user did not let the app add its VPN profile.
  static const vpnPermissionRefused = 'VPN_PERMISSION';

  TaskEither<String, Unit> resetTunnel() {
    return TaskEither(() async {
      if (!PlatformUtils.isIOS && !PlatformUtils.isMacOS) {
        throw UnimplementedError("reset tunnel function unavailable on platform");
      }

      // loggy.debug("resetting tunnel");
      try {
        if (await core.resetTunnel()) return right(unit);
      } on PlatformException catch (e) {
        return left(e.code == vpnPermissionRefused ? e.code : e.message ?? e.code);
      } catch (e) {
        // a core that does not stop: the user asked for this and has to hear that it failed
        return left('$e');
      }
      return left("failed to reset tunnel");
    });
  }

  // Stream<List<OutboundGroup>> watchGroups() async* {
  //   loggy.debug("watching groups");
  //   yield* core.bgClient.outboundsInfo(Empty()).map((event) => event.items);
  //   // res?.cancel();
  // }

  /// Every group the core lists, the main one ("select") first.
  Stream<OutboundGroupList> watchGroups() async* {
    loggy.debug("watching group");
    // interrupt managed by core

    if (!core.isInitialized()) {
      loggy.debug("core is not initialized, returning empty group stream");
      return;
    }
    try {
      yield* core.bgClient.outboundsInfo(Empty()).cancelOnUnsubscribe;
    } catch (e) {
      loggy.error("error watching group: $e");
      rethrow;
    }
    // //emitting first event immediately
    // yield* core.bgClient.outboundsInfo(Empty()).take(1).map((event) => event.items.isEmpty ? null : event.items.first);
    // //emitting other event after every 4 seconds(latest event)
    // yield* core.bgClient.outboundsInfo(Empty()).throttleTime(const Duration(seconds: 4), leading: false, trailing: true).map((event) => event.items.isEmpty ? null : event.items.first);
  }

  Stream<OutboundGroupList> watchActiveGroups() async* {
    loggy.info("watching active groups");

    if (!core.isInitialized()) {
      loggy.debug("core is not initialized, returning empty group stream");
      return;
    }

    try {
      yield* core.bgClient
          .mainOutboundsInfo(Empty())
          .cancelOnUnsubscribe
          .map((event) => latest = event)
          .startWith(latest);
    } catch (e) {
      loggy.error("error watching active groups: $e");
      rethrow;
    }
  }

  //
  // Stream<SingboxStatus> watchStatus() => _status;

  Stream<SystemInfo> watchStats() {
    loggy.debug("watching stats");
    try {
      return core.bgClient.getSystemInfoStream(Empty()).cancelOnUnsubscribe;
    } catch (e) {
      loggy.error("error watching stats: $e");
      rethrow;
    }
  }

  TaskEither<String, Unit> selectOutbound(String groupTag, String outboundTag) {
    return TaskEither(() async {
      loggy.debug("selecting outbound");
      try {
        final res = await core.bgClient.selectOutbound(
          SelectOutboundRequest(groupTag: groupTag, outboundTag: outboundTag),
          options: CallOptions(timeout: const Duration(seconds: 1)),
        );
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");

        return right(unit);
      } catch (e) {
        loggy.error("error selecting outbound: $e");
        rethrow;
      }
    });
  }

  /// Tests [tag] (a proxy, or a group: the proxies it uses), or, when given, the proxies [tags]:
  /// a few at a time, also the ones keep top left at rest.
  TaskEither<String, Unit> urlTest(String tag, {List<String> tags = const []}) {
    return TaskEither(() async {
      loggy.debug("url test");
      try {
        final res = await core.bgClient.urlTest(UrlTestRequest(tag: tag, tags: tags));
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");

        return right(unit);
      } catch (e) {
        loggy.error("error in url test: $e");
        rethrow;
      }
    });
  }

  /// Starts a deep search on [tag], a proxy whose search for a way through (WARP endpoint
  /// scanner, Psiphon CDN edge scanner) found nothing in its time (deepSearchAvailable): it
  /// searches on with no time limit and more workers, possibly for hours.
  TaskEither<String, Unit> startDeepSearch(String tag) {
    return TaskEither(() async {
      loggy.debug("starting deep search");
      try {
        final res = await core.bgClient.startDeepSearch(DeepSearchRequest(tag: tag));
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");

        return right(unit);
      } catch (e) {
        loggy.error("error starting deep search: $e");
        rethrow;
      }
    });
  }

  /// Gives [values], the user's answers by their field's key, to the VPN server of [tag] that waits for
  /// them with the form [id] (OutboundInfo.authChallenge), or [browser], what the page of its sign-in ended with.
  /// They are never logged.
  TaskEither<String, Unit> answerAuthChallenge(
    String tag,
    String id,
    Map<String, String> values, {
    AuthBrowserResult? browser,
  }) {
    return TaskEither(() async {
      try {
        final res = await core.bgClient.answerAuthChallenge(
          AnswerAuthChallengeRequest(tag: tag, id: id, values: values.entries, browser: browser),
          options: CallOptions(timeout: const Duration(seconds: 5)),
        );
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");
        return right(unit);
      } on GrpcError catch (e) {
        return left(e.message ?? e.codeName);
      }
    });
  }

  /// The port, on this device, of the HTTP proxy the sign-in page of [tag] (AuthChallenge.browser) goes through: the
  /// connection itself waits for that sign-in. It is open while the stream is listened to.
  Stream<int> signInProxy(String tag, String id) =>
      core.bgClient.signInProxy(SignInProxyRequest(tag: tag, id: id)).cancelOnUnsubscribe.map((info) => info.port);

  /// Turns IPv4 forwarding off on the adapter that keeps the VPN from working
  /// (CoreStatus.noAvailableProxies), until the core stops. The core then tests the proxies again.
  TaskEither<String, Unit> disableEgressForwarding() {
    return TaskEither(() async {
      try {
        final res = await core.bgClient.disableEgressForwarding(
          Empty(),
          options: CallOptions(timeout: const Duration(seconds: 5)),
        );
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");
        return right(unit);
      } on GrpcError catch (e) {
        return left(e.message ?? e.codeName);
      }
    });
  }

  /// Checks, through [tag] (a proxy, or a group: the proxy it uses now), whether services such as
  /// ChatGPT, Netflix or Google Search work and where they place it. The whole report comes again
  /// as each service answers, the last one done; cancelling the subscription stops the checks.
  Stream<ServiceCheckReport> checkServices(String tag) {
    loggy.debug("checking services");
    return core.bgClient.checkServices(ServiceCheckRequest(tag: tag)).cancelOnUnsubscribe;
  }

  /// Checks, on the front core and without any proxy, what the network lets through (HTTP, DNS,
  /// TLS, QUIC, IPv6) and which kind of protocol can get out. The whole report comes again as each
  /// check answers, the last one done; cancelling the subscription stops the checks.
  Stream<NetworkCheckReport> networkCheck() async* {
    loggy.debug("checking the network");
    final client = await _front();
    yield* client.networkCheck(Empty()).cancelOnUnsubscribe;
  }

  /// Runs FilterNet on the front core, without any proxy: its progress, then the last event with
  /// `done` and the HTML report. Cancelling the subscription stops the run.
  Stream<FilternetReportEvent> filternetReport(FilternetReportRequest request) async* {
    loggy.debug("running the filternet report, region ${request.region}");
    final client = await _front();
    yield* client.filternetReport(request).cancelOnUnsubscribe;
  }

  /// The tag that [config], the content of the profile as saved, has for the proxy that runs as [tag]. The two
  /// differ once an update of the profile renamed or renumbered the proxy: it keeps the tag it runs with.
  TaskEither<String, String> tagInProfile(String tag, String config) {
    return TaskEither(() async {
      try {
        final res = await core.bgClient.tagInProfile(
          TagInProfileRequest(tag: tag, configContent: config),
          options: CallOptions(timeout: const Duration(seconds: 15)),
        );
        return res.tag.isEmpty ? left(res.error) : right(res.tag);
      } on GrpcError catch (e) {
        return left(e.message ?? e.codeName);
      }
    });
  }

  /// Forgets every speed test result, of this run and the earlier ones the core kept.
  TaskEither<String, Unit> clearSpeedTests() {
    return TaskEither(() async {
      final res = await core.bgClient.clearSpeedTests(Empty());
      if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");
      return right(unit);
    });
  }

  /// Forgets which proxies the user picked before (last_use), of this run and the earlier ones
  /// the core kept.
  TaskEither<String, Unit> clearUsedMarks() {
    return TaskEither(() async {
      final res = await core.bgClient.clearUsedMarks(Empty());
      if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");
      return right(unit);
    });
  }

  /// The connections the running core carries, sent again every [interval]: the rule and the
  /// outbounds each took, its traffic and, with find-process on, its program. The stream ends when
  /// the core stops or its channel is replaced; the subscriber opens it again.
  Stream<ConnectionList> watchConnections({Duration interval = const Duration(seconds: 1)}) {
    loggy.debug("watching connections");
    return core.bgClient
        .connectionsListener(ConnectionsRequest(intervalMs: interval.inMilliseconds))
        .cancelOnUnsubscribe;
  }

  /// Closes the connection [id], or every connection when [id] is null.
  TaskEither<String, Unit> closeConnection(String? id) {
    return TaskEither(() async {
      try {
        final res = await core.bgClient.closeConnection(
          id == null ? CloseConnectionRequest(all: true) : CloseConnectionRequest(id: id),
          options: CallOptions(timeout: const Duration(seconds: 3)),
        );
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");
        return right(unit);
      } on GrpcError catch (e) {
        loggy.warning("closing a connection failed: $e");
        return left(e.message ?? e.codeName);
      }
    });
  }

  /// Where the connection [query] describes would go, without opening it. A test that could not run has
  /// its error set in the response. While not connected, [offline] is what a start would run: the app's
  /// own core tests on that config, and downloads the rule sets it lacks.
  TaskEither<String, RouteTestResponse> testRoute(
    RouteTestQuery query, {
    ({String configPath, SingboxConfigOption options})? offline,
  }) {
    return TaskEither(() async {
      final request = RouteTestRequest(
        target: query.target,
        address: query.address,
        process: query.process,
        port: query.port,
        network: query.network,
        configPath: offline?.configPath,
        hiddifySettingsJson: offline == null ? null : jsonEncode(offline.options.toJson()),
      );
      try {
        if (offline != null) {
          final options = CallOptions(timeout: const Duration(seconds: 45));
          return right(await _onFront((client) => client.testRoute(request, options: options)));
        }
        final options = CallOptions(timeout: const Duration(seconds: 20));
        return right(await core.bgClient.testRoute(request, options: options));
      } on GrpcError catch (e) {
        loggy.warning("route test failed: $e");
        return left(e.message ?? e.codeName);
      }
    });
  }

  /// Measures the upload ([download] false) or download speed of [tag], a proxy or each proxy of a
  /// group, moving [bytes] through each; the speeds come with the proxies (upload_speed,
  /// download_speed). No tag: the proxy the selection uses.
  TaskEither<String, Unit> speedTest(String tag, int bytes, {required bool download, int parallel = 1}) {
    return TaskEither(() async {
      try {
        final request = SpeedTestRequest(tag: tag, size: Int64(bytes), parallel: parallel);
        final res = await (download ? core.bgClient.downloadTest(request) : core.bgClient.uploadTest(request));
        if (res.code != ResponseCode.OK) return left("${res.code} ${res.message}");
        return right(unit);
      } catch (e) {
        loggy.error("error in speed test: $e");
        rethrow;
      }
    });
  }

  // The 300-message buffer and its BehaviorSubject are gone. They existed so
  // the logs page could show history when it opened, and only ever held the
  // engine's lines. The in-memory ring in core/logger does that for every
  // category, so the page reads it instead.

  // TaskEither<String, WarpResponse> generateWarpConfig({
  //   required String licenseKey,
  //   required String previousAccountId,
  //   required String previousAccessToken,
  // }) {
  //   return TaskEither(() async {
  //     loggy.debug("generating warp config");
  //     final warpConfig = await core.fgClient.generateWarpConfig(
  //       GenerateWarpConfigRequest(
  //         licenseKey: licenseKey,
  //         accountId: previousAccountId,
  //         accessToken: previousAccessToken,
  //       ),
  //     );
  //     // if (warpConfig.code != ResponseCode.OK) return left("${warpConfig.code} ${warpConfig.message}");
  //     final WarpResponse warp = (
  //       log: warpConfig.log,
  //       accountId: warpConfig.account.accountId,
  //       accessToken: warpConfig.account.accessToken,
  //       wireguardConfig: jsonEncode(warpConfig.config.toProto3Json()),
  //     );
  //     return right(warp);
  //   });
  // }

  Stream<CoreStatus> watchStatus() async* {
    await startListeningStatus("bg", core.bgClient);
    yield* statusController.stream;
    // .endWith(const CoreStatus.stopped());
  }

  Future<void> startListeningStatus(String key, CoreClient cc) async {
    if (core.managedStatus != null) {
      if (subscriptions.containsKey('managedStatus')) return;
      subscriptions['managedStatus'] = core.managedStatus!.listen((platformStatus) {
        var status = platformStatus;
        final wasStarted = _platformStatus is CoreStarted;
        _platformStatus = status;
        if (status is CoreStarted) {
          // The platform knows only that its service is up; the core is starting until it says
          // otherwise, then waiting for a ping, and so on. The core reports a state when it
          // changes, so a stream that was open across a gap in the platform's status (the app
          // coming back to the foreground re-reads the VPN) has nothing to tell: a new one
          // answers with the state at once.
          if (!wasStarted) {
            _stopFollowingCore();
            _coreFailure = null;
          }
          _followCoreWhilePlatformStarted();
          status = _coreReported ?? const CoreStatus.starting();
        } else {
          _coreReported = null;
          _stopFollowingCore();
          // the service stopped because the core failed: the failure is why, not a plain stop
          if (_coreFailure case final failure? when status is CoreStopped && status.alert == null) {
            status = failure;
          }
          if (status is CoreStopped) _coreFailure = null;
        }
        statusController.add(currentState = status);
      });
      return;
    }
    final listener = ++_statusListener;
    await listenSingle<CoreStatus>(
      "${key}StatusListener",
      () => (kIsWeb ? _followWebCore(cc) : cc.coreInfoListener(Empty(), options: grpcOptions).cancelOnUnsubscribe)
          .doOnCancel(() => loggy.debug("status listener cancelled"))
          .doOnData((event) => loggy.debug("status", event))
          .doOnDone(() => loggy.debug("status stream ended"))
          // the core ending the stream means it stopped
          .endWith(CoreInfoResponse(coreState: CoreStates.STOPPED))
          // ...unless the stream belongs to a listener set up again since: its channel was closed
          // and replaced, which says nothing about the core
          .where((_) => listener == _statusListener)
          .map((event) {
            currentState = CoreStatus.fromCoreInfo(event);
            statusController.add(currentState);
            return currentState;
          }),
      // .endWith(const CoreStatus.stopped())
      onError: (error) {
        // expected when the app comes back and the old channel is closed
        loggy.debug("Stream error in ${key}StatusListener: $error");

        // currentState = const CoreStatus.stopped();
        // statusController.add(currentState);

        // startListeningStatus(key, cc);
      },
    );
  }

  /// The browser's status stream, never ending while it is listened to. The page reaches its core
  /// over a held request that a restart of the core, or a proxy on the way (a CDN ends a response
  /// that is quiet for 100 s), cuts at any time; that says nothing about the core, which stays
  /// shared with every other page and may be started or stopped from any of them. Each new stream
  /// is answered with the core's state at once, so listening again keeps the status true.
  Stream<CoreInfoResponse> _followWebCore(CoreClient cc) async* {
    while (true) {
      // await for, not yield*: an error of the stream is thrown here, where it is caught, rather
      // than passed on to the listener, which would end with it
      try {
        await for (final info in cc.coreInfoListener(Empty(), options: grpcOptions).cancelOnUnsubscribe) {
          yield info;
        }
      } catch (error) {
        loggy.debug("core status stream cut, listening again: $error");
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  /// What the platform says about the VPN it manages.
  CoreStatus _platformStatus = const CoreStatus.stopped();

  /// The last state the core reported while the platform said its service is up.
  CoreStatus? _coreReported;

  /// The core stopped with an error while the platform's service was up: it failed to start, or
  /// failed later. Reported in place of the plain stop of the service that follows.
  CoreStopped? _coreFailure;
  StreamSubscription<CoreInfoResponse>? _coreInfoSubscription;

  /// The platform reports the tunnel up; waiting and started come from the core's own status
  /// stream. It is opened again while the tunnel stays up, since the core may not listen yet, or
  /// the client may be replaced.
  void _followCoreWhilePlatformStarted() {
    if (_platformStatus is! CoreStarted || _coreInfoSubscription != null) return;
    late final StreamSubscription<CoreInfoResponse> subscription;
    void retry() {
      // a stream that was replaced or stopped on purpose must not clear the one that replaced it
      if (!identical(_coreInfoSubscription, subscription)) return;
      _coreInfoSubscription = null;
      Future.delayed(const Duration(seconds: 1), _followCoreWhilePlatformStarted);
    }

    _coreInfoSubscription = subscription = core.bgClient
        .coreInfoListener(Empty(), options: grpcOptions)
        .cancelOnUnsubscribe
        .listen(
          (event) {
            if (_platformStatus is! CoreStarted) return;
            switch (event.coreState) {
              case CoreStates.STARTING:
                statusController.add(currentState = _coreReported = const CoreStatus.starting());
              case CoreStates.WAITING ||
                  CoreStates.STARTED ||
                  CoreStates.NO_AVAILABLE_PROXIES ||
                  CoreStates.HOT_RELOADING:
                statusController.add(currentState = _coreReported = CoreStatus.fromCoreInfo(event));
              default:
                // stopped and stopping are the platform's to report, but the platform's service
                // stays up when the core fails (a profile it can not start): the core's error is
                // the outcome, and the service, carrying nothing, is taken down
                if (CoreStatus.fromCoreInfo(event) case final CoreStopped failed when failed.alert != null) {
                  loggy.warning("core stopped with an error while its service is up: ${failed.message}");
                  _coreFailure = failed;
                  statusController.add(currentState = failed);
                  // the failure stays the status: a stop that fails too is only logged, not
                  // left as an unhandled error (reported as an app crash)
                  unawaited(
                    core.stop(byUser: false).then<void>(
                      (_) {},
                      onError: (Object error) => loggy.warning("stopping the service of a failed core: $error"),
                    ),
                  );
                }
            }
          },
          onError: (Object error) {
            loggy.debug("core status stream error: $error");
            retry();
          },
          onDone: retry,
        );
  }

  void _stopFollowingCore() {
    unawaited(_coreInfoSubscription?.cancel());
    _coreInfoSubscription = null;
  }

  Future<void> startListeningLogs(String key, CoreClient cc) async {
    final logLevel = ref.read(ConfigOptions.logLevel);
    final coreLogLevel = getCoreLogLevel(logLevel);
    final listenKey = "${key}LogListener";
    // In macOS proxy mode the background client is the foreground one, and on Android both
    // channels reach the one core process; a second listener only received and logged every
    // core line twice.
    if (key == "bg" && (identical(cc, core.fgClient) || core.coreSharesProcess)) {
      await stopListenSingle(listenKey);
      return;
    }
    await listenSingle<LogMessage>(listenKey, () {
      // every line counts here, unlike the state streams: a paused listener gets up to 1000 back
      return cc.logListener(LogRequest(level: coreLogLevel), options: grpcOptions).cancelOnUnsubscribeKeeping(1000).map(
        (event) {
          // Handle incoming event
          // One message becomes one record. The old code split on newlines
          // first, but the engine already sends one line per message, so the
          // split only allocated a list and multiplied the work per burst.
          coreLogFor(event.type).log(getLogLevel(event.level), event.message);
          return event;
        },
      );
    });
  }

  Future<void> stopListenSingle(String key) async {
    // Collect keys to remove first
    final keysToRemove = subscriptions.entries
        .where((entry) => entry.key.startsWith(key))
        .map((entry) => entry.key)
        .toList();

    // Cancel and remove
    for (final k in keysToRemove) {
      final sub = subscriptions[k];
      await sub?.cancel(); // cancel the subscription

      subscriptions.remove(k);
    }
  }

  Future<StreamSubscription<T>?> listenSingle<T>(
    String key,
    Stream<T> Function() stream, {
    Function(dynamic error)? onError,
  }) async {
    if (subscriptions.containsKey(key)) {
      // return subscriptions[key] as StreamSubscription<T>?;
      await stopListenSingle(key);
    }
    subscriptions[key] = null;
    late final StreamSubscription<T> subscription;
    subscriptions[key] = subscription = stream().listen(
      (event) {
        // loggy.debug(event);
      },
      // an ended stream is not listened to anymore, so the next listenSingle arms it again
      onDone: () {
        if (identical(subscriptions[key], subscription)) subscriptions.remove(key);
      },
      cancelOnError: true,
      onError: (error) {
        // a core that is not running (the VPN is off) refuses the connection, and one that stops
        // (every reconnect) closes it under the stream; neither is an error of the app
        if (isCoreGoneError(error)) {
          loggy.debug('Stream closed, the core is not reachable: ${(error as GrpcError).message}');
        } else {
          loggy.error('Stream error: $error');
        }
        onError?.call(error);
        subscriptions[key]?.cancel();
        subscriptions.remove(key);
      },
    );
    return subscriptions[key] as StreamSubscription<T>?;
  }

  /// Six engine levels onto six logging levels, nothing merged.
  ///
  /// TRACE used to have no case here and fell into the default, so trace lines
  /// arrived looking as important as info and could not be filtered out. FATAL
  /// used to collapse into error because loggy had nothing above it.
  logging.Level getLogLevel(LogLevel level) {
    return switch (level) {
      LogLevel.TRACE => logging.Level.FINEST,
      LogLevel.DEBUG => logging.Level.FINE,
      LogLevel.INFO => logging.Level.INFO,
      LogLevel.WARNING => logging.Level.WARNING,
      LogLevel.ERROR => logging.Level.SEVERE,
      LogLevel.FATAL => logging.Level.SHOUT,
      // the proto enum is a generated class, so a default is unavoidable
      _ => logging.Level.INFO,
    };
  }

  LogLevel getCoreLogLevel(config_log_level.LogLevel level) {
    return switch (level) {
      config_log_level.LogLevel.trace => LogLevel.TRACE,
      config_log_level.LogLevel.debug => LogLevel.DEBUG,
      config_log_level.LogLevel.info => LogLevel.INFO,
      config_log_level.LogLevel.warn => LogLevel.WARNING,
      config_log_level.LogLevel.error => LogLevel.ERROR,
      config_log_level.LogLevel.fatal => LogLevel.FATAL,
      config_log_level.LogLevel.panic => LogLevel.FATAL,
    };
  }

  /// Ends what listens to the core. The widget's engine outlives the service it used for a tap
  /// (home_widget_background): each one left a status stream open to the running connection.
  Future<void> dispose() async {
    _platformStatus = const CoreStatus.stopped();
    _stopFollowingCore();
    await stopListenSingle('');
    await core.dispose();
  }

  Future<void> closeFront() => _inFrontOrder(_closeFront);

  /// The close that going to the background left for the last download, unless the app came back
  /// (the setup on resume cleared it) or another download began since.
  Future<void> _closeIfDeferred() async {
    if (_closeDeferred && _transfers == 0) await _closeFront();
  }

  Future<void> _closeFront() async {
    if (!core.isInitialized()) {
      return;
    }
    if (_transfers > 0) {
      _closeDeferred = true;
      return;
    }
    _closeDeferred = false;
    if (!core.isSingleChannel()) {
      _frontUp = false;
      await stopListenSingle("fg");
      await stopListenSingle("bg");
      // Only one of the two modes matches how the channel was opened, so the
      // other one always throws. Both are attempted and the failure is logged.
      try {
        await core.fgClient.close(CloseRequest(mode: SetupMode.GRPC_NORMAL_INSECURE));
      } catch (e) {
        loggy.debug("closing fg client in insecure mode failed: $e");
      }
      try {
        await core.fgClient.close(CloseRequest(mode: SetupMode.GRPC_NORMAL));
      } catch (e) {
        loggy.debug("closing fg client in normal mode failed: $e");
      }
    }
  }

  /// The small panel's users, kept by the app's own core (hiddify-core v2/panel). A refused change
  /// (a name or a password taken) throws a [GrpcError] with the reason.
  Future<PanelUserList> panelUsers() => _onFront((c) => c.panelUsers(Empty()));

  Future<PanelUserList> panelSaveUser(PanelUser user) => _onFront((c) => c.panelSaveUser(user));

  Future<PanelUserList> panelDeleteUser(String id) => _onFront((c) => c.panelDeleteUser(PanelUserID(id: id)));

  /// What the core that runs the connection says of the panel, with the traffic of every mode together: a VPN service
  /// counts its own, and the app's core adds that to the whole count, which it keeps.
  ///
  /// With [limit] each core has that long to answer, and its call ends then.
  Future<PanelStatusResponse> panelStatus({Duration? limit}) async {
    final options = CallOptions(timeout: limit);
    final status = await _onEngine((c) => c.panelStatus(Empty(), options: options));
    final together = await _onFront(
      (c) => c.panelMergeTraffic(PanelStoreTraffic(store: status.store, traffic: status.traffic), options: options),
    );
    final counts = {for (final item in together.traffic) item.id: item};
    final pages = {for (final item in status.traffic) item.id: item};
    final answer = status.deepCopy()..traffic.clear();
    for (final id in {...pages.keys, ...counts.keys}) {
      answer.traffic.add(
        PanelTraffic(
          id: id,
          page: pages[id]?.page,
          internetPage: pages[id]?.internetPage,
          upload: counts[id]?.upload,
          download: counts[id]?.download,
        ),
      );
    }
    return answer;
  }

  /// Sets the count of a user to zero; what the VPN's core has counted until now must not come back after it.
  Future<void> panelResetTraffic(String id) async {
    await panelStatus();
    await _onFront((c) => c.panelResetTraffic(PanelUserID(id: id)));
  }

  /// Takes over what the VPN's core counted before it goes: until it runs again nobody can ask it. One that does not
  /// answer is asked the next time, as its count stays.
  Future<void> _keepPanelTraffic() async {
    // the app's core is down while a phone has the app in the background: it is not set up for this
    if (currentState is! CoreStarted || !_frontUp) return;
    try {
      if (!ref.read(ConfigOptions.allowConnectionFromLan)) return;
      if (identical(core.bgClient, core.fgClient)) return;
      // and the app's core may have to be set up first
      await panelStatus(limit: const Duration(seconds: 1)).timeout(const Duration(seconds: 3));
    } catch (e) {
      loggy.debug("the panel's traffic is counted together the next time: ${e.runtimeType}");
    }
  }

  /// [call] on the connection's core, or on the app's own while there is none.
  Future<R> _onEngine<R>(Future<R> Function(CoreClient client) call) async {
    if (currentState is! CoreStopped) {
      try {
        return await call(core.bgClient);
      } on GrpcError catch (e) {
        if (e.code != StatusCode.unavailable) rethrow;
      }
    }
    return _onFront(call);
  }

  TaskEither<String, LANIPResponse> getLANIP() {
    return TaskEither(() async {
      try {
        final response = await _onFront((c) => c.getLANIP(Empty()));
        return right(response);
      } catch (e) {
        loggy.error("failed to get LAN IP: $e");
        return left(e.toString());
      }
    });
  }

  /// The version and the commit of the app's own core (the same build runs the connection).
  TaskEither<String, CoreVersionResponse> getCoreVersion() {
    return TaskEither(() async {
      try {
        return right(await _onFront((c) => c.getCoreVersion(Empty())));
      } catch (e) {
        loggy.warning("failed to get the core version: $e");
        return left(e.toString());
      }
    });
  }
}

/// The app's own core could not be set up; [message] is the setup's reason.
class CoreSetupFailure implements Exception {
  const CoreSetupFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
