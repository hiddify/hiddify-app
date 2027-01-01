import 'dart:async';

import 'package:fpdart/fpdart.dart' show unit;
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/utils/throttler.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/widget/upload_speed.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

import 'package:hiddify/utils/utils.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';

part 'active_proxy_notifier.g.dart';

/// The core's main proxy list: each group with only the item it selected, and the active chain
/// hop. The active proxy and the home proxy card share this one stream.
@Riverpod(keepAlive: true)
class MainOutboundsNotifier extends _$MainOutboundsNotifier with AppLogger {
  @override
  Stream<OutboundGroupList> build() {
    // ref.disposeDelay(const Duration(seconds: 20));
    final serviceRunning = ref.watch(serviceRunningProvider);
    // The core is set up again when the app comes back from the background, on
    // a new gRPC channel. The stream below lives on the old one, so it has to be
    // opened again; serviceRunning stays true throughout and would not do it.
    ref.watch(coreRestartSignalProvider);
    if (serviceRunning != _lastServiceRunning) {
      _lastServiceRunning = serviceRunning;
      _wasConnectionValid = false;
      _picksApplied = false;
      _resubscribeDelay = _minResubscribeDelay;
    }
    if (!serviceRunning) {
      // Emit an empty list, so the active proxy becomes an empty outbound (delay 0) and
      // disconnect clears the last ping. Stream.error alone kept the previous AsyncData via
      // copyWithPrevious, so the tray/dock stayed green and the UI still showed the old ms value.
      return Stream.value(OutboundGroupList());
    }
    Timer? resubscribe;
    ref.onDispose(() => resubscribe?.cancel());
    var received = 0;
    return _proxyRepo
        .watchActiveProxies()
        // A failed stream used to become an empty outbound with no delay, which the
        // connection button shows as a yellow "connecting" that never clears. The
        // tunnel itself is fine, so the last known outbound stays and the stream is
        // opened again below.
        .where((event) => event.isRight())
        .map((event) => event.getOrElse((l) => OutboundGroupList()))
        .doOnData((list) {
          // The first event is the core service's cached list, sent even when
          // the call fails; only a later one shows the stream really works.
          if (++received > 1) _resubscribeDelay = _minResubscribeDelay;
          _handleConnectionHaptic(_activeOf(list, ref.read(activeChainProvider).status).urlTestDelay);
          // known now, not once its turn comes: by then the list may be of the connection before
          final first = !_picksApplied && list.items.isNotEmpty;
          if (first) _picksApplied = true;
          unawaited(_inPickOrder(() => _applyPicks(list, first: first)));
        })
        .doOnDone(() {
          // gRPC ends the stream when its connection drops, e.g. once iOS suspends
          // the app or the Mac sleeps. Nothing else would ever open it again.
          // While it keeps failing the wait doubles, so a core that stays
          // unreachable is not retried, and logged as an error, every 2 seconds.
          loggy.debug("active proxy stream ended, resubscribing in $_resubscribeDelay");
          resubscribe = Timer(_resubscribeDelay, ref.invalidateSelf);
          final doubled = _resubscribeDelay * 2;
          _resubscribeDelay = doubled < _maxResubscribeDelay ? doubled : _maxResubscribeDelay;
        });
  }

  ProxyRepository get _proxyRepo => ref.read(proxyRepositoryProvider);

  /// Sets the auto mode and moves the main group to the mode's group, now if the core runs, else
  /// once it does: the core keeps the main group's last pick (the lowest group, the balance group or
  /// a server) over the mode, across restarts too, so the mode alone would change nothing for a
  /// user who once picked.
  Future<void> chooseAutoMode(DefaultProxy mode) async {
    await ref.read(Preferences.autoModeSelectPending.notifier).update(true);
    await ref.read(ConfigOptions.defaultProxy.notifier).update(mode);
    await _inPickOrder(() async {
      if (state.value case final list?) await _applyPendingAutoMode(list);
    });
  }

  Future<void> _lastPicks = Future.value();

  /// Runs [apply] after the ones before it. Two at once both saw the auto mode waiting and sent it twice, and one
  /// saved the picks over the other's (#3211).
  Future<void> _inPickOrder(Future<void> Function() apply) => _lastPicks = _lastPicks.then((_) async {
    try {
      await apply();
    } catch (e, st) {
      loggy.warning("could not move the groups to the user's picks", e, st);
    }
  });

  /// Whether this connection's core was given the user's picks ([Preferences.selectedProxies]).
  bool _picksApplied = false;

  /// Moves the groups of a new connection to the user's last picks. On the desktop the VPN service
  /// and the proxy engine are separate cores with their own cache files, so a pick made in one
  /// service mode was unknown to the core of another (#3078). Once per connection: later the core's
  /// own selection is the newest.
  Future<void> _applyPicks(OutboundGroupList list, {required bool first}) async {
    // an auto mode chosen while disconnected is newer than the main group's last pick
    final autoMode = ref.read(Preferences.autoModeSelectPending);
    await _applyPendingAutoMode(list);
    if (!first || !PlatformUtils.isDesktop) return;
    final picks = ref.read(Preferences.selectedProxies);
    for (final group in list.items.skip(autoMode ? 1 : 0)) {
      final pick = picks[group.tag];
      if (!group.selectable || pick == null || pick == group.selected) continue;
      await _proxyRepo.selectProxy(group.tag, pick).getOrElse((err) {
        // another profile may not have that proxy: the core's own selection stays
        loggy.info("group ${group.tag} not moved to its last pick", err);
        return unit;
      }).run();
    }
  }

  Future<void> _applyPendingAutoMode(OutboundGroupList list) async {
    if (!ref.read(Preferences.autoModeSelectPending)) return;
    final main = list.items.firstOrNull;
    if (main == null || main.tag.isEmpty) return;
    await ref.read(Preferences.autoModeSelectPending.notifier).update(false);
    final target = ref.read(ConfigOptions.defaultProxy).usesBalanceGroup ? balanceGroupTag : lowestGroupTag;
    // the pick from now on, also when this core is already there and nothing is sent
    await ref.read(Preferences.selectedProxies.notifier).update({
      ...ref.read(Preferences.selectedProxies),
      main.tag: target,
    });
    if (main.selected == target) return;
    await _proxyRepo.selectProxy(main.tag, target).getOrElse((err) {
      // a profile of one server has neither group: there is nothing to pick
      loggy.info("auto mode: main group not moved to $target", err);
      return unit;
    }).run();
  }

  /// Whether the tunnel currently has a valid ping. Tracked so haptics fire only
  /// on real transitions (connect / timeout / recover), not on every ping update.
  bool _wasConnectionValid = false;
  bool? _lastServiceRunning;

  static const _minResubscribeDelay = Duration(seconds: 2);
  static const _maxResubscribeDelay = Duration(seconds: 30);
  Duration _resubscribeDelay = _minResubscribeDelay;

  void _handleConnectionHaptic(int urlTestDelay) {
    final isValid = ConnectionConst.isValidDelay(urlTestDelay);
    if (isValid == _wasConnectionValid) return;
    _wasConnectionValid = isValid;
    final haptic = ref.read(hapticServiceProvider.notifier);
    if (isValid) {
      // connected successfully, or recovered after a timeout
      haptic.heavyImpact();
    } else {
      // still connected but the ping timed out → medium then heavy
      haptic.mediumImpact();
      Future.delayed(const Duration(milliseconds: 150), haptic.heavyImpact);
    }
  }
}

/// The outbound the traffic leaves through, whose ping tells whether the whole path works: with
/// extra security the hop (it dials through the user's pick), else the pick, the main group's only item.
OutboundInfo _activeOf(OutboundGroupList list, ChainStatus chain) => chain.isExtraSecurity() && list.hasChainHop()
    ? list.chainHop
    : list.items.firstOrNull?.items.firstOrNull ?? OutboundInfo();

@Riverpod(keepAlive: true)
class ActiveProxyNotifier extends _$ActiveProxyNotifier with AppLogger {
  // Follows the shared list state for state, loading and error alike, so readers see what
  // they saw when this notifier owned the stream.
  @override
  AsyncValue<OutboundInfo> build() {
    final chain = ref.watch(activeChainProvider).status;
    return ref.watch(mainOutboundsNotifierProvider).whenData((list) => _activeOf(list, chain));
  }

  final _urlTestThrottler = Throttler(const Duration(seconds: 1));

  Future<void> urlTest(String? groupTag_) async {
    final groupTag = groupTag_ ?? "";
    _urlTestThrottler(() async {
      if (state case AsyncData()) {
        await ref.read(hapticServiceProvider.notifier).lightImpact();
        // The throttler runs this without awaiting it: a rethrown failure reached only the zone,
        // which logged it as an uncaught error, and the tap seemed ignored (#2838).
        await ref.read(proxyRepositoryProvider).urlTest(groupTag).getOrElse((err) {
          loggy.warning("error testing group", err);
          final t = ref.read(translationsProvider).requireValue;
          ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.testFailed);
          return unit;
        }).run();
      }
    });
  }

  /// Tests the upload speed of what the traffic leaves through, as its ping does.
  Future<void> uploadTest() async {
    final bytes = uploadTestBytes(ref);
    await ref.read(hapticServiceProvider.notifier).lightImpact();
    await ref.read(proxyRepositoryProvider).uploadTest("", bytes).getOrElse((err) {
      loggy.warning("error testing upload", err);
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.upload.failed);
      return unit;
    }).run();
  }

  /// Tests the download speed of what the traffic leaves through.
  Future<void> downloadTest() async {
    final bytes = uploadTestBytes(ref);
    await ref.read(hapticServiceProvider.notifier).lightImpact();
    await ref.read(proxyRepositoryProvider).downloadTest("", bytes).getOrElse((err) {
      loggy.warning("error testing download", err);
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.upload.failed);
      return unit;
    }).run();
  }

  /// Hands [mainGroup]'s choice to the lowest-delay group.
  Future<void> switchToLowest(String mainGroup) async {
    await ref.read(hapticServiceProvider.notifier).lightImpact();
    await ref.read(proxyRepositoryProvider).selectProxy(mainGroup, lowestGroupTag).map((_) => true).getOrElse((err) {
      loggy.warning("error switching to lowest", err);
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.pages.proxies.switchFailed);
      return false;
    }).run();
  }
}

/// What the home proxy card shows; null until the core has sent a message.
@Riverpod(keepAlive: true)
class ActiveProxyCard extends _$ActiveProxyCard {
  /// The chain and mode whose hop is connecting, and since when.
  ({String hop, DateTime since})? _connecting;

  @visibleForTesting
  DateTime now() => DateTime.now();

  @override
  ActiveProxyCardData? build() {
    final list = ref.watch(mainOutboundsNotifierProvider).value;
    if (list == null) return null;
    final chain = ref.watch(activeChainProvider);
    final card = ActiveProxyCardData.from(
      list,
      chain: chain.status,
      hopMode: chain.hopMode,
    );
    if (card == null || card.hopStatus != StepStatus.connecting) {
      _connecting = null;
      return card;
    }
    // Another chain or mode is another hop: its wait starts over.
    final hop = '${chain.status.name}/${card.hopMode.name}';
    if (_connecting?.hop != hop) _connecting = (hop: hop, since: now());
    final waited = now().difference(_connecting!.since);
    // build again when the hop turns slow, then failed
    final next = [
      ActiveProxyCardData.hopSlowAfter,
      ActiveProxyCardData.hopFailAfter,
    ].where((d) => d > waited).firstOrNull;
    if (next != null) {
      final timer = Timer(next - waited, ref.invalidateSelf);
      ref.onDispose(timer.cancel);
    }
    return card.hopWaited(waited);
  }
}

/// Each step of the path the traffic takes; null while the core is not running or has not sent
/// its list yet.
@Riverpod(keepAlive: true)
ConnectionHealth? connectionHealth(Ref ref) {
  final status = ref.watch(connectionNotifierProvider).value;
  if (status == null || !status.isRunning) return null;
  final list = ref.watch(mainOutboundsNotifierProvider).value;
  if (list == null) return null;
  return ConnectionHealth.from(status, list, ref.watch(activeChainProvider).status);
}
