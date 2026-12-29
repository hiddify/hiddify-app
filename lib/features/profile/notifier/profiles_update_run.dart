import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:meta/meta.dart';

/// Where one subscription is in a manual "update all".
enum ProfileUpdateStep { waiting, updating, updated, failed }

@immutable
class ProfileUpdateItem {
  const ProfileUpdateItem(this.profile, {this.step = ProfileUpdateStep.waiting, this.error, this.failingSince});

  final RemoteProfileEntity profile;
  final ProfileUpdateStep step;

  /// Why it failed, when it did.
  final Object? error;

  /// When its updates began to fail, when it failed in a run that counts (see
  /// ForegroundProfilesUpdateNotifier.failuresAfter).
  final DateTime? failingSince;

  bool get isDone => step == ProfileUpdateStep.updated || step == ProfileUpdateStep.failed;

  /// Whether its server says that the subscription is gone: it is offered for deleting at once.
  bool get isGone => step == ProfileUpdateStep.failed && ProfileFailure.saysGone(profile.url, error);
}

/// A manual "update all": the subscriptions it updates, one after the other, and the local
/// profiles it can not update. Null items while it waits for the profiles.
@immutable
class ProfilesUpdateRun {
  const ProfilesUpdateRun({this.items, this.localCount = 0, this.finished = false, this.expanded = false});

  final List<ProfileUpdateItem>? items;

  /// Profiles from a file or text, with no link to update from.
  final int localCount;
  final bool finished;

  /// Whether its dialog is open; the app shows a small pill for it otherwise.
  final bool expanded;

  int get total => items?.length ?? 0;
  int get done => items?.where((i) => i.isDone).length ?? 0;
  int get updated => items?.where((i) => i.step == ProfileUpdateStep.updated).length ?? 0;
  Iterable<ProfileUpdateItem> get failures => items?.where((i) => i.step == ProfileUpdateStep.failed) ?? const [];
  ProfileUpdateItem? get current => items?.where((i) => i.step == ProfileUpdateStep.updating).firstOrNull;

  /// The failed subscriptions whose server says that they are gone, to offer deleting them.
  List<ProfileUpdateItem> get gone => [...failures.where((i) => i.isGone)];

  /// The other failed subscriptions whose updates fail for longer than [isStale] allows, to offer
  /// deleting them.
  List<ProfileUpdateItem> stale(bool Function(DateTime? since) isStale) => [
    for (final item in failures)
      if (!item.isGone && isStale(item.failingSince)) item,
  ];

  ProfilesUpdateRun copyWith({List<ProfileUpdateItem>? items, int? localCount, bool? finished, bool? expanded}) =>
      ProfilesUpdateRun(
        items: items ?? this.items,
        localCount: localCount ?? this.localCount,
        finished: finished ?? this.finished,
        expanded: expanded ?? this.expanded,
      );
}

/// The manual "update all" on screen, or null. It stays after it ends, until the user closes its
/// summary.
final profilesUpdateRunProvider = NotifierProvider<ProfilesUpdateRunNotifier, ProfilesUpdateRun?>(
  ProfilesUpdateRunNotifier.new,
);

class ProfilesUpdateRunNotifier extends Notifier<ProfilesUpdateRun?> {
  @override
  ProfilesUpdateRun? build() => null;

  bool get isRunning => state?.finished == false;

  void begin() => state = const ProfilesUpdateRun(expanded: true);

  void plan(List<RemoteProfileEntity> profiles, {required int localCount}) =>
      state = state?.copyWith(items: [for (final p in profiles) ProfileUpdateItem(p)], localCount: localCount);

  void step(String id, ProfileUpdateStep step, {Object? error, DateTime? failingSince}) {
    final run = state;
    if (run == null) return;
    state = run.copyWith(
      items: [
        for (final item in run.items ?? const <ProfileUpdateItem>[])
          if (item.profile.id == id)
            ProfileUpdateItem(item.profile, step: step, error: error, failingSince: failingSince)
          else
            item,
      ],
    );
  }

  void finish() => state = state?.copyWith(items: state?.items ?? const [], finished: true);

  // ignore: avoid_positional_boolean_parameters
  void setExpanded(bool expanded) => state = state?.copyWith(expanded: expanded);

  /// Drops deleted subscriptions from the summary.
  void forget(Set<String> ids) => state = state?.copyWith(
    items: [
      for (final item in state?.items ?? const <ProfileUpdateItem>[])
        if (!ids.contains(item.profile.id)) item,
    ],
  );

  /// Its dialog was closed: a run on its way goes on behind the pill, one that ended is done with.
  void closed() {
    if (isRunning) {
      setExpanded(false);
    } else {
      dismiss();
    }
  }

  void dismiss() => state = null;
}
