import 'dart:async';

import 'package:grpc/grpc.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/grpc_stream_cancel.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';

/// Starts the core through [client] once it has stopped. A stop sent just before may still be under
/// way, as the core answers a stop at once and stops in the background, and it refuses a start
/// until then (INSTANCE_NOT_STOPPED); so it is asked again, for [patience] at most.
Future<CoreInfoResponse> startOnceStopped(
  CoreClient client,
  StartRequest request, {
  Duration patience = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(patience);
  while (true) {
    final response = await client.start(request);
    if (response.messageType != MessageType.INSTANCE_NOT_STOPPED || DateTime.now().isAfter(deadline)) {
      return response;
    }
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}

/// Starts the core through [client] (see [startOnceStopped]) and returns how the start ended. The
/// core answers Start as soon as it has queued it, and a start that fails afterwards (its port in
/// use, a config the engine refuses) is reported only on its status stream: STARTING, then STOPPED
/// with the reason. Taken from the answer alone, such a start was a connect that worked, with no
/// core behind it. The answer is returned when it is already the outcome (a refusal, or already
/// started); otherwise the status that ends the start, within [timeout].
Future<CoreInfoResponse> startAndConfirm(
  CoreClient client,
  StartRequest request, {
  Duration patience = const Duration(seconds: 10),
  Duration timeout = const Duration(minutes: 2),
}) async {
  final outcome = Completer<CoreInfoResponse>();
  var starting = false;
  // listened to before the start: its STARTING and its outcome may come before Start's answer.
  // cancelOnUnsubscribe: the wait can end (Start's answer is the outcome) before the call's HTTP/2
  // stream is open, and a plain cancel then left the call open and unread, stalling the channel.
  final statuses = client
      .coreInfoListener(Empty())
      .cancelOnUnsubscribe
      .listen(
        (info) {
          if (outcome.isCompleted) return;
          switch (info.coreState) {
            case CoreStates.STARTING:
              starting = true;
            case CoreStates.STARTED || CoreStates.WAITING || CoreStates.NO_AVAILABLE_PROXIES:
              outcome.complete(info);
            // a STOPPED before STARTING is the state before this start (a new listener is told it);
            // one after it ends the start, with the reason, or as not started when it has none
            case CoreStates.STOPPED when starting:
              outcome.complete(
                info.messageType == MessageType.EMPTY
                    ? CoreInfoResponse(
                        coreState: CoreStates.STOPPED,
                        messageType: MessageType.INSTANCE_NOT_STARTED,
                        message: info.message.isEmpty ? 'the core stopped while it started' : info.message,
                      )
                    : info,
              );
            default:
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!outcome.isCompleted) outcome.completeError(error, stackTrace);
        },
        cancelOnError: true,
      );
  try {
    final response = await startOnceStopped(client, request, patience: patience);
    if (response.messageType != MessageType.EMPTY) return response;
    return await outcome.future.timeout(timeout);
  } finally {
    unawaited(statuses.cancel());
  }
}

/// Restarts the core through [client] and returns how the restart ended. The core answers Restart
/// at once (STOPPING) and reports the outcome only on its status stream: STOPPING, STOPPED, then
/// STARTING and STARTED, or STOPPED with the reason. Taken from the answer alone, a restart whose
/// start failed was a reload that worked, with no core behind it. The answer is returned when it is
/// already the outcome (a refusal); otherwise the status that ends the restart's start, within
/// [timeout]. Everything before its STARTING (the state the listener is told first, the stop) is
/// not the outcome.
Future<CoreInfoResponse> restartAndConfirm(
  CoreClient client,
  StartRequest request, {
  Duration timeout = const Duration(minutes: 2),
}) async {
  final listening = Completer<void>();
  final outcome = Completer<CoreInfoResponse>();
  var starting = false;
  final statuses = client
      .coreInfoListener(Empty())
      .cancelOnUnsubscribe
      .listen(
        (info) {
          // the core tells a new listener its state first, once it has subscribed it: the restart
          // is sent after that, so none of its states is missed
          if (!listening.isCompleted) return listening.complete();
          if (outcome.isCompleted) return;
          switch (info.coreState) {
            case CoreStates.STARTING:
              starting = true;
            case CoreStates.STARTED || CoreStates.WAITING || CoreStates.NO_AVAILABLE_PROXIES when starting:
              outcome.complete(info);
            case CoreStates.STOPPED when starting:
              outcome.complete(
                info.messageType == MessageType.EMPTY
                    ? CoreInfoResponse(
                        coreState: CoreStates.STOPPED,
                        messageType: MessageType.INSTANCE_NOT_STARTED,
                        message: info.message.isEmpty ? 'the core stopped while it restarted' : info.message,
                      )
                    : info,
              );
            default:
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!listening.isCompleted) return listening.completeError(error, stackTrace);
          if (!outcome.isCompleted) outcome.completeError(error, stackTrace);
        },
        cancelOnError: true,
      );
  try {
    await listening.future.timeout(timeout);
    final response = await client.restart(request);
    if (response.messageType != MessageType.EMPTY) return response;
    return await outcome.future.timeout(timeout);
  } finally {
    unawaited(statuses.cancel());
  }
}

/// A start or restart that a newer one took the place of: the connection and its status are the newer
/// one's, and this one did not fail.
class StartReplaced implements Exception {
  const StartReplaced();

  @override
  String toString() => 'Another connection was started meanwhile.';
}

class CoreInterface {
  late CoreClient fgClient;
  late CoreClient bgClient;

  bool get managesLifecycle => false;
  bool get persistsAfterAppExit => false;
  Stream<CoreStatus>? get managedStatus => null;
  Stream<void>? get clientChanges => null;

  /// An event each time a core process the app started crashed while the app runs (desktop), or a
  /// start or stop took so long that the core may have reported it as hung (mobile), once its report
  /// can be listed: the crash report is offered then, not only at the next start.
  Stream<void> get coreCrashes => const Stream.empty();

  Future<void> setOptions(SingboxConfigOption options) async {}
  Future<void> dispose() async {}

  /// Stops the core's own process, when it has one, before the app quits (desktop).
  Future<void> shutdown() async {}

  /// Applies a changed config to a connection that runs in a privileged engine (the VPN service, a
  /// Network Extension), whose control port refuses the core's own hot reload: true when it was
  /// applied, false when the connection must be started again. Null when the connection does not
  /// run there, so the core's hot reload applies.
  Future<bool?> reloadManaged(String path, String name, bool disableMemoryLimit) async => null;

  /// Starts a connection that runs in the VPN service again with a changed config, in the service,
  /// when the new settings still need it: true when it was restarted there. Null when it does not
  /// run there or should move out of it (a VPN switched to a proxy mode); [startManaged] applies.
  Future<bool?> restartManaged(String path, String name, bool disableMemoryLimit) async => null;
  Future<void> startManaged(String path, String name, bool disableMemoryLimit) =>
      Future<void>.error(UnimplementedError());

  Future<String> setup(Directories directories, bool debug, int mode) async {
    return "";
  }

  /// Whether the app's own core has gone since its setup and only another [setup] brings it back
  /// (desktop: its process crashed and was not started again).
  bool get frontNeedsSetup => false;

  Future<CoreStatus> setupBackground(String path, String name) async {
    return const CoreStarted();
  }

  Future<bool> restart(String path, String name) async {
    return false;
  }

  /// Stops the core. [byUser]: the user asked for it, or did what ends the connection (quit the app,
  /// deleted the profile). When the app stops by itself, to clean up or to connect again, the kill
  /// switch's firewall stays: the user still counts on it (hiddify-app#3106).
  Future<bool> stop({required bool byUser}) async {
    return false;
  }

  Future<bool> isBgClientAvailable() async {
    return true;
  }

  bool isSingleChannel() {
    // return true;
    return fgClient == bgClient;
  }

  /// The background core's own diagnostics zip, for the app's report: its crash reports, the
  /// previous run's goroutines and its log. Null when there is no background core apart from
  /// [fgClient]. It may not run at all, so it gets a few seconds; an error is its failure to answer.
  Future<List<int>?> backgroundDiagnostics(ExportDiagnosticsRequest request) async {
    if (isSingleChannel()) return null;
    final response = await bgClient.exportDiagnostics(
      request,
      options: CallOptions(timeout: const Duration(seconds: 5)),
    );
    return response.content;
  }

  /// Whether the two channels reach one core process, so its log comes down both of them. On
  /// Android the VPN service runs in the app's process (no android:process), and a listener on
  /// each channel logged every core line twice.
  bool get coreSharesProcess => false;

  /// Whether the system keeps a VPN profile for the app that [resetTunnel] can remove.
  bool get hasVpnProfile => false;

  Future<bool> resetTunnel() async {
    return false;
  }

  /// Whether a privileged VPN service keeps the kill switch's firewall rule here: Windows, Linux and
  /// the macOS tunnel service, not a phone or a Network Extension.
  bool get hasKillSwitchFirewall => false;

  /// Whether the system itself keeps the kill switch: Apple's VPN (iOS, and macOS with the Network
  /// Extension, the Mac App Store build among them) routes all traffic into the tunnel and drops it
  /// while the tunnel is down (includeAllNetworks), with no firewall rule of ours.
  bool get killSwitchBySystem => false;

  /// The privileged VPN service's status, with the kill switch's firewall rule; null when there is
  /// no service or it does not answer.
  Future<AdminBgResponse?> adminServiceStatus() async => null;

  /// Asks the privileged VPN service to remove the kill switch's firewall rule now (the user turned
  /// the kill switch or its firewall off while disconnected); null when it does not answer.
  ///
  /// With [elevate], a service that does not answer (crashed and not back yet, or the AppImage's,
  /// which ends with the app) is gone around: the system's administrator prompt runs
  /// `admin_bgservice killswitch release`, which removes the rule itself.
  Future<AdminBgResponse?> releaseKillSwitchFirewall({bool elevate = false}) async => null;

  /// Tells the VPN profile that the kill switch changed (Apple: includeAllNetworks), so turning it
  /// off lets the traffic out also while the tunnel is down, not only from the next connect.
  /// On iOS, [applePush] also takes Apple's push notifications into the tunnel.
  Future<void> killSwitchChanged({required bool on, required bool allowLan, required bool applePush}) async {}

  /// Where the command line (`HiddifyCli app ...`) reaches [fgClient]: its address and the
  /// certificate it presents. The command line presents the client identity kept on disk under the
  /// base folder's `grpc/`, which this makes sure the core trusts. Null where the app can not be
  /// controlled so (a phone, an insecure core).
  Future<({String address, String serverCertificatePem})?> appControlEndpoint(Directories directories) async => null;

  Future<bool> isActiveFg() async {
    return true;
  }

  Future<bool> isActiveBg() async {
    return true;
  }

  bool isInitialized() {
    try {
      final _ = bgClient; // Check whether the late client field has been initialized.
      return true;
    } catch (_) {
      return false;
    }
  }
}
