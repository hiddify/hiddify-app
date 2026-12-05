import 'dart:async';

import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// What the kill switch's firewall rule (desktop: WFP, pf, nftables, kept by the privileged core)
/// is doing right now.
enum KillSwitchFirewallState {
  /// The rule is in place: nothing goes out outside the tunnel.
  active,

  /// The rule is not in place.
  inactive,

  /// This platform has no firewall rule: Android keeps a blocking VPN instead, iOS has neither.
  unsupported,

  /// The privileged core did not answer (not installed, not running).
  unknown,
}

/// The firewall rule's state, asked of the privileged core; refresh it to check again.
final killSwitchFirewallProvider = FutureProvider.autoDispose<KillSwitchFirewallState>((ref) async {
  final core = ref.watch(hiddifyCoreServiceProvider).core;
  if (!core.hasKillSwitchFirewall) return KillSwitchFirewallState.unsupported;
  final status = await core.adminServiceStatus();
  if (status == null) return KillSwitchFirewallState.unknown;
  return status.killSwitchFirewall ? KillSwitchFirewallState.active : KillSwitchFirewallState.inactive;
});

/// The privileged core's line on the firewall rule (what it lets through, or why it is not in
/// place); empty when it says nothing or does not answer.
final killSwitchFirewallDetailProvider = FutureProvider.autoDispose<String>((ref) async {
  final core = ref.watch(hiddifyCoreServiceProvider).core;
  if (!core.hasKillSwitchFirewall) return '';
  return (await core.adminServiceStatus())?.killSwitchDetail ?? '';
});

/// Removes the firewall rule now, through the privileged core: for turning the kill switch or its
/// firewall off, when no start tells the core. Call the function it gives, with elevate when the
/// user did it (an administrator prompt may then remove the rule while the service is down); it
/// is true when the rule is gone, or this platform has none.
final killSwitchFirewallReleaseProvider = Provider<Future<bool> Function({bool elevate})>((ref) {
  return ({bool elevate = false}) async {
    final core = ref.read(hiddifyCoreServiceProvider).core;
    if (!core.hasKillSwitchFirewall) return true;
    final response = await core.releaseKillSwitchFirewall(elevate: elevate);
    ref.invalidate(killSwitchFirewallProvider);
    return response != null && !response.killSwitchFirewall;
  };
});

/// Keeps the system as the user's settings say: while the kill switch or its firewall is off, a
/// rule still in place goes. The rule outlives a crash of the service, and the user may turn the
/// kill switch off while the service is down and cannot hear it (Windows starts it again after a
/// crash, systemd and launchd too, the AppImage's ends with the app): so on every start of the app
/// and every change, and again every 15 seconds until the service answers, the rule is looked at.
final killSwitchFirewallReconcilerProvider = Provider<void>((ref) {
  final core = ref.watch(hiddifyCoreServiceProvider).core;
  if (!core.hasKillSwitchFirewall) return;
  final wanted = ref.watch(ConfigOptions.killSwitch) && ref.watch(ConfigOptions.killSwitchFirewall);
  if (wanted) return;
  final release = ref.read(killSwitchFirewallReleaseProvider);
  Timer? retry;
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    retry?.cancel();
  });
  Future<void> check() async {
    if (disposed) return;
    final status = await core.adminServiceStatus();
    if (disposed) return;
    if (status == null) {
      // the service is down: try again once it may be back
      retry = Timer(const Duration(seconds: 15), check);
      return;
    }
    if (status.killSwitchFirewall && !await release()) {
      retry = Timer(const Duration(seconds: 15), check);
    }
  }

  unawaited(check());
});
