// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('downgrade', () {
    test('a database from a newer version is refused and left alone', () async {
      final schema = await verifier.schemaAt(GeneratedHelper.versions.last);
      schema.rawDatabase.userVersion = 99;

      final db = Db(NativeDatabase.opened(schema.rawDatabase));
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(isA<DbNewerThanAppException>()),
      );
      expect(schema.rawDatabase.userVersion, 99);
    });

    test('upgrades again after an older app lowered the version', () async {
      // An older app keeps the newer columns but writes its own lower version.
      final schema = await verifier.schemaAt(GeneratedHelper.versions.last);
      schema.rawDatabase.userVersion = 5;
      final db = Db(schema.newConnection());
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    });

    // Whichever version an older app lowered it to, every step from there on
    // must take the newer columns that are already in place.
    for (final lowered in GeneratedHelper.versions.skip(1)) {
      test('upgrades a current database lowered to v$lowered', () async {
        final schema = await verifier.schemaAt(GeneratedHelper.versions.last);
        schema.rawDatabase.userVersion = lowered;
        final db = Db(schema.newConnection());
        await verifier.migrateAndValidate(db, db.schemaVersion);
        await db.close();
      });
    }

    test('upgrades a v4 database that has both test_url and profile_override (#2078)', () async {
      final schema = await verifier.schemaAt(4);
      schema.rawDatabase.execute(
        'ALTER TABLE profile_entries ADD COLUMN profile_override TEXT',
      );
      final db = Db(schema.newConnection());
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    });

    test('upgrades a v4 database that has profile_override but no test_url', () async {
      final schema = await verifier.schemaAt(4);
      schema.rawDatabase.execute(
        'ALTER TABLE profile_entries RENAME COLUMN test_url TO profile_override',
      );
      final db = Db(schema.newConnection());
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    });
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = Db(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // The following template shows how to write tests ensuring your migrations
  // preserve existing data.
  // Testing this can be useful for migrations that change existing columns
  // (e.g. by alterating their type or constraints). Migrations that only add
  // tables or columns typically don't need these advanced tests. For more
  // information, see https://drift.simonbinder.eu/migrations/tests/#verifying-data-integrity
  // TODO: This generated template shows how these tests could be written. Adopt
  // it to your own needs when testing migrations with data integrity.
  test('migration from v1 to v2 does not corrupt data', () async {
    // Add data to insert into the old database, and the expected rows after the
    // migration.
    // TODO: Fill these lists
    final oldProfileEntriesData = <v1.ProfileEntriesData>[];
    final expectedNewProfileEntriesData = <v2.ProfileEntriesData>[];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: Db.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.profileEntries, oldProfileEntriesData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewProfileEntriesData,
          await newDb.select(newDb.profileEntries).get(),
        );
      },
    );
  });

  test('v7 to v8 keeps profiles and Android picks, and adds the empty desktop tables', () async {
    final schema = await verifier.schemaAt(7);
    schema.rawDatabase.execute(
      "INSERT INTO profile_entries (id, type, active, name, last_update, pinned) "
      "VALUES ('p1', 'remote', 1, 'Home', '2026-12-07T00:00:00.000', 0)",
    );
    schema.rawDatabase.execute(
      "INSERT INTO app_proxy_entries (mode, pkg_name, flags) "
      "VALUES ('exclude', 'org.telegram.messenger', 1)",
    );
    final db = Db(schema.newConnection());
    await verifier.migrateAndValidate(db, 8);
    expect((await db.select(db.profileEntries).get()).single.name, 'Home');
    expect(
      (await db.select(db.appProxyEntries).get()).single.pkgName,
      'org.telegram.messenger',
    );
    expect(await db.select(db.customAppEntries).get(), isEmpty);
    expect(await db.select(db.appEditEntries).get(), isEmpty);
    expect(await db.select(db.appPickEntries).get(), isEmpty);
    await db.close();
  });

  group('_columnExists-backed migrations', () {
    test('migration from v3 to v4 adds test_url when missing', () async {
      final schema = await verifier.schemaAt(3);
      addTearDown(() => schema.rawDatabase.close());

      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      final oldColumns = await oldDb
          .customSelect('PRAGMA table_info(profile_entries);')
          .get();

      expect(
        oldColumns.where((row) => row.data['name'] == 'test_url'),
        isEmpty,
      );
      await oldDb.close();

      final migratedDb = Db(schema.newConnection());
      await verifier.migrateAndValidate(migratedDb, 4);
      await migratedDb.close();

      final newDb = v4.DatabaseAtV4(schema.newConnection());
      final newColumns = await newDb
          .customSelect('PRAGMA table_info(profile_entries);')
          .get();
      expect(
        newColumns.where((row) => row.data['name'] == 'test_url'),
        hasLength(1),
      );
      await newDb.close();
    });

    test(
      'migration from v3 to v4 skips adding test_url when it already exists',
      () async {
        final schema = await verifier.schemaAt(3);
        addTearDown(() => schema.rawDatabase.close());

        schema.rawDatabase.execute(
          'ALTER TABLE profile_entries ADD COLUMN test_url TEXT NULL;',
        );

        final migratedDb = Db(schema.newConnection());
        await verifier.migrateAndValidate(migratedDb, 4);
        await migratedDb.close();

        final newDb = v4.DatabaseAtV4(schema.newConnection());
        final newColumns = await newDb
            .customSelect('PRAGMA table_info(profile_entries);')
            .get();
        expect(
          newColumns.where((row) => row.data['name'] == 'test_url'),
          hasLength(1),
        );
        await newDb.close();
      },
    );
  });
}
