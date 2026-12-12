import 'package:drift/drift.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/utils/custom_loggers.dart';

part 'desktop_app_data_source.g.dart';

/// Desktop App-based routing's stored state: picks per mode, the user's edits of apps that aren't theirs, and the
/// apps they made. What an app's programs are comes from Hiddify's app list, the scan or the custom app, and is
/// resolved at connect.
abstract interface class DesktopAppDataSource {
  Stream<List<AppPickEntry>> watchPicks(AppProxyMode mode);
  Future<void> setPicked(AppProxyMode mode, Iterable<String> appIds, {required bool picked});
  Future<int> clearPicks(AppProxyMode mode);
  Future<Set<String>> referencedAppIds();
  Stream<List<AppEditEntry>> watchEdits();
  Future<void> saveEdit(String appId, {List<DesktopAppProgram> added, List<String> removed, List<String>? tags});
  Future<int> resetEdit(String appId);
  Stream<List<CustomAppEntry>> watchCustomApps(DesktopPlatform platform);
  Future<void> saveCustomApp(CustomAppEntry app);
  Future<void> deleteCustomApp(String id);
  Future<void> moveApp(String from, String to);
  Future<void> adoptAsCustomApp({required String listId, required CustomAppEntry app});
}

@DriftAccessor(tables: [CustomAppEntries, AppEditEntries, AppPickEntries])
class DesktopAppDao extends DatabaseAccessor<Db>
    with _$DesktopAppDaoMixin, InfraLogger
    implements DesktopAppDataSource {
  DesktopAppDao(super.db);

  // ---------- picks ----------

  @override
  Stream<List<AppPickEntry>> watchPicks(AppProxyMode mode) =>
      (select(appPickEntries)..where((t) => t.mode.equalsValue(mode))).watch();

  /// Picks or unpicks [appIds] in [mode]. Picking an app already picked keeps its first time.
  @override
  Future<void> setPicked(AppProxyMode mode, Iterable<String> appIds, {required bool picked}) => transaction(() async {
    final ids = appIds.toSet();
    if (ids.isEmpty) return;
    if (!picked) {
      await (delete(appPickEntries)..where((t) => t.mode.equalsValue(mode) & t.appId.isIn(ids))).go();
      return;
    }
    final now = DateTime.now();
    await batch((b) {
      for (final id in ids) {
        b.insert(
          appPickEntries,
          AppPickEntriesCompanion.insert(mode: mode, appId: id, pickedAt: now),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
  });

  /// Unpicks every app in [mode]; edits and custom apps stay.
  @override
  Future<int> clearPicks(AppProxyMode mode) => (delete(appPickEntries)..where((t) => t.mode.equalsValue(mode))).go();

  /// The ids that a pick (in either mode) or an edit refers to.
  @override
  Future<Set<String>> referencedAppIds() async => {
    for (final p in await select(appPickEntries).get()) p.appId,
    for (final e in await select(appEditEntries).get()) e.appId,
  };

  // ---------- edits ----------

  @override
  Stream<List<AppEditEntry>> watchEdits() => select(appEditEntries).watch();

  /// Saves the user's changes to an app that isn't theirs. With nothing added, nothing removed and no tags of its
  /// own, the row goes: the app is as the list (or the scan) has it.
  @override
  Future<void> saveEdit(
    String appId, {
    List<DesktopAppProgram> added = const [],
    List<String> removed = const [],
    List<String>? tags,
  }) async {
    final addedSet = added.toSet().toList();
    final removedSet = removed.toSet().toList();
    if (addedSet.isEmpty && removedSet.isEmpty && tags == null) {
      await resetEdit(appId);
      return;
    }
    await into(appEditEntries).insertOnConflictUpdate(
      AppEditEntriesCompanion.insert(
        appId: appId,
        added: addedSet,
        removed: removedSet,
        tags: Value(tags),
        editedAt: DateTime.now(),
      ),
    );
  }

  /// Drops the user's changes: Reset on an app of Hiddify's list.
  @override
  Future<int> resetEdit(String appId) => (delete(appEditEntries)..where((t) => t.appId.equals(appId))).go();

  // ---------- custom apps ----------

  @override
  Stream<List<CustomAppEntry>> watchCustomApps(DesktopPlatform platform) =>
      (select(customAppEntries)..where((t) => t.platform.equalsValue(platform))).watch();

  @override
  Future<void> saveCustomApp(CustomAppEntry app) => into(customAppEntries).insertOnConflictUpdate(app);

  /// Deletes a custom app with its picks in both modes.
  @override
  Future<void> deleteCustomApp(String id) => transaction(() async {
    await (delete(appPickEntries)..where((t) => t.appId.equals(id))).go();
    await (delete(appEditEntries)..where((t) => t.appId.equals(id))).go();
    await (delete(customAppEntries)..where((t) => t.id.equals(id))).go();
  });

  // ---------- ids that change ----------

  /// Moves picks and edits from [from] to [to]: an installed app that Hiddify's list now covers, or a scan key that
  /// changed. Where [to] already has its own pick or edit, that one wins and [from]'s is dropped.
  @override
  Future<void> moveApp(String from, String to) => transaction(() async {
    if (from == to) return;
    for (final mode in AppProxyMode.values) {
      final picked = await (select(
        appPickEntries,
      )..where((t) => t.mode.equalsValue(mode) & t.appId.equals(from))).getSingleOrNull();
      if (picked == null) continue;
      await into(appPickEntries).insert(picked.copyWith(appId: to), mode: InsertMode.insertOrIgnore);
    }
    await (delete(appPickEntries)..where((t) => t.appId.equals(from))).go();
    final edit = await (select(appEditEntries)..where((t) => t.appId.equals(from))).getSingleOrNull();
    if (edit != null) {
      await into(appEditEntries).insert(edit.copyWith(appId: to), mode: InsertMode.insertOrIgnore);
      await resetEdit(from);
    }
  });

  /// Turns an app that Hiddify's list dropped into a custom app with the same programs, so a pick keeps working:
  /// the new custom app takes over the pick under its own id, and the edit is folded into its programs.
  @override
  Future<void> adoptAsCustomApp({required String listId, required CustomAppEntry app}) => transaction(() async {
    final edit = await (select(appEditEntries)..where((t) => t.appId.equals(listId))).getSingleOrNull();
    final programs = [
      for (final p in app.programs)
        if (!(edit?.removed.contains(p.value) ?? false)) p,
      ...?edit?.added,
    ];
    await into(customAppEntries).insertOnConflictUpdate(app.copyWith(programs: programs.toSet().toList()));
    await resetEdit(listId);
    await moveApp(listId, app.id);
  });
}
