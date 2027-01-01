import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/profile/data/profile_data_source.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';

void main() {
  late Db db;
  late ProfileDao dao;

  setUp(() {
    db = Db(NativeDatabase.memory());
    dao = ProfileDao(db);
  });
  tearDown(() => db.close());

  ProfileEntriesCompanion entry(String id, {String name = 'Sub', String? url}) => ProfileEntriesCompanion.insert(
    id: id,
    type: ProfileType.remote,
    active: true,
    name: name,
    url: Value(url),
    lastUpdate: DateTime(2026),
  );

  Future<List<String>> activeIds() async =>
      [for (final p in await db.select(db.profileEntries).get()) if (p.active) p.id];

  group('deleting', () {
    setUp(() async {
      for (final (i, id) in ['a', 'b', 'c'].indexed) {
        await dao.insert(entry(id, name: id).copyWith(lastUpdate: Value(DateTime(2026, 1, 3 - i))));
      }
    });

    test('the active profile makes the one updated last active', () async {
      await dao.deleteById('c');
      expect(await activeIds(), ['a']);
    });

    // #3211: two were active when another one was chosen while the deletion waited for the disconnect
    test('a profile that is no longer active leaves the one active now', () async {
      await dao.edit('b', const ProfileEntriesCompanion(active: Value(true)));
      await dao.deleteById('c');
      expect(await activeIds(), ['b']);
    });

    test('the last profile leaves none', () async {
      for (final id in ['a', 'b', 'c']) {
        await dao.deleteById(id);
      }
      expect(await activeIds(), isEmpty);
    });
  });

  Future<String> nameOf(String id) async => (await dao.getById(id))!.name;

  // hiddify-app#2908: a copy of a profile is named as the user expects, not with random digits
  test('a name that is taken gets the next number', () async {
    await dao.insert(entry('a'));
    await dao.insert(entry('b'));
    await dao.insert(entry('c'));
    expect([await nameOf('a'), await nameOf('b'), await nameOf('c')], ['Sub', 'Sub (2)', 'Sub (3)']);
  });

  test('a copy of a numbered profile gets the next number, not a second one', () async {
    await dao.insert(entry('a'));
    await dao.insert(entry('b'));
    await dao.insert(entry('c', name: 'Sub (2)'));
    expect(await nameOf('c'), 'Sub (3)');
  });

  test("a number of the provider's own in brackets is not counted on", () async {
    for (final name in ['VIP (30)', 'Sub (20261226123456789012)']) {
      await dao.insert(entry('$name a', name: name));
      await dao.insert(entry('$name b', name: name));
      expect(await nameOf('$name b'), '$name (2)');
    }
  });

  test('a taken numbered name stays numbered when its plain name is free', () async {
    await dao.insert(entry('a', name: 'Work (2)'));
    await dao.insert(entry('b', name: 'Work (2)'));
    expect(await nameOf('a'), 'Work (2)');
    expect(await nameOf('b'), 'Work (3)');
  });

  test('a numbered copy keeps its number when its update brings back the taken name', () async {
    await dao.insert(entry('a'));
    await dao.insert(entry('b'));
    await dao.edit('b', const ProfileEntriesCompanion(name: Value('Sub')));
    expect(await nameOf('b'), 'Sub (2)');
    await dao.edit('b', const ProfileEntriesCompanion(name: Value('Other')));
    expect(await nameOf('b'), 'Other');
  });

  test('a link finds its profile with a capital letter that is not ASCII', () async {
    await dao.insert(entry('a', url: 'https://example.com/Ü'));
    expect((await dao.getByUrl('https://example.com/Ü'))?.id, 'a');
  });

  test('a free name is kept as it is', () async {
    await dao.insert(entry('a'));
    await dao.insert(entry('b', name: 'Other'));
    expect(await nameOf('b'), 'Other');
  });

  test('a link finds its own profile, not one whose link only contains it', () async {
    await dao.insert(entry('longer', url: 'https://example.com/sub?user=2'));
    expect(await dao.getByUrl('https://example.com/sub'), isNull);
    await dao.insert(entry('exact', url: 'https://example.com/sub'));
    expect((await dao.getByUrl('https://example.com/sub'))?.id, 'exact');
  });

  test('a link finds its profile with the host in any letter case', () async {
    await dao.insert(entry('a', url: 'https://Example.com/Sub'));
    expect((await dao.getByUrl('HTTPS://example.COM/Sub'))?.id, 'a');
  });

  test('a link whose path differs only in letter case is another subscription', () async {
    await dao.insert(entry('a', url: 'https://example.com/sub/AbC123'));
    expect(await dao.getByUrl('https://example.com/sub/abc123'), isNull);
    await dao.insert(entry('b', name: 'Other', url: 'https://example.com/sub/abc123'));
    expect((await dao.getByUrl('https://example.com/sub/abc123'))?.id, 'b');
    expect((await dao.getByUrl('https://example.com/sub/AbC123'))?.id, 'a');
  });
}
