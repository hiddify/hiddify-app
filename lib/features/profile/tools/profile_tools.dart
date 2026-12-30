import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';

/// Power tools for the profiles list: searching, filtering, sorting by
/// subscription health, finding duplicates and acting on many profiles at
/// once. Everything in this file is pure: it takes profiles and returns
/// profiles, so it can be tested without the database or the core. The
/// notifiers in `profile_tools_notifier.dart` wire it to the app.

/// The quick filter above the profiles list. One at a time, persisted, so a
/// user who only ever looks at pinned profiles finds them again on restart.
enum ProfileListFilter {
  all,
  remote,
  local,
  pinned,
  expired,
  lowTraffic,
  expiringSoon;

  /// Whether [profile] belongs to this filter at [now].
  bool matches(ProfileEntity profile, DateTime now) => switch (this) {
    all => true,
    remote => profile is RemoteProfileEntity,
    local => profile is LocalProfileEntity,
    pinned => profile.pinned,
    expired => profileHealth(profile, now) == ProfileHealth.expired,
    lowTraffic => switch (profileHealth(profile, now)) {
      ProfileHealth.trafficExhausted || ProfileHealth.lowTraffic => true,
      _ => false,
    },
    expiringSoon => profileHealth(profile, now) == ProfileHealth.expiringSoon,
  };
}

/// How a subscription is doing, worst first. Local profiles and subscriptions
/// without usage info are [healthy]: nothing is known to be wrong with them.
enum ProfileHealth {
  expired,
  trafficExhausted,
  expiringSoon,
  lowTraffic,
  healthy;

  /// Whether this is worth a badge in the list.
  bool get needsBadge => this != healthy;

  /// Whether this profile no longer works at all.
  bool get isDead => this == expired || this == trafficExhausted;
}

/// A subscription expiring within this window counts as expiring soon.
const profileExpiringSoonWindow = Duration(days: 3);

/// At or below this share of traffic left, a subscription is low on traffic.
const profileLowTrafficRatio = 0.1;

/// The health of [profile] at [now], from its subscription info alone.
/// Unlimited traffic (the parser's sentinel total) and no expiry (its
/// sentinel date) never count against a profile.
ProfileHealth profileHealth(ProfileEntity profile, DateTime now) {
  final info = switch (profile) {
    RemoteProfileEntity(:final subInfo) => subInfo,
    _ => null,
  };
  if (info == null) return ProfileHealth.healthy;
  if (!info.hasNoExpiry && !info.expire.isAfter(now)) return ProfileHealth.expired;
  final unlimited = info.total > ProfileParser.infiniteTrafficThreshold;
  if (!unlimited && info.total > 0 && info.consumption >= info.total) {
    return ProfileHealth.trafficExhausted;
  }
  if (!info.hasNoExpiry && info.expire.difference(now) <= profileExpiringSoonWindow) {
    return ProfileHealth.expiringSoon;
  }
  if (!unlimited && info.total > 0 && info.remainingBWratio <= profileLowTrafficRatio) {
    return ProfileHealth.lowTraffic;
  }
  return ProfileHealth.healthy;
}

/// Whether [profile] matches the free-text [query]: every word of it must
/// appear, in any order and case, in the name or the subscription link.
/// An empty query matches everything.
bool profileMatchesQuery(ProfileEntity profile, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return true;
  final haystack = switch (profile) {
    RemoteProfileEntity(:final name, :final url) => '$name $url'.toLowerCase(),
    LocalProfileEntity(:final name) => name.toLowerCase(),
  };
  return words.every(haystack.contains);
}

/// The profiles to show for [filter] and [query], in the order given.
List<ProfileEntity> filterProfiles(
  Iterable<ProfileEntity> profiles, {
  required ProfileListFilter filter,
  required String query,
  required DateTime now,
}) => [
  for (final profile in profiles)
    if (filter.matches(profile, now) && profileMatchesQuery(profile, query)) profile,
];

/// How many profiles each filter would show, for the counts on the chips.
Map<ProfileListFilter, int> profileFilterCounts(Iterable<ProfileEntity> profiles, DateTime now) {
  final counts = {for (final filter in ProfileListFilter.values) filter: 0};
  for (final profile in profiles) {
    for (final filter in ProfileListFilter.values) {
      if (filter.matches(profile, now)) counts[filter] = counts[filter]! + 1;
    }
  }
  return counts;
}

SubscriptionInfo? _subInfo(ProfileEntity profile) => switch (profile) {
  RemoteProfileEntity(:final subInfo) => subInfo,
  _ => null,
};

/// The value [sort] orders by, or null when the profile has none (a local
/// profile has no expiry, a subscription without usage info no traffic).
/// Profiles without a value always stand last, in either direction: "no
/// expiry" is not "expires first" when the order flips.
num? _sortValue(ProfileEntity profile, ProfilesSort sort) {
  final info = _subInfo(profile);
  return switch (sort) {
    ProfilesSort.expiry => info == null || info.hasNoExpiry ? null : info.expire.millisecondsSinceEpoch,
    ProfilesSort.trafficUsed => info?.consumption,
    ProfilesSort.trafficRemaining =>
      info == null || info.total > ProfileParser.infiniteTrafficThreshold ? null : info.remainingBW,
    ProfilesSort.name || ProfilesSort.lastUpdate || ProfilesSort.manual => null,
  };
}

/// Orders [profiles] by [sort] and [mode]. The active profile stands first
/// and pinned ones after it, as in every other order of the list; the sort
/// decides within each of those groups. Name and last-update orders come
/// from the database already and are returned as given, as is the manual
/// order. Ties keep the order the profiles arrived in, then fall back to
/// the name, so the list never shuffles between two equal profiles.
List<ProfileEntity> sortProfiles(List<ProfileEntity> profiles, {required ProfilesSort sort, required SortMode mode}) {
  if (sort == ProfilesSort.name || sort == ProfilesSort.lastUpdate || sort == ProfilesSort.manual) {
    return profiles;
  }
  int group(ProfileEntity p) => p.active ? 0 : (p.pinned ? 1 : 2);
  final indexed = [for (final (index, profile) in profiles.indexed) (index, profile)];
  indexed.sort((a, b) {
    final byGroup = group(a.$2).compareTo(group(b.$2));
    if (byGroup != 0) return byGroup;
    final va = _sortValue(a.$2, sort);
    final vb = _sortValue(b.$2, sort);
    if (va == null && vb == null) {
      final byName = a.$2.name.toLowerCase().compareTo(b.$2.name.toLowerCase());
      return byName != 0 ? byName : a.$1.compareTo(b.$1);
    }
    if (va == null) return 1;
    if (vb == null) return -1;
    final byValue = va.compareTo(vb);
    if (byValue != 0) return mode == SortMode.ascending ? byValue : -byValue;
    final byName = a.$2.name.toLowerCase().compareTo(b.$2.name.toLowerCase());
    return byName != 0 ? byName : a.$1.compareTo(b.$1);
  });
  return [for (final (_, profile) in indexed) profile];
}

/// Why a set of profiles counts as duplicates of each other.
enum DuplicateKind {
  /// Remote profiles with the same subscription link, ignoring the name
  /// fragment and the case of the scheme and host.
  sameLink,

  /// Local profiles whose stored config is byte for byte the same.
  sameContent,
}

/// Profiles that duplicate each other, and which of them to keep: the active
/// one when there is one, else the most recently updated. The rest are the
/// ones a cleanup removes.
class DuplicateGroup {
  const DuplicateGroup({required this.kind, required this.profiles, required this.keep});

  final DuplicateKind kind;
  final List<ProfileEntity> profiles;
  final ProfileEntity keep;

  List<ProfileEntity> get remove => [
    for (final profile in profiles)
      if (profile.id != keep.id) profile,
  ];
}

/// The identity of a subscription link for duplicate detection: scheme and
/// host without case, no fragment (that is only the name a link carries),
/// no trailing slash on the path. The path and query keep their case: they
/// carry the account token, and two tokens differing in case are two
/// accounts. A link that does not parse is its own identity, trimmed.
String subscriptionLinkIdentity(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return url.trim();
  var path = uri.path;
  while (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return Uri(
    scheme: uri.scheme.toLowerCase(),
    userInfo: uri.userInfo,
    host: uri.host.toLowerCase(),
    port: uri.hasPort ? uri.port : null,
    path: path,
    query: uri.hasQuery ? uri.query : null,
  ).toString();
}

/// A stable hash of a local profile's stored config, for duplicate
/// detection. The content itself never leaves this function.
String profileContentHash(String content) => sha256.convert(utf8.encode(content.trim())).toString();

ProfileEntity _keeperOf(List<ProfileEntity> profiles) {
  for (final profile in profiles) {
    if (profile.active) return profile;
  }
  return profiles.reduce((a, b) => b.lastUpdate.isAfter(a.lastUpdate) ? b : a);
}

/// The duplicate groups among [profiles]. Remote profiles group by link
/// identity; local ones by the hash of their content, which the caller
/// supplies in [localContentHashes] (reading the files is the caller's job,
/// and a local profile missing from the map is simply not grouped).
/// Groups come back largest first, then by the keeper's name, so the dialog
/// order is stable.
List<DuplicateGroup> findDuplicateProfiles(
  Iterable<ProfileEntity> profiles, {
  Map<String, String> localContentHashes = const {},
}) {
  final byLink = <String, List<ProfileEntity>>{};
  final byContent = <String, List<ProfileEntity>>{};
  for (final profile in profiles) {
    switch (profile) {
      case RemoteProfileEntity(:final url):
        byLink.putIfAbsent(subscriptionLinkIdentity(url), () => []).add(profile);
      case LocalProfileEntity(:final id):
        final hash = localContentHashes[id];
        if (hash != null) byContent.putIfAbsent(hash, () => []).add(profile);
    }
  }
  final groups = <DuplicateGroup>[
    for (final entry in byLink.entries)
      if (entry.value.length > 1)
        DuplicateGroup(kind: DuplicateKind.sameLink, profiles: entry.value, keep: _keeperOf(entry.value)),
    for (final entry in byContent.entries)
      if (entry.value.length > 1)
        DuplicateGroup(kind: DuplicateKind.sameContent, profiles: entry.value, keep: _keeperOf(entry.value)),
  ];
  groups.sort((a, b) {
    final bySize = b.profiles.length.compareTo(a.profiles.length);
    if (bySize != 0) return bySize;
    return a.keep.name.toLowerCase().compareTo(b.keep.name.toLowerCase());
  });
  return groups;
}

/// The outcome of an action on many profiles at once: what was done, what
/// was deliberately left alone (the active profile on delete, local
/// profiles on update), and what failed, by name, so the summary can say
/// exactly which ones need attention.
class BulkResult {
  const BulkResult({this.done = const [], this.skipped = const [], this.failed = const []});

  final List<String> done;
  final List<String> skipped;
  final List<String> failed;

  int get total => done.length + skipped.length + failed.length;
  bool get allDone => failed.isEmpty && skipped.isEmpty;
  bool get nothingDone => done.isEmpty;
}

/// Pure selection arithmetic, kept here so the notifier stays thin and the
/// rules (what select-all means under a filter, what invert does) are
/// tested once.
abstract final class ProfileSelection {
  /// [selected] with [id] added, or removed when it was there.
  static Set<String> toggle(Set<String> selected, String id) =>
      selected.contains(id) ? ({...selected}..remove(id)) : {...selected, id};

  /// Every id in [visible] selected; ids outside the filter that were
  /// selected before stay selected.
  static Set<String> selectAll(Set<String> selected, Iterable<String> visible) => {...selected, ...visible};

  /// The visible ids that were not selected, and only those: inverting is
  /// about what is on screen, and keeping hidden selections would surprise.
  static Set<String> invert(Set<String> selected, Iterable<String> visible) => {
    for (final id in visible)
      if (!selected.contains(id)) id,
  };

  /// [selected] without the ids that no longer exist, so deleting or
  /// filtering never leaves a count pointing at ghosts.
  static Set<String> prune(Set<String> selected, Iterable<String> existing) {
    final alive = existing.toSet();
    return selected.where(alive.contains).toSet();
  }
}

/// The subscription links of [profiles], one per line, for sharing or
/// backing up by hand. Local profiles have no link and are counted in
/// [skipped] instead of silently vanishing.
({String text, int links, int skipped}) exportProfileLinks(Iterable<ProfileEntity> profiles) {
  final links = <String>[];
  var skipped = 0;
  for (final profile in profiles) {
    switch (profile) {
      case RemoteProfileEntity(:final url):
        links.add(url);
      case LocalProfileEntity():
        skipped++;
    }
  }
  return (text: links.join('\n'), links: links.length, skipped: skipped);
}

/// A one-line summary of a list for dialogs: the first [max] names, then
/// how many more there are. Names only, never links.
String profileNamesSummary(Iterable<ProfileEntity> profiles, {int max = 5}) {
  final names = [for (final profile in profiles) profile.name];
  if (names.length <= max) return names.join(', ');
  return '${names.take(max).join(', ')} +${names.length - max}';
}
