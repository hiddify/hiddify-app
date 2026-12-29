import 'dart:async';
import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_run.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:meta/meta.dart';
import 'package:neat_periodic_task/neat_periodic_task.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'profiles_update_notifier.g.dart';

typedef ProfileUpdateStatus = ({String name, bool success});

/// A profile's first and last failed update since it last worked.
typedef UpdateFailures = ({DateTime first, DateTime last});

@Riverpod(keepAlive: true)
class ForegroundProfilesUpdateNotifier extends _$ForegroundProfilesUpdateNotifier with AppLogger {
  static const prefKey = "profiles_update_check";
  static const interval = Duration(minutes: 15);

  /// The [UpdateFailures] of each failing profile, by id: until an update succeeds.
  static const failingKey = "profiles_update_failures";

  /// What [failingKey] replaced: when each failing profile's update fell due, not when it first
  /// failed. After one failure of a subscription not updated for days it said "failing for days".
  static const _oldFailingKey = "profiles_update_failing_since";

  /// A profile whose updates failed this long is no longer updated on its own; a manual update
  /// still runs, and one that succeeds starts over.
  static const giveUpAfter = Duration(days: 3);

  @override
  Stream<ProfileUpdateStatus?> build() {
    var cycleCount = 0;
    _scheduler = NeatPeriodicTaskScheduler(
      name: 'profiles update worker',
      interval: interval,
      timeout: const Duration(minutes: 5),
      task: () async {
        loggy.debug("cycle [${cycleCount++}]");
        await _exclusive(updateProfiles);
      },
    );

    ref.onDispose(() async {
      await _scheduler?.stop();
      _scheduler = null;
    });

    if (ref.watch(Preferences.introCompleted)) {
      loggy.debug("intro done, starting");
      _scheduler?.start();
    } else {
      loggy.debug("intro in process, skipping");
    }
    return const Stream.empty();
  }

  NeatPeriodicTaskScheduler? _scheduler;

  /// The end of the last run queued: one run at a time, as they share one native core.
  Future<void> _last = Future.value();

  Future<void> _exclusive(Future<void> Function() run) {
    final next = _last.catchError((Object _) {}).then((_) => run());
    _last = next;
    return next;
  }

  /// Updates every subscription now, with its progress in [profilesUpdateRunProvider]. A run that
  /// is already on its way is not started again. It runs after a periodic run that is under way,
  /// rather than being dropped as the scheduler's own trigger would.
  Future<void> trigger() async {
    final run = ref.read(profilesUpdateRunProvider.notifier);
    if (run.isRunning) return;
    loggy.debug("triggering update");
    run.begin();
    try {
      await _exclusive(() => updateProfiles(force: true));
    } catch (e, st) {
      loggy.error("manual update failed", e, st);
    }
  }

  /// Whether a profile failing since [since], and still at [now], is no longer updated on its own.
  static bool gaveUp(DateTime? since, DateTime now) => since != null && now.difference(since) >= giveUpAfter;

  /// The failures to keep after a run at [now] in which the profiles [updated] succeeded and [failed]
  /// did not. A run of a device that is not [online] counts for nothing: it says nothing about a subscription.
  @visibleForTesting
  static Map<String, UpdateFailures> failuresAfter(
    Map<String, UpdateFailures> before, {
    required Set<String> updated,
    required Set<String> failed,
    required DateTime now,
    required bool online,
  }) => {
    for (final MapEntry(:key, :value) in before.entries)
      if (!updated.contains(key)) key: value,
    for (final id in failed)
      if (online) id: (first: before[id]?.first ?? now, last: now),
  };

  /// The failures the last update run saved, by profile id.
  @visibleForTesting
  static Map<String, UpdateFailures> readFailures(SharedPreferences prefs) {
    final raw = prefs.getString(failingKey);
    if (raw == null) return {};
    try {
      return {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map).cast<String, List<dynamic>>().entries)
          if (value case [final String first, final String last])
            key: (first: DateTime.parse(first), last: DateTime.parse(last)),
      };
    } catch (_) {
      return {};
    }
  }

  /// Since when the profiles that are no longer updated on their own fail, by id.
  static Map<String, DateTime> readFailingSince(SharedPreferences prefs) => {
    for (final MapEntry(:key, :value) in readFailures(prefs).entries)
      if (gaveUp(value.first, value.last)) key: value.first,
  };

  /// Pages that answer 204 (no content) to everyone, over https: a network's sign-in page or filter can not.
  static const _onlineChecks = ['https://cp.cloudflare.com/generate_204', 'https://www.gstatic.com/generate_204'];

  Future<bool> _isOnline() async {
    for (final url in _onlineChecks) {
      try {
        final answer = await ref
            .read(hiddifyCoreServiceProvider)
            .fetchUrl(url, userAgent: 'Mozilla/5.0', timeout: const Duration(seconds: 10));
        if (answer.statusCode == 204) return true;
      } catch (e) {
        loggy.debug('not online by $url: $e');
      }
    }
    return false;
  }

  Future<void> _saveFailures(Map<String, UpdateFailures> failures) async {
    final prefs = ref.read(sharedPreferencesProvider).requireValue;
    await prefs.setString(
      failingKey,
      jsonEncode({
        for (final MapEntry(:key, :value) in failures.entries)
          key: [value.first.toIso8601String(), value.last.toIso8601String()],
      }),
    );
    await prefs.remove(_oldFailingKey);
  }

  /// A [force]d run updates every subscription, even one that gave up, and reports each step in
  /// [profilesUpdateRunProvider]; the periodic run is silent.
  @visibleForTesting
  Future<void> updateProfiles({bool force = false}) async {
    final run = force ? ref.read(profilesUpdateRunProvider.notifier) : null;
    try {
      final previousRun = DateTime.tryParse(ref.read(sharedPreferencesProvider).requireValue.getString(prefKey) ?? "");

      if (!force && previousRun != null && previousRun.add(interval) > DateTime.now()) {
        loggy.debug("too soon! previous run: [$previousRun]");
        return;
      }
      loggy.debug("${force ? "[FORCED] " : ""}running, previous run: [$previousRun]");

      final profiles = await ref
          .read(profileRepositoryProvider)
          .requireValue
          .watchAll()
          .map(
            (event) => event.getOrElse((f) {
              loggy.error("error getting profiles", f);
              throw f;
            }),
          )
          .first;
      final remoteProfiles = profiles.whereType<RemoteProfileEntity>().toList();

      final failures = readFailures(ref.read(sharedPreferencesProvider).requireValue);
      // a profile updated since it began to fail works again (a manual update, say)
      failures.removeWhere(
        (id, failure) =>
            remoteProfiles.none((p) => p.id == id) ||
            remoteProfiles.any((p) => p.id == id && p.lastUpdate.isAfter(failure.first)),
      );
      final toUpdate = remoteProfiles.where((profile) {
        // from the first failure to the last one, not to now: one failure before the app was closed
        // for days is no reason to stop
        if (failures[profile.id] case final failure? when !force && gaveUp(failure.first, failure.last)) {
          loggy.debug("skipping profile [${profile.id}] update: failing since [${failure.first}]");
          return false;
        }
        final updateInterval = profile.options?.updateInterval;
        final shouldUpdate =
            force || updateInterval != null && updateInterval <= DateTime.now().difference(profile.lastUpdate);
        if (!shouldUpdate) {
          loggy.debug(
            "skipping profile [${profile.id}] update. last successful update: [${profile.lastUpdate}] - interval: [${profile.options?.updateInterval}]",
          );
        }
        return shouldUpdate;
      }).toList();
      run?.plan(toUpdate, localCount: profiles.length - remoteProfiles.length);

      // Sequential on purpose: validation and the active-profile reconnect share
      // one native core that is not safe to call concurrently (it can hang).
      final updated = <String>{};
      final errors = <String, Object>{};
      var online = false;
      for (final profile in toUpdate) {
        run?.step(profile.id, ProfileUpdateStep.updating);
        final updater = ref.read(updateProfileNotifierProvider(profile.id).notifier);
        await updater.updateProfile(profile, isBulk: true);
        if (ref.read(updateProfileNotifierProvider(profile.id)) case AsyncError(:final error)) {
          errors[profile.id] = error;
          online |= ProfileFailure.isAnswer(profile.url, error);
          run?.step(profile.id, ProfileUpdateStep.failed, error: error);
        } else {
          updated.add(profile.id);
          online = true;
          run?.step(profile.id, ProfileUpdateStep.updated);
        }
      }
      // the only subscription, or every one, failed without an answer: a dead server, or a device that is offline
      if (!online && errors.isNotEmpty) online = await _isOnline();
      final kept = failuresAfter(
        failures,
        updated: updated,
        failed: errors.keys.toSet(),
        online: online,
        now: DateTime.now(),
      );
      await _saveFailures(kept);
      // only now is it known whether this run's failures count; without one, none is offered for deleting
      if (online) {
        for (final MapEntry(key: id, value: error) in errors.entries) {
          run?.step(id, ProfileUpdateStep.failed, error: error, failingSince: kept[id]?.first);
        }
      }
    } finally {
      run?.finish();
      await ref.read(sharedPreferencesProvider).requireValue.setString(prefKey, DateTime.now().toIso8601String());
    }
  }
}
