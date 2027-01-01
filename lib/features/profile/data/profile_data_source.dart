import 'package:drift/drift.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/utils/idna.dart';
import 'package:hiddify/utils/utils.dart';

part 'profile_data_source.g.dart';

abstract interface class ProfileDataSource {
  Future<ProfileEntry?> getById(String id);
  Future<ProfileEntry?> getByUrl(String url);
  Future<ProfileEntry?> getByName(String name);
  Future<ProfileEntry?> getActiveProfile();
  Stream<ProfileEntry?> watchActiveProfile();
  Stream<int> watchProfilesCount();
  Stream<List<ProfileEntry>> watchAll({required ProfilesSort sort, required SortMode sortMode});
  Future<void> insert(ProfileEntriesCompanion entry);
  Future<void> edit(String id, ProfileEntriesCompanion entry);

  /// Saves the profiles' places in the user's own order, [byId] giving each one's place.
  Future<void> setSortIndexes(Map<String, int> byId);
  /// Deletes the profile [id]; when it is the active one, the one updated last becomes active.
  Future<void> deleteById(String id);
}

Map<SortMode, OrderingMode> orderMap = {SortMode.ascending: OrderingMode.asc, SortMode.descending: OrderingMode.desc};

@DriftAccessor(tables: [ProfileEntries])
class ProfileDao extends DatabaseAccessor<Db> with _$ProfileDaoMixin, InfraLogger implements ProfileDataSource {
  ProfileDao(super.db);

  @override
  Future<ProfileEntry?> getById(String id) async {
    return await (profileEntries.select()..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  @override
  Future<ProfileEntry?> getByUrl(String url) async {
    // the link itself, not one that only contains it, such as the same with more after it, which is another
    // profile's; ASCII letters in any case, as the LIKE before was. NOCASE folds both sides the same way:
    // SQLite's lower() folds only ASCII while Dart's toLowerCase folds every letter, and a link with another
    // capital letter would not find its own profile. Of those, only the link with the same path and query
    // is the same: a subscription's path and token tell its account, in their own case; only the scheme
    // and the host have none
    final candidates = await (select(
      profileEntries,
    )..where((tbl) => tbl.url.collate(Collate.noCase).equals(url))).get();
    return candidates.where((entry) => entry.url != null && sameSubscriptionLink(entry.url!, url)).firstOrNull;
  }

  @override
  Future<ProfileEntry?> getByName(String name) async {
    return await (select(profileEntries)
          ..where((tbl) => tbl.name.equals(name))
          ..limit(1))
        .getSingleOrNull();
  }

  @override
  Future<ProfileEntry?> getActiveProfile() async {
    return await (profileEntries.select()
          ..where((tbl) => tbl.active.equals(true))
          ..limit(1))
        .getSingleOrNull();
  }

  @override
  Stream<ProfileEntry?> watchActiveProfile() {
    return (profileEntries.select()
          ..where((tbl) => tbl.active.equals(true))
          ..limit(1))
        .watchSingleOrNull()
        .distinct();
  }

  @override
  Stream<int> watchProfilesCount() {
    final count = profileEntries.id.count();
    return (profileEntries.selectOnly()..addColumns([count])).map((exp) => exp.read(count)!).watchSingle().distinct();
  }

  @override
  Stream<List<ProfileEntry>> watchAll({required ProfilesSort sort, required SortMode sortMode}) {
    final manual = sort == ProfilesSort.manual;
    return (profileEntries.select()..orderBy([
          (tbl) => OrderingTerm(expression: tbl.active, mode: OrderingMode.desc),
          (tbl) => OrderingTerm(expression: tbl.pinned, mode: OrderingMode.desc),
          // The user's own order decides where the profiles that have one stand.
          // SQLite puts NULL first in ascending order, so the profiles without a
          // place (added since the last drag, or none dragged yet) are put last
          // explicitly, newest first, which also keeps their order stable.
          if (manual) ...[
            (tbl) => OrderingTerm(expression: tbl.sortIndex, nulls: NullsOrder.last),
            (tbl) => OrderingTerm(expression: tbl.lastUpdate, mode: OrderingMode.desc),
          ] else ...[
            (tbl) {
              final trafficRatio = (tbl.download + tbl.upload) / tbl.total;
              final isExpired = tbl.expire.isSmallerOrEqualValue(DateTime.now());
              return OrderingTerm(
                expression:
                    (trafficRatio.isNull() | trafficRatio.isSmallerThanValue(1)) &
                    (isExpired.isNull() | isExpired.equals(false)),
                mode: OrderingMode.desc,
              );
            },
            switch (sort) {
              ProfilesSort.name => (tbl) => OrderingTerm(expression: tbl.name, mode: orderMap[sortMode]!),
              ProfilesSort.lastUpdate => (tbl) => OrderingTerm(expression: tbl.lastUpdate, mode: orderMap[sortMode]!),
              // expiry and traffic orders are applied in Dart (sortProfiles), where the
              // subscription info is already parsed; the database order is only the tie-break
              ProfilesSort.expiry || ProfilesSort.trafficUsed || ProfilesSort.trafficRemaining => (tbl) => OrderingTerm(
                expression: tbl.lastUpdate,
                mode: OrderingMode.desc,
              ),
              // not reached: the manual order is handled above
              ProfilesSort.manual => (tbl) => OrderingTerm(expression: tbl.sortIndex, nulls: NullsOrder.last),
            },
          ],
        ]))
        .watch();
  }

  @override
  Future<void> insert(ProfileEntriesCompanion entry) async {
    await transaction(() async {
      if (entry.active.present && entry.active.value) {
        await update(profileEntries).write(const ProfileEntriesCompanion(active: Value(false)));
      }
      // a name that is taken gets a number: "Name (2)", "Name (3)", ...; a copy of "Name (2)" is "Name (3)",
      // not "Name (2) (2)"
      var name = entry.name.value;
      if (await getByName(name) != null) {
        // only a number of one digit is taken for such a copy's: "VIP (30)" is a provider's own name, for
        // 30 days say, and its copy is "VIP (30) (2)", not "VIP (31)"
        final match = _copyNumber.firstMatch(name);
        final base = match == null || match.start == 0 ? name : name.substring(0, match.start);
        // the next number after the one the name has, so "Work (2)" never becomes plain "Work"
        var n = match == null || match.start == 0 ? 2 : int.parse(match.group(1)!) + 1;
        do {
          name = '$base ($n)';
          n++;
        } while (await getByName(name) != null);
      }
      await into(profileEntries).insert(entry.copyWith(name: Value(name)));
    });
  }

  /// The number a taken name gets, " (2)".
  static final _numbered = RegExp(r' \((\d+)\)$');
  static final _copyNumber = RegExp(r' \((\d)\)$');

  @override
  Future<void> edit(String id, ProfileEntriesCompanion entry) async {
    await transaction(() async {
      final profile = await (profileEntries.select()..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
      if (profile == null) {
        loggy.info('profile with id : [$id] deleted');
        return;
      }
      if (entry.active.present && entry.active.value) {
        await update(profileEntries).write(const ProfileEntriesCompanion(active: Value(false)));
      }
      // a numbered copy ("Name (2)") keeps its number when its update brings back the name another profile
      // has: the parser names it from the server again, and the two would read the same
      var write = entry;
      if (entry.name.present) {
        final name = entry.name.value;
        if (name != profile.name && profile.name.replaceFirst(_numbered, '') == name) {
          final other =
              await (select(profileEntries)
                    ..where((tbl) => tbl.name.equals(name) & tbl.id.equals(id).not())
                    ..limit(1))
                  .getSingleOrNull();
          if (other != null) write = entry.copyWith(name: Value(profile.name));
        }
      }
      await (update(profileEntries)..where((tbl) => tbl.id.equals(id))).write(write);
    });
  }

  @override
  Future<void> setSortIndexes(Map<String, int> byId) async {
    await batch((batch) {
      for (final MapEntry(key: id, value: index) in byId.entries) {
        batch.update(
          profileEntries,
          ProfileEntriesCompanion(sortIndex: Value(index)),
          where: (tbl) => tbl.id.equals(id),
        );
      }
    });
  }

  @override
  Future<void> deleteById(String id) async {
    await transaction(() async {
      // Read here, not told by the caller: another profile may have become active since the caller looked (it
      // disconnects first, which takes seconds), and two were active then (#3211)
      final wasActive = (await getById(id))?.active ?? false;
      await (delete(profileEntries)..where((tbl) => tbl.id.equals(id))).go();
      if (!wasActive || await getActiveProfile() != null) return;

      final next =
          await (profileEntries.select()
                ..orderBy([(tbl) => OrderingTerm(expression: tbl.lastUpdate, mode: OrderingMode.desc)])
                ..limit(1))
              .getSingleOrNull();
      if (next == null) return;
      await (update(
        profileEntries,
      )..where((tbl) => tbl.id.equals(next.id))).write(const ProfileEntriesCompanion(active: Value(true)));
    });
  }
}
