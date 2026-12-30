import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';

void main() {
  final now = DateTime(2026, 12, 31);
  final lastUpdate = DateTime(2026, 12);

  RemoteProfileEntity remote(
    String id, {
    String? name,
    String? url,
    bool active = false,
    bool pinned = false,
    DateTime? updated,
    SubscriptionInfo? subInfo,
  }) =>
      ProfileEntity.remote(
            id: id,
            active: active,
            name: name ?? id,
            url: url ?? 'https://example.com/sub/$id',
            lastUpdate: updated ?? lastUpdate,
            pinned: pinned,
            subInfo: subInfo,
          )
          as RemoteProfileEntity;

  LocalProfileEntity local(String id, {bool active = false, bool pinned = false, DateTime? updated}) =>
      ProfileEntity.local(id: id, active: active, name: id, lastUpdate: updated ?? lastUpdate, pinned: pinned)
          as LocalProfileEntity;

  SubscriptionInfo info({int used = 0, int total = 100, DateTime? expire}) =>
      SubscriptionInfo(upload: 0, download: used, total: total, expire: expire ?? DateTime(2027, 6));

  group('profileHealth', () {
    test('expired beats everything else', () {
      final p = remote('a', subInfo: info(used: 100, expire: DateTime(2026, 12, 30)));
      expect(profileHealth(p, now), ProfileHealth.expired);
    });

    test('traffic exhausted', () {
      expect(profileHealth(remote('a', subInfo: info(used: 100)), now), ProfileHealth.trafficExhausted);
      expect(profileHealth(remote('a', subInfo: info(used: 150)), now), ProfileHealth.trafficExhausted);
    });

    test('expiring within three days, not after', () {
      expect(
        profileHealth(remote('a', subInfo: info(expire: now.add(const Duration(days: 3)))), now),
        ProfileHealth.expiringSoon,
      );
      expect(
        profileHealth(remote('a', subInfo: info(expire: now.add(const Duration(days: 4)))), now),
        ProfileHealth.healthy,
      );
    });

    test('low traffic at or below a tenth left', () {
      expect(profileHealth(remote('a', subInfo: info(used: 90)), now), ProfileHealth.lowTraffic);
      expect(profileHealth(remote('a', subInfo: info(used: 89)), now), ProfileHealth.healthy);
    });

    test('unlimited traffic and no expiry never count against a profile', () {
      final p = remote(
        'a',
        subInfo: SubscriptionInfo(
          upload: 0,
          download: 1 << 40,
          total: ProfileParser.infiniteTrafficThreshold + 1,
          expire: DateTime.fromMillisecondsSinceEpoch(ProfileParser.infiniteTimeThreshold * 1000 + 1000),
        ),
      );
      expect(profileHealth(p, now), ProfileHealth.healthy);
    });

    test('local profiles and subscriptions without info are healthy', () {
      expect(profileHealth(local('a'), now), ProfileHealth.healthy);
      expect(profileHealth(remote('a'), now), ProfileHealth.healthy);
    });
  });

  group('search and filter', () {
    final profiles = [
      remote('alpha', name: 'Alpha VPN', url: 'https://a.example.com/sub?token=1', pinned: true),
      remote(
        'beta',
        name: 'Beta',
        url: 'https://b.example.com/sub',
        subInfo: info(expire: DateTime(2026, 1)),
      ),
      remote('gamma', name: 'Gamma', subInfo: info(used: 95)),
      local('delta'),
    ];

    test('every word must match, in name or link, any case', () {
      expect(profileMatchesQuery(profiles[0], 'ALPHA vpn'), isTrue);
      expect(profileMatchesQuery(profiles[0], 'a.example.com'), isTrue);
      expect(profileMatchesQuery(profiles[0], 'alpha beta'), isFalse);
      expect(profileMatchesQuery(profiles[3], ''), isTrue);
      expect(profileMatchesQuery(profiles[3], '  '), isTrue);
    });

    test('filters pick their profiles', () {
      List<String> ids(ProfileListFilter f) =>
          filterProfiles(profiles, filter: f, query: '', now: now).map((p) => p.id).toList();
      expect(ids(ProfileListFilter.all), ['alpha', 'beta', 'gamma', 'delta']);
      expect(ids(ProfileListFilter.remote), ['alpha', 'beta', 'gamma']);
      expect(ids(ProfileListFilter.local), ['delta']);
      expect(ids(ProfileListFilter.pinned), ['alpha']);
      expect(ids(ProfileListFilter.expired), ['beta']);
      expect(ids(ProfileListFilter.lowTraffic), ['gamma']);
      expect(ids(ProfileListFilter.expiringSoon), isEmpty);
    });

    test('filter and query combine', () {
      final result = filterProfiles(profiles, filter: ProfileListFilter.remote, query: 'gamma', now: now);
      expect(result.map((p) => p.id), ['gamma']);
    });

    test('counts agree with the filters', () {
      final counts = profileFilterCounts(profiles, now);
      expect(counts[ProfileListFilter.all], 4);
      expect(counts[ProfileListFilter.remote], 3);
      expect(counts[ProfileListFilter.local], 1);
      expect(counts[ProfileListFilter.expired], 1);
    });
  });

  group('sortProfiles', () {
    test('expiry soonest first, no-expiry last in both directions', () {
      final profiles = [
        remote('later', subInfo: info(expire: DateTime(2027, 6))),
        local('local'),
        remote('soon', subInfo: info(expire: DateTime(2027, 1))),
        remote('none'),
      ];
      final asc = sortProfiles(profiles, sort: ProfilesSort.expiry, mode: SortMode.ascending);
      expect(asc.map((p) => p.id), ['soon', 'later', 'local', 'none']);
      final desc = sortProfiles(profiles, sort: ProfilesSort.expiry, mode: SortMode.descending);
      expect(desc.map((p) => p.id), ['later', 'soon', 'local', 'none']);
    });

    test('traffic used most first by default direction', () {
      final profiles = [
        remote('little', subInfo: info(used: 10)),
        remote('lots', subInfo: info(used: 90)),
        remote('some', subInfo: info(used: 50)),
      ];
      final sorted = sortProfiles(profiles, sort: ProfilesSort.trafficUsed, mode: SortMode.descending);
      expect(sorted.map((p) => p.id), ['lots', 'some', 'little']);
    });

    test('traffic remaining least first, unlimited last', () {
      final profiles = [
        remote('plenty', subInfo: info(used: 10)),
        remote('unlimited', subInfo: info(used: 10, total: ProfileParser.infiniteTrafficThreshold + 1)),
        remote('nearlyOut', subInfo: info(used: 99)),
      ];
      final sorted = sortProfiles(profiles, sort: ProfilesSort.trafficRemaining, mode: SortMode.ascending);
      expect(sorted.map((p) => p.id), ['nearlyOut', 'plenty', 'unlimited']);
    });

    test('active stands first and pinned after it, whatever the sort', () {
      final profiles = [
        remote('soon', subInfo: info(expire: DateTime(2027, 1))),
        remote('pinned', pinned: true, subInfo: info(expire: DateTime(2027, 12))),
        remote('active', active: true, subInfo: info(expire: DateTime(2028))),
      ];
      final sorted = sortProfiles(profiles, sort: ProfilesSort.expiry, mode: SortMode.ascending);
      expect(sorted.map((p) => p.id), ['active', 'pinned', 'soon']);
    });

    test('name, last-update and manual orders pass through untouched', () {
      final profiles = [remote('b'), remote('a')];
      for (final sort in [ProfilesSort.name, ProfilesSort.lastUpdate, ProfilesSort.manual]) {
        expect(sortProfiles(profiles, sort: sort, mode: SortMode.ascending), same(profiles));
      }
    });

    test('ties fall back to name, stably', () {
      final profiles = [
        remote('z', name: 'Zulu', subInfo: info(used: 50)),
        remote('a', name: 'Alpha', subInfo: info(used: 50)),
      ];
      final sorted = sortProfiles(profiles, sort: ProfilesSort.trafficUsed, mode: SortMode.descending);
      expect(sorted.map((p) => p.id), ['a', 'z']);
    });
  });

  group('duplicates', () {
    test('link identity ignores fragment and host case, keeps token case', () {
      expect(
        subscriptionLinkIdentity('https://EXAMPLE.com/sub/Token#My VPN'),
        subscriptionLinkIdentity('https://example.com/sub/Token#Other'),
      );
      expect(
        subscriptionLinkIdentity('https://example.com/sub/Token'),
        isNot(subscriptionLinkIdentity('https://example.com/sub/token')),
      );
      expect(subscriptionLinkIdentity('https://example.com/sub/'), subscriptionLinkIdentity('https://example.com/sub'));
    });

    test('remote duplicates group by link, newest kept', () {
      final profiles = [
        remote('old', url: 'https://example.com/sub/t#A', updated: DateTime(2026, 1)),
        remote('new', url: 'https://example.com/sub/t#B', updated: DateTime(2026, 6)),
        remote('other', url: 'https://example.com/sub/other'),
      ];
      final groups = findDuplicateProfiles(profiles);
      expect(groups, hasLength(1));
      expect(groups.single.kind, DuplicateKind.sameLink);
      expect(groups.single.keep.id, 'new');
      expect(groups.single.remove.map((p) => p.id), ['old']);
    });

    test('the active profile is kept even when it is not the newest', () {
      final profiles = [
        remote('active', url: 'https://example.com/sub/t', active: true, updated: DateTime(2026, 1)),
        remote('newer', url: 'https://example.com/sub/t', updated: DateTime(2026, 6)),
      ];
      final groups = findDuplicateProfiles(profiles);
      expect(groups.single.keep.id, 'active');
      expect(groups.single.remove.map((p) => p.id), ['newer']);
    });

    test('local duplicates group by content hash only when hashes are given', () {
      final profiles = [local('a'), local('b'), local('c')];
      expect(findDuplicateProfiles(profiles), isEmpty);
      final groups = findDuplicateProfiles(
        profiles,
        localContentHashes: {'a': profileContentHash('config'), 'b': profileContentHash('config\n')},
      );
      expect(groups, hasLength(1));
      expect(groups.single.kind, DuplicateKind.sameContent);
    });

    test('no duplicates, no groups', () {
      expect(findDuplicateProfiles([remote('a'), local('b')]), isEmpty);
    });
  });

  group('selection arithmetic', () {
    test('toggle adds and removes', () {
      expect(ProfileSelection.toggle({}, 'a'), {'a'});
      expect(ProfileSelection.toggle({'a', 'b'}, 'a'), {'b'});
    });

    test('select all keeps hidden selections, invert does not', () {
      expect(ProfileSelection.selectAll({'hidden'}, ['a', 'b']), {'hidden', 'a', 'b'});
      expect(ProfileSelection.invert({'hidden', 'a'}, ['a', 'b']), {'b'});
    });

    test('prune drops ghosts', () {
      expect(ProfileSelection.prune({'a', 'gone'}, ['a', 'b']), {'a'});
    });
  });

  group('export links', () {
    test('remote links one per line, locals counted as skipped', () {
      final exported = exportProfileLinks([
        remote('a', url: 'https://example.com/a'),
        local('b'),
        remote('c', url: 'https://example.com/c'),
      ]);
      expect(exported.text, 'https://example.com/a\nhttps://example.com/c');
      expect(exported.links, 2);
      expect(exported.skipped, 1);
    });

    test('names summary truncates with a count', () {
      final profiles = [for (var i = 0; i < 8; i++) local('p$i')];
      expect(profileNamesSummary(profiles), 'p0, p1, p2, p3, p4 +3');
      expect(profileNamesSummary(profiles.take(2)), 'p0, p1');
    });
  });
}
