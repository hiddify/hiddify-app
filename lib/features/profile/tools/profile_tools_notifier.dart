import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The search text and quick filter of the profiles list. The filter is
/// persisted, the search is not (see `Preferences.profilesFilter`).
class ProfileListQuery {
  const ProfileListQuery({this.query = '', this.filter = ProfileListFilter.all});

  final String query;
  final ProfileListFilter filter;

  bool get isNarrowed => query.trim().isNotEmpty || filter != ProfileListFilter.all;

  ProfileListQuery copyWith({String? query, ProfileListFilter? filter}) =>
      ProfileListQuery(query: query ?? this.query, filter: filter ?? this.filter);
}

class ProfileListQueryNotifier extends Notifier<ProfileListQuery> {
  @override
  ProfileListQuery build() => ProfileListQuery(filter: ref.watch(Preferences.profilesFilter));

  void setQuery(String query) => state = state.copyWith(query: query);

  void clearQuery() => state = state.copyWith(query: '');

  void setFilter(ProfileListFilter filter) {
    state = state.copyWith(filter: filter);
    ref.read(Preferences.profilesFilter.notifier).update(filter);
  }

  void clearAll() {
    state = const ProfileListQuery();
    ref.read(Preferences.profilesFilter.notifier).update(ProfileListFilter.all);
  }
}

final profileListQueryProvider = NotifierProvider<ProfileListQueryNotifier, ProfileListQuery>(
  ProfileListQueryNotifier.new,
);

/// Multi-selection on the profiles list. Selection mode is on while
/// [ProfileSelectionState.active] is true, even with nothing selected yet,
/// so entering it from the app bar does not flicker away.
class ProfileSelectionState {
  const ProfileSelectionState({this.active = false, this.selectedIds = const {}});

  final bool active;
  final Set<String> selectedIds;

  int get count => selectedIds.length;
  bool get isEmpty => selectedIds.isEmpty;
  bool isSelected(String id) => selectedIds.contains(id);

  ProfileSelectionState copyWith({bool? active, Set<String>? selectedIds}) =>
      ProfileSelectionState(active: active ?? this.active, selectedIds: selectedIds ?? this.selectedIds);
}

class ProfileSelectionNotifier extends Notifier<ProfileSelectionState> {
  @override
  ProfileSelectionState build() => const ProfileSelectionState();

  /// Enters selection mode, optionally with [id] already selected (the
  /// long-press path).
  void start([String? id]) => state = ProfileSelectionState(active: true, selectedIds: id == null ? const {} : {id});

  void stop() => state = const ProfileSelectionState();

  void toggle(String id) {
    if (!state.active) {
      start(id);
      return;
    }
    state = state.copyWith(selectedIds: ProfileSelection.toggle(state.selectedIds, id));
  }

  void selectAll(Iterable<String> visibleIds) =>
      state = state.copyWith(active: true, selectedIds: ProfileSelection.selectAll(state.selectedIds, visibleIds));

  void selectNone() => state = state.copyWith(selectedIds: const {});

  void invert(Iterable<String> visibleIds) =>
      state = state.copyWith(active: true, selectedIds: ProfileSelection.invert(state.selectedIds, visibleIds));

  /// Drops ids that no longer exist (deleted, or the list was rebuilt).
  void prune(Iterable<String> existingIds) {
    final pruned = ProfileSelection.prune(state.selectedIds, existingIds);
    if (pruned.length != state.selectedIds.length) state = state.copyWith(selectedIds: pruned);
  }
}

final profileSelectionProvider = NotifierProvider<ProfileSelectionNotifier, ProfileSelectionState>(
  ProfileSelectionNotifier.new,
);

/// Progress of a bulk action that takes a while (updating subscriptions),
/// for the progress dialog. Null when nothing is running.
class BulkProgress {
  const BulkProgress({required this.done, required this.total, required this.currentName});

  final int done;
  final int total;
  final String currentName;

  double get ratio => total == 0 ? 1 : done / total;
}

class BulkProgressNotifier extends Notifier<BulkProgress?> {
  @override
  BulkProgress? build() => null;

  void update(BulkProgress? progress) => state = progress;
}

final bulkProgressProvider = NotifierProvider<BulkProgressNotifier, BulkProgress?>(BulkProgressNotifier.new);

/// Actions on many profiles at once. Every action keeps the active profile
/// safe: deleting skips it (deleting the connected profile by accident in a
/// bulk sweep is exactly what this must not do), updating and pinning treat
/// it like any other. Each action reports a [BulkResult] and shows one
/// summary toast, naming the failures.
class BulkProfilesNotifier extends Notifier<void> {
  @override
  void build() {}

  TranslationsEn get _t => ref.read(translationsProvider).requireValue;
  InAppNotificationController get _notify => ref.read(inAppNotificationControllerProvider);

  void _summary(BulkResult result, {required String success, required String partial}) {
    if (result.allDone) {
      _notify.showSuccessToast(success);
    } else if (result.nothingDone && result.failed.isNotEmpty) {
      _notify.showErrorToast(partial);
    } else {
      _notify.showInfoToast(partial);
    }
  }

  /// Deletes [profiles], skipping the active one. The caller confirms first.
  Future<BulkResult> deleteSelected(List<ProfileEntity> profiles) async {
    final active = profiles.where((p) => p.active).toList();
    final rest = profiles.where((p) => !p.active).toList();
    if (rest.isNotEmpty) {
      await ref.read(profilesNotifierProvider.notifier).deleteProfiles(rest);
    }
    // deleteProfiles already toasts its own summary; only the skipped active
    // profile still needs saying, so the count the user confirmed adds up.
    final result = BulkResult(done: [for (final p in rest) p.name], skipped: [for (final p in active) p.name]);
    if (active.isNotEmpty) {
      _notify.showInfoToast(_t.pages.profiles.tools.bulk.deleteSkippedActive(name: active.first.name));
    }
    ref.read(profileSelectionProvider.notifier).stop();
    return result;
  }

  /// Updates every remote profile in [profiles], one after another so a
  /// slow server does not stampede the others, reporting progress through
  /// [bulkProgressProvider]. Local profiles are skipped: they have no link
  /// to update from. A failure does not stop the rest.
  Future<BulkResult> updateSelected(List<ProfileEntity> profiles) async {
    final remote = profiles.whereType<RemoteProfileEntity>().toList();
    final local = profiles.whereType<LocalProfileEntity>().toList();
    final done = <String>[];
    final failed = <String>[];
    final progress = ref.read(bulkProgressProvider.notifier);
    for (final (index, profile) in remote.indexed) {
      progress.update(BulkProgress(done: index, total: remote.length, currentName: profile.name));
      final notifier = ref.read(updateProfileNotifierProvider(profile.id).notifier);
      await notifier.updateProfile(profile, isBulk: true);
      final state = ref.read(updateProfileNotifierProvider(profile.id));
      if (state.hasError) {
        failed.add(profile.name);
      } else {
        done.add(profile.name);
      }
    }
    progress.update(null);
    final result = BulkResult(done: done, skipped: [for (final p in local) p.name], failed: failed);
    final t = _t.pages.profiles.tools.bulk;
    _summary(
      result,
      success: t.updateSuccess(count: done.length),
      partial: t.updatePartial(done: done.length, failed: failed.length, skipped: local.length),
    );
    return result;
  }

  /// Pins or unpins every profile in [profiles]. Ones already in the wanted
  /// state count as done, not skipped: the user asked for a state, and it
  /// holds.
  Future<BulkResult> setPinnedSelected(List<ProfileEntity> profiles, {required bool pinned}) async {
    final repo = ref.read(profileRepositoryProvider).requireValue;
    final done = <String>[];
    final failed = <String>[];
    for (final profile in profiles) {
      if (profile.pinned == pinned) {
        done.add(profile.name);
        continue;
      }
      final result = await repo.setPinned(profile.id, pinned).run();
      result.match((_) => failed.add(profile.name), (_) => done.add(profile.name));
    }
    final result = BulkResult(done: done, failed: failed);
    final t = _t.pages.profiles.tools.bulk;
    _summary(
      result,
      success: pinned ? t.pinSuccess(count: done.length) : t.unpinSuccess(count: done.length),
      partial: t.pinPartial(done: done.length, failed: failed.length),
    );
    return result;
  }

  /// Copies the subscription links of [profiles] to the clipboard, one per
  /// line. Local profiles have no link; the toast says how many were left
  /// out. The links themselves are never logged.
  Future<BulkResult> copyLinksSelected(List<ProfileEntity> profiles) async {
    final exported = exportProfileLinks(profiles);
    final t = _t.pages.profiles.tools.bulk;
    if (exported.links == 0) {
      _notify.showErrorToast(t.copyLinksNone);
      return BulkResult(skipped: [for (final p in profiles) p.name]);
    }
    await Clipboard.setData(ClipboardData(text: exported.text));
    _notify.showSuccessToast(t.copyLinksSuccess(count: exported.links, skipped: exported.skipped));
    return BulkResult(
      done: [for (final p in profiles.whereType<RemoteProfileEntity>()) p.name],
      skipped: [for (final p in profiles.whereType<LocalProfileEntity>()) p.name],
    );
  }

  /// Finds duplicate profiles among [profiles]: remote ones by link,
  /// local ones by the hash of their stored config. A local profile whose
  /// config cannot be read is left out rather than guessed about.
  Future<List<DuplicateGroup>> findDuplicates(List<ProfileEntity> profiles) async {
    final repo = ref.read(profileRepositoryProvider).requireValue;
    final hashes = <String, String>{};
    for (final profile in profiles.whereType<LocalProfileEntity>()) {
      final content = await repo.getRawConfig(profile.id).run();
      content.match((_) {}, (text) => hashes[profile.id] = profileContentHash(text));
    }
    return findDuplicateProfiles(profiles, localContentHashes: hashes);
  }

  /// Removes the duplicates in [groups], keeping each group's keeper. The
  /// keeper is the active profile when one of the group is active, so this
  /// never deletes the connected profile.
  Future<BulkResult> removeDuplicates(List<DuplicateGroup> groups) async {
    final remove = [for (final group in groups) ...group.remove];
    if (remove.isEmpty) return const BulkResult();
    await ref.read(profilesNotifierProvider.notifier).deleteProfiles(remove);
    return BulkResult(done: [for (final p in remove) p.name]);
  }
}

final bulkProfilesProvider = NotifierProvider<BulkProfilesNotifier, void>(BulkProfilesNotifier.new);
