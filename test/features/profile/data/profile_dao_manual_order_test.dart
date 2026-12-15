import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/profile/data/profile_data_source.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';

void main() {
  late Db db;
  late ProfileDao dao;

  setUp(() {
    db = Db(NativeDatabase.memory());
    dao = ProfileDao(db);
  });
  tearDown(() => db.close());

  Future<void> add(String id, {required DateTime updated, bool active = false}) => db
      .into(db.profileEntries)
      .insert(
        ProfileEntriesCompanion.insert(id: id, type: ProfileType.remote, active: active, name: id, lastUpdate: updated),
      );

  Future<List<String>> manualOrder() async =>
      (await dao.watchAll(sort: ProfilesSort.manual, sortMode: SortMode.ascending).first).map((e) => e.id).toList();

  test('profiles added after the user reordered come after the ordered ones', () async {
    await add('A', updated: DateTime(2026, 1));
    await add('B', updated: DateTime(2026, 2));
    await add('C', updated: DateTime(2026, 3));
    await dao.setSortIndexes({'C': 0, 'A': 1, 'B': 2});

    await add('new', updated: DateTime(2026, 4));

    expect(await manualOrder(), ['C', 'A', 'B', 'new']);
  });

  test('without any order saved, the manual order is the newest first', () async {
    await add('A', updated: DateTime(2026, 1));
    await add('C', updated: DateTime(2026, 3));
    await add('B', updated: DateTime(2026, 2));

    expect(await manualOrder(), ['C', 'B', 'A']);
  });

  test('the active profile stays first in the manual order', () async {
    await add('A', updated: DateTime(2026, 1));
    await add('B', updated: DateTime(2026, 2), active: true);
    await dao.setSortIndexes({'A': 0});

    expect(await manualOrder(), ['B', 'A']);
  });

  test('saving the order changes only the sort index', () async {
    await add('A', updated: DateTime(2026, 1), active: true);
    await dao.setSortIndexes({'A': 5});

    final row = await (db.select(db.profileEntries)..where((t) => t.id.equals('A'))).getSingle();
    expect(row.sortIndex, 5);
    expect(row.active, isTrue);
    expect(row.name, 'A');
  });

  test('an unknown id is ignored', () async {
    await add('A', updated: DateTime(2026, 1));
    await dao.setSortIndexes({'gone': 0});
    expect(await manualOrder(), ['A']);
  });
}

