import 'dart:async';

import 'package:advanced_in_app_review/advanced_in_app_review.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/model/startup_connection.dart';
import 'package:hiddify/features/connection/notifier/local_port_offer.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:sentry/sentry.dart';

part 'connection_notifier.g.dart';

/// Google Play's review prompt, once, after the user has really used a connection: connected for
/// [_reviewAfter] with more than [_reviewMinDownload] downloaded through it. The app keeps its own
/// once-only flag and its own conditions, so none of the package's (installed for days, launched
/// often, ...) holds it back.
const _reviewAfter = Duration(minutes: 5);
const _reviewMinDownload = 5 * 1024 * 1024;
final _storeReview = AdvancedInAppReview()
  ..setMinDaysAfterInstall(0)
  ..setMinLaunchTimes(0)
  ..setMinDaysBeforeRemind(0)
  ..setMinSecondsBeforeShowDialog(0);

@Riverpod(keepAlive: true)
class ConnectionNotifier extends _$ConnectionNotifier with AppLogger {
  ProviderSubscription<AsyncValue<SystemInfo>>? _storeReviewWatch;

  /// Follows the connection's traffic and asks for the review once it has been up for
  /// [_reviewAfter] and downloaded [_reviewMinDownload]. Android only, and only until it was asked.
  void _watchForStoreReview() {
    _stopStoreReviewWatch();
    if (!PlatformUtils.isAndroid || ref.read(Preferences.storeReviewedByUser)) return;
    final connectedAt = DateTime.now();
    var asking = false;
    _storeReviewWatch = ref.listen(statsNotifierProvider, (_, stats) async {
      // the core counts from the start of its service, so this is this connection's download
      final downloaded = stats.value?.downlinkTotal.toInt() ?? 0;
      if (asking || downloaded < _reviewMinDownload || DateTime.now().difference(connectedAt) < _reviewAfter) {
        return;
      }
      asking = true;
      final result = await _storeReview.requestReviewIfEligible();
      switch (result.status) {
        case ReviewRequestStatus.requested:
          await ref.read(Preferences.storeReviewedByUser.notifier).update(true);
          _stopStoreReviewWatch();
        // in the background, or a request still open: a later update tries again
        case ReviewRequestStatus.appNotActive || ReviewRequestStatus.alreadyPending:
          asking = false;
        default:
          loggy.debug("store review not requested: $result");
          _stopStoreReviewWatch();
      }
    });
  }

  void _stopStoreReviewWatch() {
    _storeReviewWatch?.close();
    _storeReviewWatch = null;
  }

  @override
  Stream<ConnectionStatus> build() async* {
    if (PlatformUtils.isIOS) {
      await _connectionRepo.setup().mapLeft((l) {
        loggy.error("error setting up connection repository", l);
      }).run();
    }

    // Riverpod closes what ref.listen opened as the notifier rebuilds or goes
    ref.onDispose(() => _storeReviewWatch = null);
    listenSelf((previous, next) {
      if (previous == next) return;
      _changed?.complete();
      _changed = null;
      if (next case AsyncData(value: Connected())) {
        if (previous case AsyncData(:final value) when !value.isConnected) _watchForStoreReview();
      } else {
        // every new connection starts its minutes and its download from zero
        _stopStoreReviewWatch();
      }
    });

    ref.listen(activeProfileProvider.select((value) => value.asData?.value), (previous, next) async {
      if (previous == null) return;
      final shouldReconnect = next == null || previous.id != next.id;
      if (shouldReconnect) {
        await following(() => reconnect(next));
      }
    });
    // ConfigOptionNotifier follows the settings of a connection that is up; one that changes on the way
    // there may have come too late for the core
    ref.listen(ConfigOptions.singboxConfigOptions, (previous, next) async {
      if (previous == null || previous == next || state.value is! Connecting) return;
      await following(() async => reconnect(await ref.read(activeProfileProvider.future)));
    });
    // Do not watch coreRestartSignal here. A mid-connect client switch (macOS stop-before-start)
    // increments that signal, rebuilds this stream to Disconnected, and leaves SingleCall locked so
    // further taps are ignored with no error. Proxy/stats notifiers already watch the signal.

    yield* _connectionRepo.watchConnectionStatus().doOnData((event) {
      _reported = event;
      // A failed startup attempt is retried (see _restoreWithRetries): the user still wants to be
      // connected, and clearing it here made the first retry give up as if they had disconnected.
      if (event case Disconnected(connectionFailure: final _?) when PlatformUtils.isDesktop && !_restoring) {
        Future.microtask(() => ref.read(Preferences.startedByUser.notifier).update(false));
      }
      // One call for every status buried failures at info, next to the ordinary
      // comings and goings. A failure carries the core's own panic text, which
      // is the last thing that should need hunting for.
      final status = "connection status: ${event.format()}";
      if (event case Disconnected(connectionFailure: final _?)) {
        loggy.error(status);
      } else {
        loggy.info(status);
      }
    });
  }

  /// The last status the core reported; [state] also shows what the app is about to do.
  ConnectionStatus? _reported;

  ConnectionRepository get _connectionRepo => ref.read(connectionRepositoryProvider);

  final _following = <Future<void>>{};

  /// Runs [change], what the connection does to follow a changed setting or active profile.
  Future<void> following(Future<void> Function() change) async {
    final done = change();
    _following.add(done);
    try {
      await done;
    } finally {
      _following.remove(done);
    }
  }

  /// Completes once the connection has followed every change so far. A widget's tap waits for it in
  /// the background: iOS suspends the app when the tap ends, and a reconnect cut there stayed
  /// disconnected.
  Future<void> followed() => Future.wait([for (final change in _following) change.catchError((_) {})]);

  Future<void> mayConnect() async {
    if (state case AsyncData(:final value)) {
      if (value case Disconnected()) await _connect();
    }
  }

  /// Makes the profile [id] the active one and connects with it. A running connection follows the
  /// change by itself (see [build]); a stopped one is started only once [activeProfileProvider] tells of
  /// the change, as the connect reads the profile there and would start the one before.
  Future<void> connectWith(String id) async {
    final profiles = await ref.read(profileRepositoryProvider.future);
    final failure = (await profiles.setAsActive(id).run()).getLeft().toNullable();
    if (failure != null) return _tellNotActivated(id, failure);
    final switched = Completer<Either<ProfileFailure, bool>>();
    void end(Either<ProfileFailure, bool> result) {
      if (!switched.isCompleted) switched.complete(result);
    }

    final watch = ref.listen(activeProfileProvider, (_, next) {
      if (next.value?.id == id) end(right(true));
    }, fireImmediately: true);
    // The database has the change already, so another one there means that the user went on to another
    // profile meanwhile, or deleted this one. The provider alone does not tell: it skips what changed back
    // before it looked, and this waited forever (#3211)
    final saved = profiles.watchActiveProfile().listen(
      (active) => active.match((failure) => end(left(failure)), (active) {
        if (active?.id != id) end(right(false));
      }),
    );
    final result = await switched.future;
    watch.close();
    await saved.cancel();
    if (result.getLeft().toNullable() case final failure?) return _tellNotActivated(id, failure);
    if (!result.getOrElse((_) => false)) return;
    if (state case AsyncError() || AsyncData(value: Disconnected())) await toggleConnection();
  }

  Future<void> _tellNotActivated(String id, ProfileFailure failure) {
    loggy.warning("could not make [$id] the active profile", failure);
    return ref
        .read(dialogNotifierProvider.notifier)
        .showCustomAlertFromErr(failure.present(ref.read(translationsProvider).requireValue));
  }

  /// Restores the tunnel on desktop start when the user had it running before quitting,
  /// so a session started manually survives a reboot or an autostart login.
  Future<void> restoreConnectionOnStartup() async {
    final startedByUser = ref.read(Preferences.startedByUser);
    final activeProfile = await ref.read(activeProfileProvider.future);
    // macOS can restore a running system VPN during core setup. Reconnecting
    // it here would unnecessarily stop and restart that tunnel.
    final coreStatus = ref.read(hiddifyCoreServiceProvider).currentState;
    final shouldRestore = shouldRestoreConnectionOnStartup(
      isDesktop: PlatformUtils.isDesktop,
      startedByUser: startedByUser,
      hasActiveProfile: activeProfile != null,
      isAlreadyRunning:
          coreStatus is CoreStarted ||
          coreStatus is CoreWaiting ||
          coreStatus is CoreNoAvailableProxies ||
          coreStatus is CoreStarting,
    );
    if (!shouldRestore) {
      loggy.debug("no previous connection to restore");
      return;
    }
    loggy.info("restoring previous connection on startup");
    await ref.read(Preferences.startedByUser.notifier).update(true);
    // Not awaited: the retries can take longer than bootstrap should wait.
    unawaited(_restoreWithRetries());
  }

  /// Tries the startup connect up to [startupConnectAttempts] times. Only the last failure
  /// is shown, with the window brought up first: an autostart launch runs in the tray, where
  /// the error dialog would go unseen. A user disconnect or a tunnel already up ends the retries.
  Future<void> _restoreWithRetries() async {
    _restoring = true;
    try {
      await _tryRestore();
    } finally {
      _restoring = false;
    }
  }

  /// Set while the startup connect is being retried.
  bool _restoring = false;

  Future<void> _tryRestore() async {
    for (var attempt = 1; attempt <= startupConnectAttempts; attempt++) {
      if (attempt > 1) {
        await Future<void>.delayed(startupConnectRetryDelay(attempt));
        if (!ref.read(Preferences.startedByUser)) {
          loggy.info("startup connect: user stopped it, not retrying");
          return;
        }
        if (state.value case final value? when value is! Disconnected) {
          loggy.info("startup connect: status is ${value.runtimeType}, not retrying");
          return;
        }
        loggy.info("startup connect: attempt $attempt of $startupConnectAttempts");
      }
      final isLast = attempt == startupConnectAttempts;
      final failure = await _connect(reportFailure: isLast, showWindowOnFailure: isLast);
      if (failure == null) return;
      if (!isLast) loggy.warning("startup connect attempt $attempt failed, retrying", failure);
    }
  }

  Future<void> toggleConnection() async {
    final haptic = ref.read(hapticServiceProvider.notifier);
    if (state case AsyncError()) {
      await haptic.lightImpact();
      await _connect();
    } else if (state case AsyncData(:final value)) {
      switch (value) {
        case Disconnected():
          await haptic.lightImpact();
          await ref.read(Preferences.startedByUser.notifier).update(true);
          await _connect();
        // the core cancels a start or a hot reload that a stop comes after, so a stop is always
        // allowed, however early
        case Connected() || Waiting() || NoAvailableProxies() || Connecting() || HotReloading():
          await haptic.mediumImpact();
          await ref.read(Preferences.startedByUser.notifier).update(false);
          await _disconnect();
        default:
          loggy.warning("switching status, debounce");
      }
    }
  }

  /// Numbers the wishes for another profile or setting: only the newest counts.
  int _wishes = 0;

  /// A replaced wish asked for a restart (see [reconnect]): the one that replaced it makes it.
  bool _restartWished = false;

  /// The connect or reconnect that a wish waited for failed, and said nothing: the wish connects.
  bool _failedForWish = false;

  /// Makes the connection run [profile] with the settings as they are now.
  ///
  /// One connect or reconnect runs at a time. A change that comes during one waits for its end, and
  /// for a connection on its way to be up; when several wait, only the newest is made. A disconnect
  /// waits for nothing and ends them all.
  ///
  /// [restart] restarts the core even when the profile builds the config it already runs: a hot reload
  /// changes nothing then, and an OpenVPN client its server refused for good stays as it is.
  Future<void> reconnect(ProfileEntity? profile, {bool restart = false}) async {
    if (!_isUpOrConnecting) return;
    if (profile == null) {
      loggy.info("no active profile, disconnecting");
      return _disconnect();
    }
    final wish = ++_wishes;
    final epoch = _connectEpoch;
    _restartWished |= restart;
    while (_singleStart.isRunning || state.value is Connecting) {
      await Future.any([if (_singleStart.isRunning) _singleStart.ended, _stateChange()]);
      if (wish != _wishes || epoch != _connectEpoch) return loggy.debug("reconnect replaced by a newer wish");
    }
    if (_failedForWish) {
      _failedForWish = false;
      _restartWished = false;
      loggy.info("the connect before failed, connecting with the newer profile or settings");
      await ref.read(Preferences.startedByUser.notifier).update(true);
      if (epoch != _connectEpoch) return ref.read(Preferences.startedByUser.notifier).update(false);
      await _connect();
      return;
    }
    if (!(state.value?.isRunning ?? false)) {
      _restartWished = false;
      return;
    }
    final restarts = _restartWished;
    _restartWished = false;
    final portOffer = ref.read(localPortOfferProvider);
    final failure = await _singleStart.run(
      () => _reconnect(profile, epoch, wish, restart: restarts),
      onIgnored: null,
    );
    if (failure == null) return;
    if (failure is LocalPortUnavailable) {
      await _offerPort(failure, epoch, portOffer);
      return;
    }
    await ref
        .read(dialogNotifierProvider.notifier)
        .showCustomAlertFromErr(failure.present(ref.read(translationsProvider).requireValue));
  }

  bool get _isUpOrConnecting =>
      _singleStart.isRunning || (state.hasValue && !state.hasError && (state.value!.isRunning || state.value is Connecting));

  Completer<void>? _changed;

  /// Completes with the next change of [state].
  Future<void> _stateChange() => (_changed ??= Completer<void>()).future;

  /// Returns the failure to show; null when it worked, or something newer took its place.
  Future<ConnectionFailure?> _reconnect(ProfileEntity profile, int epoch, int wish, {required bool restart}) async {
    loggy.info("active profile or settings changed, reconnecting");
    await ref.read(Preferences.startedByUser.notifier).update(true);
    if (epoch != _connectEpoch) {
      // the user disconnected meanwhile, which that has just overwritten
      await ref.read(Preferences.startedByUser.notifier).update(false);
      return null;
    }
    final disableMemoryLimit = ref.read(Preferences.disableMemoryLimit);
    final result = await _connectionRepo.reconnect(profile, disableMemoryLimit, restart: restart).run();
    final err = result.getLeft().toNullable();
    if (err == null) return null;
    // the status that came with the failure is on its way through the stream
    await Future<void>.delayed(Duration.zero);
    // the user disconnected meanwhile: that this did not connect is what they asked for
    if (epoch != _connectEpoch) {
      loggy.info("reconnect superseded, ignoring its failure", err);
      return null;
    }
    loggy.warning("error reconnecting", err);
    // what the core says, not the failure: one that came before the core was asked (terms not
    // agreed, a bad option) leaves the connection up, to be used, changed and disconnected
    final up = _reported?.isRunning ?? false;
    state = AsyncData(up ? _reported! : Disconnected(err));
    if (wish == _wishes) return err;
    _failedForWish = !up;
    return null;
  }

  Future<void> abortConnection() async {
    // a reconnect that failed may have left the connection before it running
    if (state.hasError) return _disconnect();
    if (state case AsyncData(:final value)) {
      switch (value) {
        case Connected() || Waiting() || NoAvailableProxies() || Connecting() || HotReloading():
          loggy.debug("aborting connection");
          return _disconnect();
        default:
      }
    }
    // Not connected, but maybe since the core failed: the kill switch's firewall stayed then, and with the app
    // or the profile gone nothing would tell the user why the computer is offline.
    await _connectionRepo.releaseKillSwitch();
  }

  /// The connect or reconnect under way: one at a time.
  final _singleStart = SingleCall();

  /// Bumped on disconnect / stuck-retry so a superseded in-flight connect or reconnect cannot overwrite UI.
  int _connectEpoch = 0;

  /// Returns the failure when this call's connect failed, null otherwise. With [reportFailure]
  /// off, a failure shows no dialog and keeps the user's intent to connect, so a retry can follow.
  /// [showWindowOnFailure] brings the window to the front before the error dialog.
  Future<ConnectionFailure?> _connect({bool reportFailure = true, bool showWindowOnFailure = false}) async {
    // UI can show Disconnected while a native start is still blocked on the macOS
    // serial queue. Stacking another start made that worse; cancel once, then retry.
    if (_singleStart.isRunning && (state.value is Disconnected || _singleStart.isStale)) {
      loggy.warning("connect was blocked by a stuck in-flight start; cancelling then retrying");
      _connectEpoch++;
      _singleStart.reset();
      await _connectionRepo.disconnect(byUser: false).mapLeft((err) {
        loggy.debug("cancel-before-retry disconnect: $err");
      }).run();
    }

    final epoch = _connectEpoch;
    ConnectionFailure? failure;
    final ignored = await _singleStart.run(() async {
      failure = await _connectThrottled(epoch, reportFailure: reportFailure, showWindowOnFailure: showWindowOnFailure);
      return false;
    }, onIgnored: true);
    if (ignored) {
      loggy.debug("connect called while another connect is still running, ignoring");
    }
    return failure;
  }

  /// Offers another port in place of the one that failed the connect or reconnect of [epoch], and
  /// connects again when the user takes it. False when the port stays.
  Future<bool> _offerPort(LocalPortUnavailable failure, int epoch, LocalPortOffer offer) async {
    final port = await offer.ask(failure);
    if (port == null) return false;
    // while a connect runs, another one is ignored. The connect that failed does not wait for this
    await _singleStart.ended;
    await offer.move(failure.port, port);
    // not after a disconnect made behind the dialog; and a connection that is up follows the changed
    // setting by itself
    if (epoch == _connectEpoch && state.value is Disconnected) await _connect();
    return true;
  }

  Future<ConnectionFailure?> _connectThrottled(
    int epoch, {
    required bool reportFailure,
    bool showWindowOnFailure = false,
  }) async {
    final activeProfile = await ref.read(activeProfileProvider.future);
    if (activeProfile == null) {
      loggy.info("no active profile, not connecting");
      return null;
    }
    if (epoch != _connectEpoch) return null;
    _failedForWish = false;
    _restartWished = false;
    final wish = _wishes;
    // Read before connecting: a failed start sends the core restart signal, which marks this
    // notifier out of date until the next frame, and debug builds refuse any ref call until then.
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    final t = ref.read(translationsProvider).requireValue;
    final startedByUser = ref.read(Preferences.startedByUser.notifier);
    final portOffer = ref.read(localPortOfferProvider);
    final window = showWindowOnFailure ? ref.read(windowNotifierProvider.notifier) : null;
    final paths = ref.read(profilePathResolverProvider);
    final profiles = ref.read(profileRepositoryProvider.future);
    final disableMemoryLimit = ref.read(Preferences.disableMemoryLimit);
    // The core reports Starting only once the config is built, about a second
    // later; the app is connecting from here on.
    state = const AsyncData(Connecting());
    ConnectionFailure? failure;
    final connect = _ensureConfig(
      activeProfile,
      paths,
      profiles,
      t,
    ).flatMap((_) => _connectionRepo.connect(activeProfile, disableMemoryLimit));
    await connect.mapLeft((ConnectionFailure err) async {
      if (epoch != _connectEpoch) return;
      if (wish != _wishes) {
        // the user went on to another profile or setting, which connects now
        loggy.info("error connecting, a newer wish follows", err);
        _failedForWish = true;
        state = AsyncData(Disconnected(err));
        return;
      }
      failure = err;
      if (!reportFailure) {
        loggy.warning("error connecting, will retry", err);
        state = const AsyncData(Disconnected());
        return;
      }
      loggy.warning("error connecting", err);
      // Prefer Disconnected(failure) over AsyncError so the button shows failed + details,
      // and a late bare Disconnected from the status stream is less likely to erase it.
      state = AsyncData(Disconnected(err));
      if (window != null) {
        await window.show().catchError((Object e) => loggy.warning("could not show the window", e));
      }
      if (err is LocalPortUnavailable) {
        // connects again with the other port, so the user's intent to connect stays
        if (await _offerPort(err, epoch, portOffer)) return;
      } else {
        await dialogs.showCustomAlertFromErr(err.present(t));
      }
      loggy.warning(err);
      if (err.toString().contains("panic")) {
        await Sentry.captureException(Exception(err.toString()));
      }
      await startedByUser.update(false);
    }).run();
    return failure;
  }

  /// The profile's config, downloaded again when it is gone and the profile is remote. iOS deleted
  /// the configs with Library/Caches, where they were kept, and the core then failed to open the
  /// file while the app stayed connecting (#2548); a local profile has no other copy, so it fails
  /// with a message that says so. A failed download is shown with its reason (#2811).
  TaskEither<ConnectionFailure, Unit> _ensureConfig(
    ProfileEntity profile,
    ProfilePathResolver paths,
    Future<ProfileRepository> profiles,
    Translations t,
  ) => TaskEither(() async {
    final file = paths.file(profile.id);
    if (await file.exists()) return right(unit);
    loggy.warning("the config of profile [${profile.id}] is missing");
    if (profile is! RemoteProfileEntity) return left(ConnectionFailure.missingConfig(t));
    final updated = await (await profiles).upsertRemote(profile.url, profileId: profile.id).run();
    if (updated.isRight() && await file.exists()) return right(unit);
    final reason = updated.getLeft().toNullable();
    loggy.warning("could not download the missing config again", reason);
    return left(ConnectionFailure.missingConfig(t, reason));
  });

  Future<void> _disconnect() async {
    // Free a stuck connect lock so the next tap can start again.
    _connectEpoch++;
    _singleStart.reset();
    // the next connect starts the core anew
    _restartWished = false;
    // The core often goes Started → Stopped with no Stopping in between, and the
    // button would hold green "connected" until then. Mirror connect: show
    // disconnecting from the tap.
    state = const AsyncData(Disconnecting());
    await _connectionRepo.disconnect().mapLeft((err) {
      loggy.warning("error disconnecting", err);
      ref
          .read(dialogNotifierProvider.notifier)
          .showCustomAlertFromErr(err.present(ref.read(translationsProvider).requireValue));
      state = AsyncError(err, StackTrace.current);
    }).run();
  }
}

@Riverpod(keepAlive: true)
bool serviceRunning(Ref ref) {
  // ref.watch(coreRestartSignalProvider);
  return ref.watch(connectionNotifierProvider).value?.isRunning ?? false;
}

class SingleCall {
  bool _running = false;
  DateTime? _started;
  int _generation = 0;

  bool get isRunning => _running;

  Completer<void> _ended = Completer<void>()..complete();

  /// Completes once no task runs: the current one has ended, or a [reset] gave it up.
  Future<void> get ended => _ended.future;

  bool get isStale =>
      _running && _started != null && DateTime.now().difference(_started!) > const Duration(seconds: 25);

  void reset() {
    _generation++;
    _release();
  }

  void _release() {
    _running = false;
    _started = null;
    if (!_ended.isCompleted) _ended.complete();
  }

  Future<T> run<T>(Future<T> Function() task, {required T onIgnored}) async {
    if (_running) return onIgnored;

    final generation = _generation;
    _running = true;
    _started = DateTime.now();
    _ended = Completer<void>();
    try {
      return await task();
    } finally {
      // A reset can let another task start before this one completes.
      // Only the task that still owns the gate may release it.
      if (generation == _generation) _release();
    }
  }
}

/// Whether the core is hot reloading; only the connection button shows it.
