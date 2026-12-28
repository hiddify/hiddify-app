import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_desktop.dart';
import 'package:hiddify/hiddifycore/core_interface/kill_switch_rule.dart';
import 'package:hiddify/hiddifycore/core_interface/service_credentials.dart';
import 'package:hiddify/hiddifycore/core_interface/vpn_config_snapshot.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/grpc_stream_cancel.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:rxdart/rxdart.dart';

class CoreInterfaceMacOS extends CoreInterfaceDesktop {
  // Keep the app's parser/proxy service separate from iOS-on-Mac's 17078/17079.
  //
  // Whether the VPN runs in the tunnel service is known from the bundle at once, not only from the
  // native state that setup reads after the app's own core has started: an app whose core fails
  // to start must still remove the kill switch's firewall when the user turns the kill switch off.
  CoreInterfaceMacOS({@visibleForTesting String? executable}) : super(port: 17080) {
    _tunnelServiceAvailable = bundlesTunnelService(executable ?? Platform.resolvedExecutable);
  }

  /// Whether the app whose program is [executable] (`…/Hiddify.app/Contents/MacOS/Hiddify`) runs
  /// its VPN in hiddify-core's tunnel service: it carries the service's install script, which is
  /// what the native TunnelServiceController reports as `tunnelService`.
  @visibleForTesting
  static bool bundlesTunnelService(String executable) => File(
    p.join(p.dirname(p.dirname(executable)), 'Resources', 'TunnelService', 'install-tunnel-service.sh'),
  ).existsSync();

  @visibleForTesting
  CoreInterfaceMacOS.withForegroundClient(
    CoreClient client,
    Map<String, dynamic> nativeState, {
    Directory? workingDirectory,
  }) : super(port: 17080) {
    fgClient = bgClient = client;
    _workingDirectory = workingDirectory?.absolute;
    _receiveState(nativeState);
  }

  static const _methods = MethodChannel('com.hiddify.app/macos-vpn');
  static const _events = EventChannel('com.hiddify.app/macos-vpn-status');
  final _status = BehaviorSubject<CoreStatus>.seeded(const CoreStatus.stopped());
  final _clientChanges = StreamController<void>.broadcast();
  StreamSubscription<dynamic>? _nativeSubscription;
  StreamSubscription<CoreInfoResponse>? _foregroundSubscription;
  ClientChannel? _extensionChannel;
  int? _extensionPort;
  String? _extensionSecret;
  String? _extensionCertificate;
  Directory? _workingDirectory;
  SingboxConfigOption? _options;
  bool _usingVPN = false;
  bool _startingVPN = false;

  /// Suppresses native "connected" events while stop() is in flight (app resume
  /// re-subscribes the EventChannel and would otherwise flash Connected again).
  bool _stoppingVPN = false;
  bool _vpnAvailable = false;
  // The Mac App Store build is sandboxed: its tunnel also sets the system proxy, which the app cannot.
  bool _proxyThroughTunnel = false;
  // Builds without a Developer ID have no Network Extension. Their VPN runs the full core in
  // hiddify-core's tunnel service (root launchd). Dart still uses the useTunnel method-channel path;
  // the service exposes the same port/secret status fields as the extension.
  bool _tunnelServiceAvailable = false;
  bool _tunnelServiceReady = false;

  /// Suppresses [clientChanges] during stop-before-start so coreRestartSignal does not rebuild UI mid-connect.
  bool _suppressClientChanges = false;
  String _nativeStatus = 'disconnected';

  /// True when this build uses the root admin_bgservice (no Network Extension).
  bool get tunnelServiceAvailable => _tunnelServiceAvailable;

  /// True when the root service matches this app build (connect needs no password).
  bool get tunnelServiceReady => _tunnelServiceReady;

  @override
  bool get managesLifecycle => true;
  @override
  // The unsigned tunnel service stops when this app exits; only the Network Extension can outlive it.
  bool get persistsAfterAppExit => _usingVPN && !_tunnelServiceAvailable;
  @override
  Stream<CoreStatus> get managedStatus => _status.stream;
  @override
  Stream<void> get clientChanges => _clientChanges.stream;

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async {
    if (_nativeSubscription != null) {
      // set up already; a core process that was given up on after its crashes is started again
      // here, and one that came back on another port is reached there, or every call failed until
      // the app was relaunched
      if (!frontNeedsSetup) return '';
      final error = await super.setup(directories, debug, mode);
      if (error.isEmpty) _listenForeground();
      return error;
    }
    final workingDirectory = directories.workingDir.absolute;
    final error = await super.setup(directories, debug, mode);
    if (error.isNotEmpty) return error;
    _workingDirectory = workingDirectory;
    // Restore an existing system VPN before reporting the foreground state.
    final state = await _methods.invokeMapMethod<String, dynamic>('initialize');
    if (state != null) _receiveState(state);
    _nativeSubscription = _events.receiveBroadcastStream().listen(
      (dynamic state) => _receiveState(Map<String, dynamic>.from(state as Map)),
      onError: (Object error) => loggy.error('macOS VPN status error: $error'),
    );
    _listenForeground();
    return '';
  }

  @override
  void onCoreProcessRestarted() => _listenForeground();

  /// The app's core crashed. Without a VPN its connection went with it: that is a failed
  /// connection, with the crash's reason; before, only a stream error said so, as a plain stop.
  @override
  void onCoreProcessExited(String message) {
    if (_usingVPN || _status.isClosed) return;
    if (_status.value is CoreStopped) return;
    _status.add(CoreStatus.stopped(alert: CoreAlert.startFailed, message: message));
  }

  /// Follows the app core's status while no VPN runs (proxy modes).
  void _listenForeground() {
    unawaited(_foregroundSubscription?.cancel());
    late final StreamSubscription<CoreInfoResponse> subscription;
    _foregroundSubscription = subscription = fgClient
        .coreInfoListener(Empty())
        .cancelOnUnsubscribe
        .listen(
          (event) {
            if (!_usingVPN) {
              _status.add(
                event.messageType == MessageType.ALREADY_STOPPED
                    ? const CoreStatus.stopped()
                    : CoreStatus.fromCoreInfo(event),
              );
            }
          },
          // the stream ends with the core's process (onCoreProcessExited reports that) or with
          // its channel, which reconnects: neither is a stop of the core, and the listener is
          // armed again
          onError: (Object error) {
            loggy.debug('foreground status stream ended: $error');
            Future<void>.delayed(const Duration(seconds: 1), () {
              if (identical(_foregroundSubscription, subscription)) _listenForeground();
            });
          },
        );
  }

  void _receiveState(Map<String, dynamic> state) {
    _vpnAvailable = state['available'] == true;
    _proxyThroughTunnel = state['proxyThroughTunnel'] == true;
    _tunnelServiceAvailable = state['tunnelService'] == true;
    _tunnelServiceReady = state['serviceReady'] == true;
    _nativeStatus = state['status'] as String? ?? 'disconnected';
    if (_stoppingVPN &&
        (_nativeStatus == 'connected' || _nativeStatus == 'connecting' || _nativeStatus == 'reasserting')) {
      _nativeStatus = 'disconnecting';
      _status.add(const CoreStatus.stopping());
      return;
    }
    if (_nativeStatus == 'connected' || _nativeStatus == 'connecting' || _nativeStatus == 'reasserting') {
      _usingVPN = true;
    }
    if (!_usingVPN) return;
    if (state['activation'] == 'waitingForApproval' && _nativeStatus == 'disconnected') {
      _status.add(CoreStatus.stopped(message: state['message'] as String?));
      return;
    }
    if (_startingVPN &&
        _nativeStatus == 'disconnected' &&
        state['activation'] != 'failed' &&
        state['activation'] != 'requiresReboot') {
      _status.add(const CoreStatus.starting());
      return;
    }
    if (_nativeStatus == 'connected') {
      final controlPort = state['port'] as int?;
      final secret = state['secret'] as String?;
      if (controlPort == null || secret == null || secret.isEmpty) {
        _status.add(const CoreStatus.stopped(message: 'The saved VPN control credentials are missing.'));
        return;
      }
      _attachExtensionClient(controlPort, secret);
      _status.add(const CoreStatus.started());
    } else if (_nativeStatus == 'connecting' || _nativeStatus == 'reasserting') {
      _status.add(const CoreStatus.starting());
    } else if (_nativeStatus == 'disconnecting') {
      _status.add(const CoreStatus.stopping());
    } else {
      // Quiet stop-before-start clears _usingVPN first so this path is skipped; still
      // guard so a late native event cannot flash Disconnected mid-connect.
      if (!_suppressClientChanges) {
        _status.add(CoreStatus.stopped(message: state['message'] as String?));
      }
    }
  }

  /// Reuses the gRPC channel when port/secret are unchanged (avoids leaking TCP to :18020).
  void _attachExtensionClient(int controlPort, String secret) {
    // the tunnel service has a certificate; the extension has none: it is spoken to only while macOS
    // says it is connected, and it is not when another program holds its port
    final certificate = _tunnelServiceAvailable ? readServiceCertificate(_tunnelServiceDataDir) : null;
    final sameEndpoint =
        _extensionPort == controlPort && _extensionSecret == secret && _extensionCertificate == certificate;
    if (sameEndpoint && _extensionChannel != null) {
      if (bgClient == fgClient) {
        bgClient = CoreClient(_extensionChannel!, options: CallOptions(metadata: {'x-hiddify-secret': secret}));
        _notifyClientChange();
      }
      return;
    }
    final oldChannel = _extensionChannel;
    _extensionPort = controlPort;
    _extensionSecret = secret;
    _extensionCertificate = certificate;
    _extensionChannel = ClientChannel(
      '127.0.0.1',
      port: controlPort,
      options: ChannelOptions(
        credentials: serviceCredentials(certificate),
        // Drop idle sockets so a missed shutdown cannot leave ESTABLISHED forever.
        idleTimeout: const Duration(seconds: 10),
      ),
    );
    bgClient = CoreClient(_extensionChannel!, options: CallOptions(metadata: {'x-hiddify-secret': secret}));
    if (oldChannel != null) unawaited(oldChannel.shutdown());
    _notifyClientChange();
  }

  @override
  Future<void> setOptions(SingboxConfigOption options) async {
    _options = options;
    // The app core supplies parsing and proxy modes; only the extension may TUN.
    final foreground = options.copyWith(enableTun: false);
    final response = await fgClient.changeHiddifySettings(
      ChangeHiddifySettingsRequest(hiddifySettingsJson: jsonEncode(foreground.toJson())),
    );
    _checkResponse(response);
  }

  /// Installs/updates the root admin_bgservice (may show the macOS password prompt).
  /// Call after Mode B consent; [startManaged] then connects without elevating again.
  Future<void> installAdminBgService() async {
    if (!_tunnelServiceAvailable) {
      throw StateError('VPN is unavailable in this build. Proxy modes are available.');
    }
    if (_tunnelServiceReady) return;
    try {
      await _methods.invokeMethod<void>('installTunnelService');
    } on PlatformException catch (error) {
      throw StateError(error.message ?? error.toString());
    }
    final state = await _methods.invokeMapMethod<String, dynamic>('status');
    if (state != null) _receiveState(state);
    if (!_tunnelServiceReady) {
      throw StateError('The VPN service was installed but is not ready yet. Try connecting again.');
    }
  }

  void _notifyClientChange() {
    if (!_suppressClientChanges) _clientChanges.add(null);
  }

  @override
  Future<void> startManaged(String path, String name, bool disableMemoryLimit) async {
    final options = _options;
    if (options == null) throw StateError('Apply connection options before starting the core.');
    final proxyOnly = !options.enableTun && options.setSystemProxy && _proxyThroughTunnel;
    final useTunnel = options.enableTun || proxyOnly;
    if (useTunnel && !_vpnAvailable) {
      throw StateError('VPN is unavailable in this build. Proxy modes are available.');
    }
    _suppressClientChanges = true;
    final stops = _stops;
    final start = ++_starts;
    void checkStopped() {
      if (_starts != start) throw const StartReplaced();
      if (_stops != stops) throw StateError('Stopped by the user while it started.');
    }

    try {
      // Quiet: do not publish Stopped mid-connect (that flashed "tap to connect" with no error).
      await stop(byUser: false, quiet: true);
      checkStopped();
      _status.add(const CoreStatus.starting());
      if (useTunnel) {
        _usingVPN = true;
        _startingVPN = true;
        // Save content rather than the app's profile path. The extension or root service must be
        // able to apply it without reading the app's working directory.
        final snapshot = await snapshotConfiguration(path);
        checkStopped();
        final state = await _methods.invokeMapMethod<String, dynamic>('start', {
          'configContent': snapshot.$1,
          'resources': snapshot.$2,
          'configName': name,
          'settingsJSON': jsonEncode(options.toJson()),
          'disableMemoryLimit': disableMemoryLimit,
          'proxyOnly': proxyOnly,
        });
        _startingVPN = false;
        if (state != null) _receiveState(state);
        if (_nativeStatus != 'connected') throw StateError('macOS did not connect the VPN.');
        // Control-port Core.Stop is denied; AdminBg.Status is the source of truth for
        // whether the root engine is actually running (avoids a false Connected UI).
        if (_tunnelServiceAvailable && !await _adminBgEngineStarted()) {
          throw StateError('VPN service reported connected but the engine is not running.');
        }
      } else {
        _usingVPN = false;
        bgClient = fgClient;
        // the quiet stop above may still be under way in the core; the outcome, not only the
        // answer, see startAndConfirm
        final response = await startAndConfirm(
          fgClient,
          StartRequest(configPath: path, configName: name, disableMemoryLimit: disableMemoryLimit),
        );
        _checkResponse(response);
      }
      checkStopped();
      _status.add(const CoreStatus.started());
    } catch (error) {
      if (_starts != start) throw const StartReplaced(); // the state is the newer one's
      _startingVPN = false;
      final message = error is PlatformException ? (error.message ?? error.toString()) : error.toString();
      // startFailed so the status stream carries a ConnectionFailure (not a silent Disconnected).
      _status.add(
        _stops != stops ? const CoreStatus.stopped() : CoreStatus.stopped(alert: CoreAlert.startFailed, message: message),
      );
      rethrow;
    } finally {
      if (_starts == start) _suppressClientChanges = false;
      _notifyClientChange();
    }
  }

  void _checkResponse(CoreInfoResponse response, {bool allowStopped = false}) {
    if (response.messageType != MessageType.EMPTY &&
        response.messageType != MessageType.ALREADY_STARTED &&
        !(allowStopped && response.messageType == MessageType.ALREADY_STOPPED)) {
      throw StateError('${response.messageType}: ${response.message}');
    }
  }

  @visibleForTesting
  Future<(String, Map<String, Uint8List>)> snapshotConfiguration(String path) {
    final workingDirectory = _workingDirectory;
    if (workingDirectory == null) throw StateError('Set up the core before snapshotting a VPN configuration.');
    return snapshotVpnConfiguration(path, workingDirectory);
  }

  HiddifyAdminBGClient? _adminBgClientOrNull() {
    final channel = _extensionChannel;
    final secret = _extensionSecret;
    if (channel == null || secret == null || secret.isEmpty) return null;
    return HiddifyAdminBGClient(channel, options: CallOptions(metadata: {'x-hiddify-secret': secret}));
  }

  Future<bool> _adminBgEngineStarted() async {
    final client = _adminBgClientOrNull();
    if (client == null) return false;
    try {
      final res = await client.status(Empty()).timeout(const Duration(seconds: 3));
      return res.message == 'started';
    } catch (error) {
      loggy.warning('admin_bgservice status failed: $error');
      return false;
    }
  }

  @override
  Future<bool?> reloadManaged(String path, String name, bool disableMemoryLimit) async {
    if (!_usingVPN) return null;
    final client = _adminBgClientOrNull();
    final options = _options;
    if (client == null || options == null) return false;
    final networkExtension = !_tunnelServiceAvailable;
    final proxyOnly = networkExtension && !options.enableTun && options.setSystemProxy && _proxyThroughTunnel;
    // a connection leaving the extension's tunnel is started anew
    if (networkExtension && !options.enableTun && !proxyOnly) return false;
    try {
      final snapshot = await snapshotConfiguration(path);
      final settings = jsonEncode(options.toJson());
      await client
          .reload(
            AdminBgStartRequest(
              configContent: snapshot.$1,
              configName: name,
              settingsJson: settings,
              resources: snapshot.$2.entries,
              disableMemoryLimit: disableMemoryLimit,
              ownerPid: pid,
              proxyOnly: proxyOnly,
            ),
          )
          .timeout(const Duration(seconds: 30));
      // the extension starts on demand from its saved VPN profile, not from what it was reloaded with
      if (networkExtension) {
        await _methods.invokeMethod<void>('save', {
          'configContent': snapshot.$1,
          'resources': snapshot.$2,
          'configName': name,
          'settingsJSON': settings,
          'disableMemoryLimit': disableMemoryLimit,
        });
      }
      return true;
    } catch (error) {
      loggy.info('the VPN service did not hot reload, restarting: $error');
      return false;
    }
  }

  /// Counts the user's stops: a start that one came during is not made.
  int _stops = 0;

  /// Counts the starts: one that ends after a newer one began leaves the state to that one.
  int _starts = 0;

  /// Stops the root engine via AdminBg.Stop (Core.Stop is intentionally denied on :18020).
  /// Returns true when the RPC completed without error.
  Future<bool> _stopAdminBgEngine({required bool byUser}) async {
    final client = _adminBgClientOrNull();
    if (client == null) return false;
    final sw = Stopwatch()..start();
    try {
      await client.stop(AdminBgStopRequest(keepKillSwitch: !byUser)).timeout(const Duration(seconds: 8));
      loggy.warning('macOS stop: AdminBg.Stop ok in ${sw.elapsedMilliseconds}ms');
      return true;
    } catch (error) {
      loggy.warning('macOS stop: AdminBg.Stop failed in ${sw.elapsedMilliseconds}ms: $error');
      return false;
    }
  }

  @override
  Future<bool> stop({required bool byUser, bool quiet = false}) => _stop(byUser: byUser, quiet: quiet);

  /// [nativeWait] bounds how long macOS is waited for to end the VPN; its own 60 s when null.
  Future<bool> _stop({required bool byUser, bool quiet = false, Duration? nativeWait}) async {
    if (byUser) _stops++;
    final total = Stopwatch()..start();
    _startingVPN = false;
    if (!quiet) {
      _stoppingVPN = true;
      _status.add(const CoreStatus.stopping());
    }
    // Everything after Stopping is inside the try: a native stop that throws (specified to on a
    // failed stop) left _stoppingVPN set for good, and every later status ignored.
    try {
      // Clear before native stop so _receiveState(disconnected) does not publish Stopped
      // during quiet stop-before-start (that flashed "tap to connect" and stuck SingleCall).
      final stopEngine = !quiet && _tunnelServiceAvailable && _extensionChannel != null;
      _usingVPN = false;
      bgClient = fgClient;

      // Stop over AdminBg gRPC first. If that works, tell Swift to skip spawning
      // another `Hiddify --tunnel disconnect` (the double-stop was the long hang).
      var engineStopped = false;
      if (stopEngine) {
        engineStopped = await _stopAdminBgEngine(byUser: byUser);
      } else {
        loggy.warning(
          'macOS stop: skip AdminBg.Stop (quiet=$quiet tunnel=$_tunnelServiceAvailable '
          'channel=${_extensionChannel != null})',
        );
      }

      // A saved on-demand VPN can be disconnected when the app reopens. Stop its
      // native configuration even when this app instance has never used the VPN.
      // Quiet + already idle: skip the serial Swift queue (stop-before-start after disconnect).
      final needsNativeStop =
          (_vpnAvailable || _tunnelServiceAvailable) &&
          (!quiet || _nativeStatus != 'disconnected' || _extensionChannel != null);
      if (needsNativeStop) {
        final nativeSw = Stopwatch()..start();
        final state = await _methods.invokeMapMethod<String, dynamic>('stop', {
          if (engineStopped) 'engineStopped': true,
          if (!byUser) 'keepKillSwitch': true,
          if (nativeWait != null) 'timeout': nativeWait.inSeconds,
        });
        loggy.warning('macOS stop: native stop in ${nativeSw.elapsedMilliseconds}ms (engineStopped=$engineStopped)');
        if (state != null) _receiveState(state);
      }

      if (quiet) {
        // Keep the channel for the immediate reconnect; detach only (bgClient already fg).
        final fgSw = Stopwatch()..start();
        // Bounded like the stop below: connect waits on this, and a core that does not answer
        // must end in an error, not in "connecting" forever.
        _checkResponse(await fgClient.stop(Empty()).timeout(const Duration(seconds: 5)), allowStopped: true);
        loggy.warning(
          'macOS stop: quiet fg stop in ${fgSw.elapsedMilliseconds}ms; total ${total.elapsedMilliseconds}ms',
        );
        return true;
      }

      // Notify first so log/status streams cancel, then shut the socket down.
      final oldChannel = _extensionChannel;
      _extensionChannel = null;
      _extensionPort = null;
      _extensionSecret = null;
      _notifyClientChange();
      if (oldChannel != null) {
        final shutSw = Stopwatch()..start();
        try {
          await oldChannel.shutdown().timeout(const Duration(seconds: 1));
          loggy.warning('macOS stop: channel shutdown in ${shutSw.elapsedMilliseconds}ms');
        } catch (error) {
          loggy.warning('macOS stop: channel shutdown after ${shutSw.elapsedMilliseconds}ms: $error');
        }
      }
      final fgSw = Stopwatch()..start();
      _checkResponse(await fgClient.stop(Empty()).timeout(const Duration(seconds: 2)), allowStopped: true);
      loggy.warning('macOS stop: fg stop in ${fgSw.elapsedMilliseconds}ms');
      _status.add(const CoreStatus.stopped());
      loggy.warning('macOS stop: TOTAL ${total.elapsedMilliseconds}ms');
      return true;
    } finally {
      _stoppingVPN = false;
    }
  }

  @override
  Future<bool> isBgClientAvailable() async => !_usingVPN || _nativeStatus == 'connected';

  // The tunnel service build reports itself as available too, but has no profile in System Settings.
  @override
  bool get hasVpnProfile => _vpnAvailable && !_tunnelServiceAvailable;

  @override
  Future<bool> resetTunnel() async {
    final hasProfile = _vpnAvailable || _tunnelServiceAvailable;
    try {
      try {
        await _stop(byUser: true, nativeWait: const Duration(seconds: 5));
      } catch (e) {
        // the profile is reset because something hangs: removing it ends the VPN, whether its core answers or not
        if (!hasProfile) rethrow;
        loggy.warning('the core did not stop before the reset of the VPN profile: $e');
      }
      if (hasProfile) await _methods.invokeMethod<void>('reset');
      return true;
    } finally {
      // a stop that failed said "stopping" and nothing after it, which left the home button dead
      _status.add(const CoreStatus.stopped());
    }
  }

  /// The tunnel service (root launchd) keeps the kill switch's firewall; a Network Extension cannot.
  @override
  // never in the Mac App Store build: its sandbox has no privileged service and no pf; Apple's own
  // includeAllNetworks is its kill switch (killSwitchBySystem)
  bool get hasKillSwitchFirewall => _tunnelServiceAvailable && Release.read() != Release.appStore;

  @override
  bool get killSwitchBySystem => hasVpnProfile || Release.read() == Release.appStore;

  @override
  Future<AdminBgResponse?> adminServiceStatus() => _askTunnelService((client) => client.status(Empty()));

  @override
  Future<AdminBgResponse?> releaseKillSwitchFirewall({bool elevate = false}) async {
    final answer = await _askTunnelService((client) => client.releaseKillSwitch(Empty()));
    if (answer != null || !hasKillSwitchFirewall) return answer;
    // no service, and none ever set the rule: nothing to ask an administrator for
    if (killSwitchNeverSet(_tunnelServiceDataDir)) return AdminBgResponse(message: 'OK', killSwitchFirewall: false);
    if (!elevate) return null;
    // launchd starts the tunnel service again after a crash; until it is back, the administrator
    // prompt removes the rule through the app's own command line
    // AppleScript quotes the program's path for the shell itself
    final path = Platform.resolvedExecutable.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    final script =
        'do shell script (quoted form of "$path") & " admin_bgservice killswitch release" with administrator privileges';
    try {
      final result = await Process.run('/usr/bin/osascript', ['-e', script]);
      if (result.exitCode != 0) return null;
      return AdminBgResponse(message: 'OK', killSwitchFirewall: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> killSwitchChanged({required bool on, required bool allowLan, required bool applePush}) async {
    if (!hasVpnProfile) return;
    try {
      await _methods.invokeMethod<void>('setKillSwitch', {'on': on, 'allowLan': allowLan});
    } catch (error) {
      loggy.warning('kill switch: the VPN profile was not updated: $error');
    }
  }

  /// Asks the tunnel service, connected or not: on the channel of a connection, else on one of its
  /// own with the service's secret file. Null when it does not answer.
  Future<AdminBgResponse?> _askTunnelService(Future<AdminBgResponse> Function(HiddifyAdminBGClient client) ask) async {
    if (!_tunnelServiceAvailable) return null;
    ClientChannel? own;
    var client = _adminBgClientOrNull();
    if (client == null) {
      final String secret;
      try {
        secret = (await File(_tunnelServiceSecretPath).readAsString()).trim();
      } catch (_) {
        return null;
      }
      own = ClientChannel(
        '127.0.0.1',
        port: _tunnelServicePort,
        options: ChannelOptions(credentials: serviceCredentials(readServiceCertificate(_tunnelServiceDataDir))),
      );
      client = HiddifyAdminBGClient(own, options: CallOptions(metadata: {'x-hiddify-secret': secret}));
    }
    try {
      return await ask(client).timeout(const Duration(seconds: 5));
    } catch (error) {
      loggy.debug('the tunnel service did not answer: $error');
      return null;
    } finally {
      if (own != null) unawaited(own.shutdown().catchError((_) {}));
    }
  }

  static const _tunnelServicePort = 18020;
  static const _tunnelServiceDataDir = '/Library/Application Support/Hiddify/AdminBgService/data';
  static const _tunnelServiceSecretPath = '$_tunnelServiceDataDir/control.secret';

  @override
  Future<void> dispose() async {
    await _nativeSubscription?.cancel();
    final foreground = _foregroundSubscription;
    _foregroundSubscription = null; // a pending re-arm (see _listenForeground) sees it gone
    await foreground?.cancel();
    await _extensionChannel?.shutdown();
    await _clientChanges.close();
    await _status.close();
  }
}
