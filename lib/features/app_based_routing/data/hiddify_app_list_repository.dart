import 'dart:io';

import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:uuid/uuid.dart';

/// Keeps the copy of Hiddify's app list in use. The cache file is always the list the user's picks were made
/// against; a newer list (downloaded, or bundled with a newer app) is merged into the picks before it replaces the
/// cache, so nothing picked is lost:
/// - a picked or edited app the new list dropped becomes a custom app with the same programs;
/// - an edit the new list absorbed (an added program it now has, a removed one it no longer has) is dropped.
abstract interface class HiddifyAppListRepository {
  /// The list in use; a bundled list newer than the cache (after an app update) is merged in first.
  Future<HiddifyAppList> current();

  /// Downloads the published list; returns it when it was newer and is now in use, null when the copy in use is
  /// already as new. A failed or broken download throws and leaves the copy in use as it was.
  Future<HiddifyAppList?> refresh();
}

class HiddifyAppListRepositoryImpl with InfraLogger implements HiddifyAppListRepository {
  HiddifyAppListRepositoryImpl({
    required this.loadBundled,
    required this.cacheFile,
    required this.download,
    required this.dataSource,
    required this.platform,
    Uuid uuid = const Uuid(),
    DateTime Function()? now,
  }) : _uuid = uuid,
       _now = now ?? DateTime.now;

  /// The list bundled with the app (`assets/app_list/<platform>.json`).
  final Future<String> Function() loadBundled;
  final File cacheFile;

  /// Fetches the published list; throws when it can't.
  final Future<String> Function() download;
  final DesktopAppDataSource dataSource;
  final DesktopPlatform platform;
  final Uuid _uuid;
  final DateTime Function() _now;

  @override
  Future<HiddifyAppList> current() async {
    final cached = await _readCache();
    final bundled = HiddifyAppList.parse(await loadBundled(), platform);
    if (cached == null) {
      await _writeCache(bundled);
      return bundled;
    }
    if (bundled.version <= cached.version) return cached;
    await applyNewList(cached, bundled);
    await _writeCache(bundled);
    return bundled;
  }

  @override
  Future<HiddifyAppList?> refresh() async {
    final next = HiddifyAppList.parse(await download(), platform);
    final inUse = await current();
    if (next.version <= inUse.version) return null;
    await applyNewList(inUse, next);
    await _writeCache(next);
    return next;
  }

  /// Merges a newer list into the stored picks and edits; see the class comment.
  Future<void> applyNewList(HiddifyAppList old, HiddifyAppList next) async {
    for (final id in await dataSource.referencedAppIds()) {
      final gone = old.byId(id);
      if (gone == null || next.byId(id) != null) continue;
      loggy.info('app list dropped "$id"; keeping it as a custom app');
      await dataSource.adoptAsCustomApp(
        listId: id,
        app: CustomAppEntry(
          id: _uuid.v4(),
          name: gone.name,
          platform: platform,
          programs: gone.programs,
          tags: gone.tags,
          createdAt: _now(),
        ),
      );
    }
    for (final edit in await dataSource.watchEdits().first) {
      final app = next.byId(edit.appId);
      if (app == null) continue;
      final has = {for (final p in app.programs) _key(p.value)};
      final added = [
        for (final p in edit.added)
          if (!(p.kind == ProgramKind.name && has.contains(_key(p.value)))) p,
      ];
      final removed = [
        for (final v in edit.removed)
          if (has.contains(_key(v))) v,
      ];
      if (added.length == edit.added.length && removed.length == edit.removed.length) continue;
      await dataSource.saveEdit(edit.appId, added: added, removed: removed, tags: edit.tags);
    }
  }

  /// Windows matches program names in any case; the other platforms don't.
  String _key(String value) => platform == DesktopPlatform.windows ? value.toLowerCase() : value;

  Future<HiddifyAppList?> _readCache() async {
    if (!await cacheFile.exists()) return null;
    try {
      return HiddifyAppList.parse(await cacheFile.readAsString(), platform);
    } catch (e, st) {
      loggy.warning('cached app list is broken, using the bundled one', e, st);
      return null;
    }
  }

  /// Written beside and renamed over, so a crash never leaves half a file.
  Future<void> _writeCache(HiddifyAppList list) async {
    await cacheFile.parent.create(recursive: true);
    final tmp = File('${cacheFile.path}.tmp');
    await tmp.writeAsString(list.source);
    await tmp.rename(cacheFile.path);
  }
}
