import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_notifier.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profiles_notifier.g.dart';

@riverpod
class ProfilesSortNotifier extends _$ProfilesSortNotifier with AppLogger {
  @override
  ({ProfilesSort by, SortMode mode}) build() => ref.watch(Preferences.profilesSort);

  void changeSort(ProfilesSort sortBy) {
    ref.read(Preferences.profilesSort.notifier).update((
      by: sortBy,
      mode: switch (sortBy) {
        ProfilesSort.name => SortMode.ascending, // A → Z
        ProfilesSort.lastUpdate => SortMode.descending, // newest first
        ProfilesSort.expiry => SortMode.ascending, // soonest first
        ProfilesSort.trafficUsed => SortMode.descending, // most used first
        ProfilesSort.trafficRemaining => SortMode.ascending, // least left first
        ProfilesSort.manual => SortMode.ascending,
      },
    ));
  }

  void toggleMode() {
    final current = ref.read(Preferences.profilesSort);
    // the manual order has no direction to flip
    if (current.by == ProfilesSort.manual) return;
    ref.read(Preferences.profilesSort.notifier).update((
      by: current.by,
      mode: current.mode == SortMode.ascending ? SortMode.descending : SortMode.ascending,
    ));
  }
}

/// Why a subscription counts as inactive, most telling first.
enum InactiveReason { expired, noTraffic, updateFailing }

/// A subscription that no longer works, and since when, if known.
typedef InactiveProfile = ({RemoteProfileEntity profile, InactiveReason reason, DateTime? since});

/// The subscriptions in [profiles] that no longer work at [now]: expired, out of traffic, or
/// failing to update long enough that they are no longer updated on their own ([failingSince]
/// as the update run saves it). Local profiles never expire, so they are never listed.
List<InactiveProfile> findInactiveProfiles(
  Iterable<ProfileEntity> profiles,
  Map<String, DateTime> failingSince,
  DateTime now,
) {
  return [
    for (final profile in profiles.whereType<RemoteProfileEntity>())
      if (profile.subInfo case final info? when !info.expire.isAfter(now))
        (profile: profile, reason: InactiveReason.expired, since: info.expire)
      else if (profile.subInfo case final info? when info.consumption >= info.total)
        (profile: profile, reason: InactiveReason.noTraffic, since: null)
      else if (failingSince[profile.id] case final since?
          when ForegroundProfilesUpdateNotifier.gaveUp(since, now) && !profile.lastUpdate.isAfter(since))
        (profile: profile, reason: InactiveReason.updateFailing, since: since),
  ];
}

@riverpod
class ProfilesNotifier extends _$ProfilesNotifier with AppLogger {
  @override
  Stream<List<ProfileEntity>> build() {
    final sort = ref.watch(profilesSortNotifierProvider);
    // expiry and traffic orders are applied here, where the subscription info is parsed;
    // name, last-update and manual orders arrive sorted from the database
    return _profilesRepo
        .watchAll(sort: sort.by, sortMode: sort.mode)
        .map((event) => sortProfiles(event.getOrElse((l) => throw l), sort: sort.by, mode: sort.mode));
  }

  ProfileRepository get _profilesRepo => ref.read(profileRepositoryProvider).requireValue;

  Future<Unit> selectActiveProfile(String id) async {
    loggy.debug('changing active profile to: [$id]');
    await ref.read(hapticServiceProvider.notifier).lightImpact();
    return _profilesRepo.setAsActive(id).getOrElse((err) {
      loggy.warning('failed to set [$id] as active profile', err);
      throw err;
    }).run();
  }

  Future<void> togglePin(ProfileEntity profile) async {
    loggy.debug('toggling pin for profile: [${profile.id}] -> ${!profile.pinned}');
    await _profilesRepo.setPinned(profile.id, !profile.pinned).getOrElse((err) {
      loggy.warning('failed to toggle pin for [${profile.id}]', err);
      throw err;
    }).run();
  }

  /// Moves the profile at [oldIndex] to [newIndex] and keeps that order from then on: the list
  /// switches to the user's own order and every profile's place in it is saved.
  ///
  /// Only the profiles the user can move are moved — the active one and the pinned ones always
  /// stand first, so they keep their places at the top and the rest move around them. A failed
  /// save is logged and the list goes back to the order it had.
  Future<void> reorder(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    // read the profiles in the order the list shows them, so the indices line up
    final sort = ref.read(Preferences.profilesSort);
    final profiles = await _profilesRepo
        .watchAll(sort: sort.by, sortMode: sort.mode)
        .first
        .then((event) => event.getOrElse((l) => throw l));
    if (oldIndex < 0 || oldIndex >= profiles.length) return;

    // the active and pinned profiles always stand first and cannot move; the indices from the
    // list count them, the movable profiles' indices do not. newIndex is the dragged profile's
    // final place in the list (onReorderItem has already adjusted it for the removal).
    final movable = [...profiles.where((p) => !p.active && !p.pinned)];
    final pinnedCount = profiles.length - movable.length;
    final movableOldIndex = oldIndex - pinnedCount;
    var movableNewIndex = newIndex - pinnedCount;
    if (movableOldIndex < 0 || movableOldIndex >= movable.length) return;
    if (movableNewIndex < 0) movableNewIndex = 0;
    if (movableNewIndex > movable.length - 1) movableNewIndex = movable.length - 1;
    if (movableOldIndex == movableNewIndex) return;

    final reordered = [...movable];
    reordered.insert(movableNewIndex, reordered.removeAt(movableOldIndex));
    // the active and pinned profiles get a place too, the one they have now: once one is no
    // longer active or pinned it then keeps a place of its own, not a stale or missing one
    final ordered = [...profiles.where((p) => p.active || p.pinned), ...reordered];

    loggy.debug('moving profile at [$oldIndex] to [$newIndex]');
    // show the new order at once, so the dropped profile doesn't jump back until the save lands
    state = AsyncData(ordered);
    final saved = await _profilesRepo.reorder(ordered.map((p) => p.id).toList()).match((err) {
      loggy.warning('failed to save the profile order', err);
      return false;
    }, (_) => true).run();
    if (!saved) {
      state = AsyncData(profiles);
      return;
    }
    await ref.read(Preferences.profilesSort.notifier).update((by: ProfilesSort.manual, mode: SortMode.ascending));
  }

  /// The subscriptions that no longer work, to offer removing them.
  Future<List<InactiveProfile>> findInactive() async {
    final profiles = await _profilesRepo.watchAll().first.then((e) => e.getOrElse((l) => throw l));
    final failing = ForegroundProfilesUpdateNotifier.readFailingSince(ref.read(sharedPreferencesProvider).requireValue);
    return findInactiveProfiles(profiles, failing, DateTime.now());
  }

  Future<void> deleteProfile(ProfileEntity profile) async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      await _delete(profile);
    } catch (err, st) {
      loggy.warning('could not delete the profile', err, st);
      final failure = err is ProfileFailure ? err : ProfileFailure.unexpected(err, st);
      return ref.read(dialogNotifierProvider.notifier).showCustomAlertFromErr(failure.present(t));
    }
    ref.read(inAppNotificationControllerProvider).showSuccessToast(t.pages.profiles.msg.delete.success);
  }

  /// Deletes [profiles] with one toast at the end. The active one goes last: deleting it makes
  /// another profile active, which must not be one still to be deleted.
  Future<void> deleteProfiles(List<ProfileEntity> profiles) async {
    final ordered = [...profiles.where((p) => !p.active), ...profiles.where((p) => p.active)];
    var deleted = 0;
    for (final profile in ordered) {
      try {
        await _delete(profile);
        deleted++;
      } catch (_) {
        // logged in _delete; the rest are still deleted
      }
    }
    final t = ref.read(translationsProvider).requireValue;
    final notification = ref.read(inAppNotificationControllerProvider);
    if (deleted == ordered.length) {
      notification.showSuccessToast(t.pages.profiles.msg.delete.bulkSuccess(count: deleted));
    } else {
      notification.showErrorToast(t.pages.profiles.msg.delete.bulkPartial(deleted: deleted, total: ordered.length));
    }
  }

  Future<void> _delete(ProfileEntity listed) async {
    loggy.debug('deleting profile: ${listed.name}');

    // As it is now: [listed] may be from a while ago (the summary of an update run), and which
    // profile is active has changed since. Deleting by that would disconnect another profile's VPN,
    // or leave the one deleted connected and none active.
    final profile = (await _profilesRepo.getById(listed.id).run()).match((err) {
      loggy.warning('failed to read the profile to delete', err);
      throw err;
    }, (profile) => profile);
    if (profile == null) return; // deleted already

    if (profile.active) await ref.read(connectionNotifierProvider.notifier).abortConnection();
    (await _profilesRepo.deleteById(profile.id).run()).match((err) {
      loggy.warning('failed to delete profile', err);
      throw err;
    }, (_) => loggy.info('successfully deleted profile, was active? [${profile.active}]'));

    final follows = await _forgetOwnHop(profile.id);
    await _replaceSettingsHop(profile.id);
    if (follows != null) {
      final connection = ref.read(connectionNotifierProvider.notifier);
      connection.following(() => connection.reconnect(follows)).ignore();
    }
  }

  /// The profiles whose own hop was the deleted profile [id] take the settings' hop: the core refuses
  /// to start with a hop that is gone. Returns the active one when its chain runs otherwise now.
  Future<ProfileEntity?> _forgetOwnHop(String id) async {
    final profiles = (await _profilesRepo.watchAll().first).match((err) {
      loggy.warning('failed to read the profiles', err);
      throw err;
    }, (profiles) => profiles);
    ProfileEntity? follows;
    for (final profile in profiles) {
      final override = profile.userOverride;
      if (override == null || override.chainProfileId != id) continue;
      final updated = profile.copyWith(userOverride: override.copyWith(chainProfileId: null));
      (await _profilesRepo.setUserOverride(profile.id, updated.userOverride!).run()).match((err) {
        loggy.warning('failed to clear the deleted hop of a profile', err);
        throw err;
      }, (_) {});
      if (profile.active && updated.profileOverride() != profile.profileOverride()) follows = updated;
    }
    return follows;
  }

  /// A hop of the settings that took its proxies from the deleted profile [id] takes the active one.
  Future<void> _replaceSettingsHop(String id) async {
    // From the database: activeProfileProvider may still have the one just deleted, and the hop then
    // kept a profile that is gone, which the core refused at every start (#3085).
    final hops = [
      ConfigOptions.extraSecurityProfileId,
      ConfigOptions.unblockerProfileId,
    ].where((hop) => ref.read(hop) == id).toList();
    if (hops.isEmpty) return;
    final active = (await _profilesRepo.getActiveProfile().run()).match((err) {
      loggy.warning('failed to read the active profile', err);
      throw err;
    }, (active) => active);
    await Future.wait([for (final hop in hops) ref.read(hop.notifier).update(active?.id)]);
  }

  /// The configuration JSON [profile] runs with, to share it.
  Future<String> generateConfig(ProfileEntity profile) => _profilesRepo.generateConfig(profile.id).getOrElse((err) {
    loggy.warning('error generating config', err);
    throw err;
  }).run();

  /// The stored config of [profile] as it is: for an encrypted profile, the encrypted text.
  Future<String> rawConfig(ProfileEntity profile) => _profilesRepo.getRawConfig(profile.id).getOrElse((err) {
    loggy.warning('error reading config', err);
    throw err;
  }).run();
}
