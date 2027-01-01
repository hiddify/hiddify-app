import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/hiddifycore/core_interface/admin_permission_refused.dart';
import 'package:hiddify/hiddifycore/core_interface/appimage_service.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_desktop.dart';
import 'package:hiddify/hiddifycore/core_interface/kill_switch_rule.dart';
import 'package:hiddify/hiddifycore/core_interface/service_credentials.dart';
import 'package:hiddify/hiddifycore/core_interface/service_watch.dart';
import 'package:hiddify/hiddifycore/core_interface/vpn_config_snapshot.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hiddify/utils/system_program.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:rxdart/rxdart.dart';

/// Windows and Linux: full core usually runs in elevated admin_bgservice
/// (`HiddifyAdminBG`). Flutter never elevates; [NeedAdminBgService] /
/// [EnsureAdminBgService] live in hiddify-core.
class CoreInterfaceDesktopTun extends CoreInterfaceDesktop {
  /// The parameters point a test at a service of its own.
  CoreInterfaceDesktopTun({
    @visibleForTesting int servicePort = 18020,
    @visibleForTesting String? serviceDataDir,
    @visibleForTesting Directory? workingDirectory,
    @visibleForTesting Future<void> Function(List<String> args)? runCli,
  }) : _servicePort = servicePort,
       _servicePortInUse = servicePort,
       _serviceDataDir = serviceDataDir,
       _workingDirectory = workingDirectory,
       _cliRunner = runCli,
       super(port: 17078) {
    _status.listen((status) {
      if (status is CoreStarted && _usingAdminBg) {
        _watchService();
      } else {
        _unwatchService();
      }
    });
  }

  final int _servicePort;
  final String? _serviceDataDir;
  final Future<void> Function(List<String> args)? _cliRunner;
  final _status = BehaviorSubject<CoreStatus>.seeded(const CoreStatus.stopped());
  final _clientChanges = StreamController<void>.broadcast();
  ClientChannel? _serviceChannel;
  Directory? _workingDirectory;
  SingboxConfigOption? _options;
  bool _usingAdminBg = false;
  // The user's system proxy this app's core set for the service's engine (see _applyServiceSystemProxy).
  bool _serviceSystemProxy = false;
  // The options of a VPN whose service was too slow to say where the system proxy goes: the next
  // answer to _checkService says it. Null when nothing is owed.
  SingboxConfigOption? _owedSystemProxy;
  // the core's call that sets the system proxy, while it runs: a restore comes after it
  Future<void>? _settingSystemProxy;
  bool? _privileged;
  late String _secret;
  // the port of the service the connection runs in: the installed one, or the AppImage's own
  int _servicePortInUse;
  // the AppImage's VPN service, started through pkexec once and kept until the app exits
  AppImageService? _appImageService;
  // checks, while a VPN runs in the service, that the service and its engine still run
  Timer? _serviceWatch;
  ServiceWatch _serviceHealth = ServiceWatch();
  bool _checkingService = false;
  // counts the calls of stop: a start the user stopped meanwhile did not fail by itself
  int _stops = 0;
  // counts the starts and restarts: one that ends after a newer one began leaves everything to that one
  int _starts = 0;
  // the start that is on its way in the VPN service; null when there is none
  int? _serviceStart;

  /// When true, start via admin_bgservice even in proxy mode (Mode C prefer-admin).
  bool useAdminBgService = false;

  /// Optional UI wrapper around elevation (waiting dialog). Returns false if the user stops; the start
  /// then fails with [AdminPermissionRefused], as when the prompt is refused.
  Future<bool> Function(Future<void> work)? wrapAdminElevation;

  /// AppImage payload lives under a user FUSE mount, so no system service can run it: its VPN runs
  /// in a root copy of the same AppImage instead (see [AppImageService]).
  bool get _isAppImage => PlatformUtils.isLinux && (Platform.environment['APPIMAGE'] ?? '').isNotEmpty;

  @override
  bool get libraryForFrontend => true;

  @override
  bool get managesLifecycle => true;
  @override
  bool get persistsAfterAppExit => false;
  @override
  Stream<CoreStatus> get managedStatus => _status.stream;
  @override
  Stream<void> get clientChanges => _clientChanges.stream;

  String get _cliPath {
    final dir = p.dirname(Platform.resolvedExecutable);
    if (!PlatformUtils.isWindows) return p.join(dir, 'HiddifyCli');
    // Windows' console launcher is HiddifyCore.exe; cores before it shipped HiddifyCli.exe.
    final cli = p.join(dir, 'HiddifyCore.exe');
    if (File(cli).existsSync()) return cli;
    return p.join(dir, 'HiddifyCli.exe');
  }

  String get _dataDir {
    if (_serviceDataDir case final dir?) return dir;
    if (PlatformUtils.isWindows) {
      final base = Platform.environment['PROGRAMDATA'] ?? r'C:\ProgramData';
      return p.join(base, 'Hiddify', 'AdminBgService');
    }
    return '/var/lib/hiddify-admin-bgservice';
  }

  String get _secretPath => p.join(_dataDir, 'control.secret');

  String get _ownerUser =>
      PlatformUtils.isWindows ? (Platform.environment['USERNAME'] ?? '') : (Platform.environment['USER'] ?? '');

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async {
    final error = await super.setup(directories, debug, mode);
    if (error.isNotEmpty) return error;
    _workingDirectory = directories.workingDir.absolute;
    return '';
  }

  @override
  void onCoreProcessExited(String message) {
    // In VPN mode the engine runs in the service; only a proxy-mode connection went with the core.
    if (_usingAdminBg) return;
    // the engine's process ended without restoring the system proxy it set
    unawaited(_clearEngineLeftovers());
    if (_status.value is CoreStopped) return;
    _useBgClient(fgClient);
    _status.add(CoreStatus.stopped(alert: CoreAlert.startFailed, message: message));
  }

  @override
  Future<void> setOptions(SingboxConfigOption options) async {
    _options = options;
    // When admin_bgservice will own TUN, fg must not enable TUN; full settings go in Ensure.
    final adminOwnsTun = useAdminBgService || (options.enableTun && !await isPrivileged());
    final forFg = adminOwnsTun ? options.copyWith(enableTun: false) : options;
    final request = ChangeHiddifySettingsRequest(hiddifySettingsJson: jsonEncode(forFg.toJson()));
    _checkResponse(await fgClient.changeHiddifySettings(request));
    // a connection in the engine's process hot reloads there, with these settings
    final engine = engineClient;
    if (engine != null && !_usingAdminBg) _checkResponse(await engine.changeHiddifySettings(request));
  }

  Future<NeedAdminBgServiceResponse> needAdminBgService({
    required String serviceMode,
    required String settingsJson,
    required AdminPreference adminPreference,
    bool privilegeErrorRemembered = false,
  }) {
    return fgClient.needAdminBgService(
      NeedAdminBgServiceRequest(
        serviceMode: serviceMode,
        hiddifySettingsJson: settingsJson,
        adminPreference: adminPreference,
        privilegeErrorRemembered: privilegeErrorRemembered,
      ),
    );
  }

  @override
  Future<void> startManaged(String path, String name, bool disableMemoryLimit) {
    final options = _options;
    if (options == null) return Future.error(StateError('Apply connection options before starting the core.'));
    final start = ++_starts;
    return _unlessReplaced(start, () => _startManaged(options, start, path, name, disableMemoryLimit));
  }

  /// Runs the start number [start]. Whatever it ends with once a newer one began, such as a service
  /// channel the newer one closed, is [StartReplaced].
  Future<T> _unlessReplaced<T>(int start, Future<T> Function() run) async {
    try {
      return await run();
    } catch (_) {
      if (_starts != start) throw const StartReplaced();
      rethrow;
    }
  }

  Future<void> _startManaged(
    SingboxConfigOption options,
    int start,
    String path,
    String name,
    bool disableMemoryLimit,
  ) async {
    // this connect's choices, made just before it, outlive the stop of the last connection: without
    // them the waiting dialog never showed while the system asked for the password (hiddify-app#2582)
    final adminBgChosen = useAdminBgService;
    final wrap = wrapAdminElevation;
    final stops = _stops;
    await stop(byUser: false);
    _checkStart(start, stops);
    useAdminBgService = adminBgChosen;

    final wantAdminBg = useAdminBgService || options.enableTun;
    if (!wantAdminBg) {
      _usingAdminBg = false;
      final engine = await _engineWith(options);
      _useBgClient(engine);
      // the stop above may still be under way in the core
      // the start's outcome, not only its answer: see startAndConfirm
      _checkResponse(
        await startAndConfirm(
          engine,
          StartRequest(configPath: path, configName: name, disableMemoryLimit: disableMemoryLimit),
        ),
      );
      _checkStart(start, stops);
      _status.add(const CoreStatus.started());
      return;
    }

    // Already elevated: run TUN in this process, unless the kill switch's firewall is on, which only
    // the service keeps (needAdminBgService).
    if (!useAdminBgService && await isPrivileged()) {
      _status.add(const CoreStatus.starting());
      try {
        _usingAdminBg = false;
        final engine = await _engineWith(options);
        _useBgClient(engine);
        _checkResponse(
          await startAndConfirm(
            engine,
            StartRequest(configPath: path, configName: name, disableMemoryLimit: disableMemoryLimit),
          ),
        );
        _checkStart(start, stops);
        _status.add(const CoreStatus.started());
      } catch (error) {
        if (_starts == start) {
          _status.add(_stops != stops ? const CoreStatus.stopped() : CoreStatus.stopped(message: error.toString()));
        }
        rethrow;
      }
      return;
    }

    _status.add(const CoreStatus.starting());
    _serviceStart = start;
    try {
      var givenUp = false;
      void check() {
        if (givenUp) throw const _StartedAfterGivenUp();
        _checkStart(start, stops);
      }

      final ensure = _isAppImage
          ? _startAppImageServiceAndAttach(
              path: path,
              name: name,
              options: options,
              disableMemoryLimit: disableMemoryLimit,
              check: check,
            )
          : _ensureAdminBgAndAttach(
              path: path,
              name: name,
              options: options,
              disableMemoryLimit: disableMemoryLimit,
              check: check,
            );
      if (wrap != null) {
        final ok = await wrap(ensure);
        if (!ok) {
          givenUp = true;
          unawaited(_stopIfItStarts(ensure, start));
          throw const AdminPermissionRefused();
        }
      } else {
        await ensure;
      }
      check();
      _status.add(const CoreStatus.started());
    } catch (error) {
      await _abandonVpnStart(error, start, stops);
      rethrow;
    } finally {
      if (_serviceStart == start) _serviceStart = null;
    }
  }

  /// The user stopped waiting for the administrator prompt, but the prompt is still open: once they
  /// accept it, [ensure] starts the VPN all the same, while the app says it is not connected. It is
  /// stopped then, unless a newer connection is in the service, or on its way there.
  Future<void> _stopIfItStarts(Future<void> ensure, int start) async {
    try {
      await ensure;
    } on _StartedAfterGivenUp {
      if (_usingAdminBg || (_serviceStart ?? start) != start) return;
      loggy.info('the administrator prompt was accepted after its start was given up, stopping the VPN');
      try {
        await _stopServiceEngine(null, byUser: true);
      } catch (error) {
        loggy.warning('stopping the VPN of a start that was given up failed: $error');
      }
    } catch (error) {
      loggy.debug('the start given up at the administrator prompt ended: $error');
    }
  }

  /// Ends a start that is no longer wanted: a newer one began, or the user stopped it, though the service or the
  /// engine may have started it all the same ([_abandonVpnStart] stops that then).
  void _checkStart(int start, int stops) {
    if (_starts != start) throw const StartReplaced();
    if (_stops != stops) throw StateError('Stopped by the user while it started.');
  }

  /// The core a connection outside the VPN service runs in: the engine's own process, which has
  /// the app's rights (an elevated app's, for a TUN), given the connection's settings. Without a
  /// launcher, the core this app set up.
  Future<CoreClient> _engineWith(SingboxConfigOption options) async {
    final engine = await startEngine() ?? fgClient;
    _checkResponse(
      await engine.changeHiddifySettings(
        ChangeHiddifySettingsRequest(hiddifySettingsJson: jsonEncode(options.toJson())),
      ),
    );
    return engine;
  }

  Future<void> _ensureAdminBgAndAttach({
    required String path,
    required String name,
    required SingboxConfigOption options,
    required bool disableMemoryLimit,
    required void Function() check,
  }) async {
    final workingDirectory = _workingDirectory;
    if (workingDirectory == null) throw StateError('Set up the core before starting VPN mode.');
    final snapshot = await snapshotVpnConfiguration(path, workingDirectory);
    final resources = <String, List<int>>{};
    for (final entry in snapshot.$2.entries) {
      resources[entry.key] = entry.value;
    }

    EnsureAdminBgServiceProgress? last;
    String? lastMessage;
    await for (final event in fgClient.ensureAdminBgService(
      EnsureAdminBgServiceRequest(
        configContent: snapshot.$1,
        configName: name,
        settingsJson: jsonEncode(options.toJson()),
        resources: resources.entries,
        disableMemoryLimit: disableMemoryLimit,
        ownerPid: pid,
        cliPath: _cliPath,
        ownerUser: _ownerUser,
        // a proxy mode whose profile needs administrator rights runs without the TUN
        proxyOnly: !options.enableTun,
      ),
    )) {
      last = event.progress;
      lastMessage = event.message;
      if (event.progress == EnsureAdminBgServiceProgress.ENSURE_ADMIN_BG_FAILED_PERMISSION_DENIED) {
        throw const AdminPermissionRefused();
      }
      if (event.progress == EnsureAdminBgServiceProgress.ENSURE_ADMIN_BG_FAILED_OTHER) {
        throw VpnServiceFailure(
          (event.message.isNotEmpty)
              ? event.message
              : 'Could not start the VPN service. Allow the administrator prompt and try again.',
        );
      }
    }
    if (last != EnsureAdminBgServiceProgress.ENSURE_ADMIN_BG_SERVICE_CONNECTED) {
      throw StateError(
        (lastMessage != null && lastMessage.isNotEmpty) ? lastMessage : 'The VPN service did not become ready.',
      );
    }

    final secret = (await File(_secretPath).readAsString()).trim();
    if (secret.length < 32) {
      throw StateError('The VPN service secret is missing. Reinstall the VPN service.');
    }
    check();
    await _attachService(_servicePort, secret, readServiceCertificate(_dataDir), options);
  }

  /// The AppImage's VPN: its own service, started as root through pkexec on the first connect and
  /// kept while the app runs, so later connects ask for nothing. The engine starts with the same
  /// request as through the installed service.
  Future<void> _startAppImageServiceAndAttach({
    required String path,
    required String name,
    required SingboxConfigOption options,
    required bool disableMemoryLimit,
    required void Function() check,
  }) async {
    final workingDirectory = _workingDirectory;
    if (workingDirectory == null) throw StateError('Set up the core before starting VPN mode.');
    var service = _appImageService;
    if (service == null || !service.running) {
      service = await AppImageService.start(
        Platform.environment['APPIMAGE']!,
        pid,
        asRoot: await isPrivileged(),
      );
      _appImageService = service;
    }
    final snapshot = await snapshotVpnConfiguration(path, workingDirectory);
    final channel = ClientChannel(
      '127.0.0.1',
      port: service.port,
      options: ChannelOptions(credentials: serviceCredentials(service.certificate)),
    );
    try {
      await HiddifyAdminBGClient(channel, options: CallOptions(metadata: {'x-hiddify-secret': service.secret})).start(
        AdminBgStartRequest(
          configContent: snapshot.$1,
          configName: name,
          settingsJson: jsonEncode(options.toJson()),
          resources: snapshot.$2.entries,
          disableMemoryLimit: disableMemoryLimit,
          ownerPid: pid,
          proxyOnly: !options.enableTun,
        ),
      );
    } finally {
      unawaited(channel.shutdown());
    }
    check();
    await _attachService(service.port, service.secret, service.certificate, options);
  }

  /// Points the background client at a running VPN service, and hands its system proxy to this
  /// app's core.
  Future<void> _attachService(int port, String secret, String? certificate, SingboxConfigOption options) async {
    _secret = secret;
    _servicePortInUse = port;
    final old = _serviceChannel;
    _serviceChannel = ClientChannel(
      '127.0.0.1',
      port: port,
      options: ChannelOptions(credentials: serviceCredentials(certificate)),
    );
    bgClient = CoreClient(_serviceChannel!, options: CallOptions(metadata: {'x-hiddify-secret': _secret}));
    if (old != null) unawaited(old.shutdown());
    _usingAdminBg = true;
    _clientChanges.add(null);
    await _applyServiceSystemProxy(options);
  }

  /// The service may die while its VPN runs (a crash, killed, the AppImage's root copy ended): the
  /// app would show it connected with no VPN at all. Its status is asked every few seconds.
  void _watchService() {
    _serviceWatch?.cancel();
    _serviceHealth = ServiceWatch();
    _serviceWatch = Timer.periodic(const Duration(seconds: 2), (_) => unawaited(_checkService()));
  }

  void _unwatchService() {
    _serviceWatch?.cancel();
    _serviceWatch = null;
  }

  Future<void> _checkService() async {
    final channel = _serviceChannel;
    if (_checkingService || channel == null || !_usingAdminBg || _status.value is! CoreStarted) return;
    _checkingService = true;
    final owed = _owedSystemProxy;
    try {
      final status = await HiddifyAdminBGClient(
        channel,
        options: CallOptions(metadata: {'x-hiddify-secret': _secret}),
      ).status(Empty()).timeout(const Duration(seconds: 5));
      _serviceHealth.answered();
      // the service answers without an engine: it was restarted (systemd, Windows), and took the
      // VPN down with the process
      if (status.message == 'stopped') {
        await _serviceLost('The VPN service restarted, and the VPN stopped with it.');
      } else if (owed != null && identical(owed, _owedSystemProxy)) {
        // still owed: no stop, and no newer config, came while the service was asked
        _owedSystemProxy = null;
        // not awaited: the checks go on while the core sets it, and beside a TUN it only warns
        unawaited(_setServiceSystemProxy(status, owed));
      }
    } catch (error) {
      final lost = _serviceHealth.missed(portOpen: await ServiceWatch.portOpen(_servicePortInUse));
      if (lost == null) {
        loggy.info('the VPN service did not answer a check: $error');
        return;
      }
      // hung, its engine may still route: it is stopped
      await _serviceLost(lost, stopEngine: true);
    } finally {
      _checkingService = false;
    }
  }

  /// Reports a VPN whose service is gone, as a failure; the service undoes the routing its engine
  /// left when it starts again (hiddify-core CleanupLeftovers).
  ///
  /// With [stopEngine] the service did not answer at all: if it is only hung, its engine may still
  /// route the traffic through a TUN the app no longer follows, so it is asked to stop it as well.
  Future<void> _serviceLost(String message, {bool stopEngine = false}) async {
    // a stop or a restart under way changed the status: the loss is theirs to report
    if (!_usingAdminBg || _status.value is! CoreStarted) return;
    _unwatchService();
    final stops = _stops;
    final lost = _serviceChannel;
    _serviceChannel = null;
    _usingAdminBg = false;
    _useBgClient(fgClient);
    await _restoreServiceSystemProxy();
    if (stopEngine) {
      try {
        await _stopServiceEngine(lost, byUser: _stops != stops);
      } catch (error) {
        loggy.debug('stopping the engine of a lost VPN service: $error');
      }
    }
    if (lost != null) unawaited(lost.shutdown().catchError((_) {}));
    loggy.warning(message);
    _status.add(CoreStatus.stopped(alert: CoreAlert.serviceLost, message: message));
  }

  /// Stops the service's engine: through the CLI for the installed service (which the CLI may need
  /// to reach first), over the API for the AppImage's, whose CLI is not reachable from outside it.
  ///
  /// The user's stop removes the kill switch's firewall. When the app stops the engine by itself (not
  /// [byUser]), it stays: the user still counts on it (hiddify-app#3106).
  Future<void> _stopServiceEngine(ClientChannel? channel, {required bool byUser}) async {
    if (_isAppImage) {
      if (channel == null) {
        await _askService((client) => client.stop(AdminBgStopRequest(keepKillSwitch: !byUser)));
        return;
      }
      await HiddifyAdminBGClient(
        channel,
        options: CallOptions(metadata: {'x-hiddify-secret': _secret}),
      ).stop(AdminBgStopRequest(keepKillSwitch: !byUser)).timeout(const Duration(seconds: 10));
      return;
    }
    await _runCli(['admin_bgservice', 'disconnect', if (!byUser) 'keep-killswitch']);
  }

  /// The service runs as root and cannot set the user's system proxy (the user's desktop session,
  /// D-Bus and Wayland, is out of its reach), so it reports where its config wanted it: the system
  /// proxy mode, or a profile's own proxy inbound beside the TUN. This app's core, which runs as the
  /// user, points the system proxy there, and restores it on disconnect or when it exits.
  ///
  /// The engine runs by now: the service confirmed it. Beside a TUN, a service only slow to answer
  /// here must not end that VPN: [_checkService], which tells a slow service from a lost one, sets
  /// the system proxy with the first answer it gets.
  Future<void> _applyServiceSystemProxy(SingboxConfigOption options) async {
    _owedSystemProxy = null;
    final channel = _serviceChannel;
    if (channel == null) return;
    final AdminBgResponse status;
    try {
      status = await HiddifyAdminBGClient(
        channel,
        options: CallOptions(metadata: {'x-hiddify-secret': _secret}),
      ).status(Empty()).timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // the system proxy mode is pointless without it
      if (!options.enableTun) {
        throw const VpnServiceFailure('The VPN service did not answer in time, so the system proxy could not be set.');
      }
      // stopped meanwhile: this start must not end as connected
      if (!identical(channel, _serviceChannel)) rethrow;
      loggy.warning('the VPN service is slow to answer, the system proxy is set once it does');
      _owedSystemProxy = options;
      return;
    }
    // stopped meanwhile: the stop has already restored the system proxy
    if (!identical(channel, _serviceChannel)) return;
    await _setServiceSystemProxy(status, options);
  }

  /// Points the user's system proxy where [status] says, or restores it when it names no address.
  Future<void> _setServiceSystemProxy(AdminBgResponse status, SingboxConfigOption options) async {
    if (status.systemProxy.isEmpty) {
      await _restoreServiceSystemProxy();
      return;
    }
    // before the call: a stop that comes during it restores the system proxy as well
    _serviceSystemProxy = true;
    final call = fgClient.setSystemProxyEnabled(
      SetSystemProxyEnabledRequest(isEnabled: true, address: status.systemProxy, supportSocks: status.systemProxySocks),
    );
    final setting = call.then<void>((_) {}, onError: (_) {});
    _settingSystemProxy = setting;
    try {
      final response = await call;
      if (response.code != ResponseCode.OK) throw StateError('Could not set the system proxy: ${response.message}');
    } catch (error) {
      // the system proxy mode is pointless without it; beside a TUN it is only a convenience
      if (!options.enableTun) rethrow;
      loggy.warning('setting the system proxy failed: $error');
    } finally {
      if (identical(_settingSystemProxy, setting)) _settingSystemProxy = null;
    }
  }

  @override
  Future<bool?> reloadManaged(String path, String name, bool disableMemoryLimit) async {
    if (!_usingAdminBg) return null;
    try {
      return await _sendToService(path, name, disableMemoryLimit, restart: false);
    } catch (error) {
      loggy.info('the VPN service did not hot reload, restarting: $error');
      return false;
    }
  }

  @override
  Future<bool?> restartManaged(String path, String name, bool disableMemoryLimit) async {
    final options = _options;
    // a connection moving out of the service (a VPN switched to a proxy mode) starts anew
    if (!_usingAdminBg || options == null || !(useAdminBgService || options.enableTun)) return null;
    final start = ++_starts;
    return _unlessReplaced(start, () => _restartInService(start, path, name, disableMemoryLimit));
  }

  Future<bool> _restartInService(int start, String path, String name, bool disableMemoryLimit) async {
    final stops = _stops;
    _status.add(const CoreStatus.starting());
    try {
      final restarted = await _sendToService(path, name, disableMemoryLimit, restart: true);
      _checkStart(start, stops);
      if (restarted) _status.add(const CoreStatus.started());
      return restarted;
    } catch (error) {
      await _abandonVpnStart(error, start, stops);
      rethrow;
    }
  }

  /// Sends the config to the running VPN service, as the start does (a snapshot without file
  /// paths): a hot reload, or a restart of its engine. The system proxy hand-off follows the new
  /// config, which may point it elsewhere or no longer want one.
  Future<bool> _sendToService(String path, String name, bool disableMemoryLimit, {required bool restart}) async {
    final options = _options;
    final workingDirectory = _workingDirectory;
    final channel = _serviceChannel;
    if (options == null || workingDirectory == null || channel == null) return false;
    final snapshot = await snapshotVpnConfiguration(path, workingDirectory);
    final request = AdminBgStartRequest(
      configContent: snapshot.$1,
      configName: name,
      settingsJson: jsonEncode(options.toJson()),
      resources: snapshot.$2.entries,
      disableMemoryLimit: disableMemoryLimit,
      ownerPid: pid,
      proxyOnly: !options.enableTun,
    );
    final client = HiddifyAdminBGClient(channel, options: CallOptions(metadata: {'x-hiddify-secret': _secret}));
    await (restart ? client.restart(request) : client.reload(request));
    await _applyServiceSystemProxy(options);
    return true;
  }

  /// Asks the library in this process to undo what the engine's process left (the system proxy its
  /// inbound set) once that process has ended: a disable without an address does it (hiddify-core
  /// cleanupStoppedEngine). The library runs as the user, as the engine did.
  Future<void> _clearEngineLeftovers() async {
    try {
      await fgClient
          .setSystemProxyEnabled(SetSystemProxyEnabledRequest(isEnabled: false))
          .timeout(const Duration(seconds: 5));
    } catch (error) {
      loggy.warning('clearing what the engine left failed: $error');
    }
  }

  Future<void> _restoreServiceSystemProxy() async {
    _owedSystemProxy = null;
    if (!_serviceSystemProxy) return;
    _serviceSystemProxy = false;
    try {
      // the core runs its calls side by side: a restore sent during the set could be done before it
      await _settingSystemProxy?.timeout(const Duration(seconds: 5), onTimeout: () {});
      await fgClient
          .setSystemProxyEnabled(SetSystemProxyEnabledRequest(isEnabled: false))
          .timeout(const Duration(seconds: 5));
    } catch (error) {
      loggy.warning('restoring the system proxy failed: $error');
    }
  }

  /// Tears down a partial VPN connect so the UI never stays Connected/Starting.
  ///
  /// [stops] is [_stops] as the start began. A start the user stopped since, or whose administrator
  /// prompt they refused, ends as their stop; any other failed by itself, and the kill switch holds.
  ///
  /// [start] is its number: once a newer start began, the service and all of the state are that one's.
  Future<void> _abandonVpnStart(Object error, int start, int stops) async {
    if (_starts != start) return;
    await _restoreServiceSystemProxy();
    if (_starts != start) return;
    final failedChannel = _serviceChannel;
    _serviceChannel = null;
    _usingAdminBg = false;
    _useBgClient(fgClient);
    try {
      await _stopServiceEngine(failedChannel, byUser: _stops != stops || error is AdminPermissionRefused);
    } catch (_) {}
    if (failedChannel != null) {
      unawaited(() async {
        try {
          await failedChannel.shutdown();
        } catch (_) {}
      }());
    }
    if (_starts != start) return;
    final message = error.toString();
    _status.add(
      _stops != stops ? const CoreStatus.stopped() : CoreStatus.stopped(alert: CoreAlert.startFailed, message: message),
    );
    loggy.warning('VPN start failed: $message');
  }

  /// Re-arms the background listeners only when the client really changes. Every event reopens
  /// the bg log stream, and a stop followed by a proxy-mode start sent two for the same client.
  void _useBgClient(CoreClient client) {
    if (identical(bgClient, client)) return;
    bgClient = client;
    _clientChanges.add(null);
  }

  /// Whether a VPN runs in the service, and not in this app's own engine.
  bool get usesVpnService => _usingAdminBg;

  /// Whether this app runs with administrator rights: nothing has to ask for them then.
  Future<bool> isPrivileged() async {
    final cached = _privileged;
    if (cached != null) return cached;
    // The in-process core checks its own token (hutils.IsAdmin): no `id -u` or
    // PowerShell child process, which antivirus heuristics score against a GUI app.
    try {
      final privileged = (await fgClient.isAdmin(Empty())).isAdmin;
      loggy.debug('core IsAdmin: $privileged');
      _privileged = privileged;
      return privileged;
    } catch (e) {
      // Not cached: the core may simply not be up yet.
      loggy.warning('core IsAdmin failed, assuming unprivileged: $e');
      return false;
    }
  }

  Future<void> _runCli(List<String> args) async {
    if (_cliRunner case final run?) return run(args);
    final result = await Process.run(_cliPath, args);
    if (result.exitCode != 0) {
      final message = result.stderr.toString().trim();
      throw StateError(message.isEmpty ? 'The VPN service command failed.' : message);
    }
  }

  void _checkResponse(CoreInfoResponse response, {bool allowStopped = false}) {
    if (response.messageType != MessageType.EMPTY &&
        response.messageType != MessageType.ALREADY_STARTED &&
        !(allowStopped && response.messageType == MessageType.ALREADY_STOPPED)) {
      throw StateError('${response.messageType}: ${response.message}');
    }
  }

  @override
  Future<bool> stop({required bool byUser}) async {
    if (byUser) _stops++;
    _status.add(const CoreStatus.stopping());
    final wasAdminBg = _usingAdminBg;
    await _restoreServiceSystemProxy();
    final old = _serviceChannel;
    _serviceChannel = null;
    _usingAdminBg = false;
    useAdminBgService = false;
    wrapAdminElevation = null;
    _useBgClient(fgClient);
    if (wasAdminBg) {
      try {
        await _stopServiceEngine(old, byUser: byUser);
      } catch (error) {
        loggy.warning('stopping the VPN service failed: $error');
      }
    } else if (byUser && (_serviceStart != null || !killSwitchNeverSet(_dataDir))) {
      // a start on its way there is given up; and when the app stopped the engine by itself before, the kill
      // switch's firewall stayed, which the user's stop ends
      await _askService((client) => client.stop(AdminBgStopRequest()));
    }
    if (old != null) {
      unawaited(() async {
        try {
          await old.shutdown();
        } catch (error) {
          loggy.warning('service channel shutdown failed: $error');
        }
      }());
    }
    // the engine's process ends with its connection; without one, the core this app set up ran it
    final engine = engineClient;
    try {
      // Bounded: a stalled channel must fail the stop, not leave the next connect stuck on connecting.
      _checkResponse(await (engine ?? fgClient).stop(Empty()).timeout(const Duration(seconds: 5)), allowStopped: true);
    } catch (error) {
      loggy.warning('stopping the core failed: $error');
    }
    // also an engine still starting, or one an earlier stop is still waiting for: the leftovers are
    // cleared once it has exited, not while it still runs
    if (engine != null || engineActive) {
      await stopEngine();
      // the engine restores the system proxy as it exits; one killed when it did not exit in time
      // could not
      await _clearEngineLeftovers();
    }
    _status.add(const CoreStatus.stopped());
    return true;
  }

  @override
  Future<bool> isBgClientAvailable() async {
    if (!_usingAdminBg) return identical(bgClient, fgClient) || engineClient != null;
    if (_isAppImage) return _appImageService?.running ?? false;
    try {
      final socket = await Socket.connect('127.0.0.1', _servicePortInUse, timeout: const Duration(milliseconds: 200));
      socket.destroy();
      return File(_secretPath).existsSync();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> resetTunnel() async {
    await stop(byUser: true);
    return true;
  }

  @override
  bool get hasKillSwitchFirewall => true;

  @override
  Future<AdminBgResponse?> adminServiceStatus() => _askService((client) => client.status(Empty()));

  @override
  Future<AdminBgResponse?> releaseKillSwitchFirewall({bool elevate = false}) async {
    final answer = await _askService((client) => client.releaseKillSwitch(Empty()));
    if (answer != null) return answer;
    // no service, and none ever set the rule: nothing to ask an administrator for
    if (killSwitchNeverSet(_dataDir)) return AdminBgResponse(message: 'OK', killSwitchFirewall: false);
    if (!elevate) return null;
    // The service does not answer: on Linux the administrator prompt removes the rule through the
    // command line (the AppImage's own image, whose service ended with the app before). Windows has
    // none without a PowerShell child, which antivirus scores against the app: its service starts
    // again by itself after a crash (its recovery action), and the caller asks again.
    if (!PlatformUtils.isLinux) return null;
    final command = _isAppImage
        ? [Platform.environment['APPIMAGE']!, 'HiddifyCli', 'admin_bgservice', 'killswitch', 'release']
        : [_cliPath, 'admin_bgservice', 'killswitch', 'release'];
    try {
      final result = await Process.run(systemProgram('pkexec') ?? '/usr/bin/pkexec', command);
      if (result.exitCode != 0) {
        loggy.warning('kill switch: the firewall could not be removed: ${result.stderr}');
        return null;
      }
      return AdminBgResponse(message: 'OK', killSwitchFirewall: false);
    } catch (error) {
      loggy.warning('kill switch: no administrator prompt to remove the firewall: $error');
      return null;
    }
  }

  /// Asks the VPN service on a channel of its own, connected or not: the installed service with its
  /// secret file, or the AppImage's while it runs. Null when it does not answer.
  Future<AdminBgResponse?> _askService(Future<AdminBgResponse> Function(HiddifyAdminBGClient client) ask) async {
    try {
      return await _onServiceChannel((channel, options) => ask(HiddifyAdminBGClient(channel, options: options)));
    } catch (error) {
      loggy.debug('the VPN service did not answer: $error');
      return null;
    }
  }

  /// Runs [call] on a channel of its own to the VPN service (see [_askService]), within 5 seconds.
  /// Throws when the service is not there or does not answer.
  Future<T> _onServiceChannel<T>(Future<T> Function(ClientChannel channel, CallOptions options) call) async {
    final int port;
    final String secret;
    final String? certificate;
    if (_isAppImage) {
      final service = _appImageService;
      if (service == null || !service.running) throw StateError('the VPN service does not run');
      port = service.port;
      secret = service.secret;
      certificate = service.certificate;
    } else {
      secret = (await File(_secretPath).readAsString()).trim();
      certificate = readServiceCertificate(_dataDir);
      port = _servicePort;
    }
    final channel = ClientChannel(
      '127.0.0.1',
      port: port,
      options: ChannelOptions(credentials: serviceCredentials(certificate)),
    );
    try {
      return await call(
        channel,
        CallOptions(metadata: {'x-hiddify-secret': secret}),
      ).timeout(const Duration(seconds: 5));
    } finally {
      unawaited(channel.shutdown().catchError((_) {}));
    }
  }

  /// A VPN service the app no longer follows (it stopped unexpectedly, and the system started it
  /// again) keeps its crash reports and its log: the app's report needs them to show why it stopped.
  @override
  Future<List<int>?> backgroundDiagnostics(ExportDiagnosticsRequest request) async {
    if (_usingAdminBg || !isSingleChannel()) return super.backgroundDiagnostics(request);
    if (!_isAppImage && !File(_secretPath).existsSync()) return null;
    final response = await _onServiceChannel(
      (channel, options) => CoreClient(channel, options: options).exportDiagnostics(request),
    );
    return response.content;
  }

  @override
  Future<void> shutdown() async {
    // the AppImage's root service stops its engine and exits with the app; asked first, so it is
    // done before the image's files go away with the app
    final service = _appImageService;
    _appImageService = null;
    await service?.stop();
    // the library in this process set it for the VPN service; it goes with this process
    await _restoreServiceSystemProxy();
    await super.shutdown();
    await _clearEngineLeftovers();
  }

  @override
  Future<void> dispose() async {
    _unwatchService();
    await _serviceChannel?.shutdown();
    await _clientChanges.close();
    await _status.close();
  }
}

/// The service started the VPN of a start the user had stopped waiting for.
class _StartedAfterGivenUp implements Exception {
  const _StartedAfterGivenUp();
}
