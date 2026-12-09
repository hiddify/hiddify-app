import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_backup.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:uuid/uuid.dart';

part 'desktop_app_list_notifier.g.dart';

/// The desktop list of App-based routing in [mode]: every app with its state, sorted.
@riverpod
class DesktopAppList extends _$DesktopAppList {
  @override
  Stream<List<DesktopAppEntry>> build(AppProxyMode mode) async* {
    final platform = currentDesktopPlatform!;
    final list = await ref.watch(hiddifyAppListProvider.future);
    final installed = await ref.watch(installedDesktopAppsProvider.future);
    final running = ref.watch(runningDesktopProgramsProvider).value ?? const {};
    final source = ref.watch(desktopAppDataSourceProvider);
    yield* Rx.combineLatest3(
      source.watchPicks(mode),
      source.watchEdits(),
      source.watchCustomApps(platform),
      (picks, edits, customApps) => sortDesktopApps(
        DesktopAppCatalog(
          platform: platform,
          list: list,
          customApps: customApps,
          edits: {for (final e in edits) e.appId: e},
          installed: installed,
          running: running,
        ).entries({for (final p in picks) p.appId}),
      ),
    );
  }

  /// The app's box: picks it whole, or unpicks it (partly picked too).
  Future<void> togglePick(DesktopAppEntry app) =>
      ref.read(desktopAppDataSourceProvider).setPicked(mode, app.picked ? app.ids : [app.id], picked: !app.picked);

  /// A program's box in an opened row. Ticking one of an unpicked app picks the app with only that program;
  /// unticking the last ticked one unpicks the app and ticks all its programs again, so picking it next time picks it
  /// whole.
  Future<void> toggleProgram(DesktopAppEntry app, DesktopAppProgramEntry program) async {
    final source = ref.read(desktopAppDataSourceProvider);
    final value = program.program.value;
    final removed = {
      for (final p in app.programs)
        if (!p.ticked) p.program.value,
    };
    if (!app.picked) {
      removed
        ..addAll(app.programs.map((p) => p.program.value))
        ..remove(value);
    } else if (program.ticked) {
      if (app.programs.where((p) => p.ticked).length == 1) {
        await source.setPicked(mode, app.ids, picked: false);
        await source.saveEdit(
          app.id,
          added: [
            for (final p in app.programs)
              if (p.added) p.program,
          ],
          tags: app.origin == DesktopAppOrigin.installed && app.tags.isNotEmpty ? app.tags : null,
        );
        return;
      }
      removed.add(value);
    } else {
      removed.remove(value);
    }
    await source.saveEdit(
      app.id,
      added: [
        for (final p in app.programs)
          if (p.added) p.program,
      ],
      removed: removed.toList(),
      // only an installed app the list lacks has tags of the user's own
      tags: app.origin == DesktopAppOrigin.installed && app.tags.isNotEmpty ? app.tags : null,
    );
    if (!app.picked) await source.setPicked(mode, [app.id], picked: true);
  }

  /// Saves the app's sheet. A new app is the user's own and comes in picked.
  Future<void> save(DesktopAppDraft draft) async {
    final source = ref.read(desktopAppDataSourceProvider);
    final values = {
      for (final p in [...draft.own, ...draft.added]) p.value,
    };
    final removed = draft.removed.where(values.contains).toList();
    final String id;
    if (draft.origin == DesktopAppOrigin.custom) {
      id = draft.id ?? const Uuid().v4();
      await source.saveCustomApp(
        CustomAppEntry(
          id: id,
          name: draft.name,
          platform: currentDesktopPlatform!,
          programs: draft.added,
          tags: draft.tags,
          createdAt: DateTime.now(),
        ),
      );
      await source.saveEdit(id, removed: removed);
    } else {
      id = draft.id!;
      await source.saveEdit(
        id,
        added: draft.added,
        removed: removed,
        tags: draft.origin == DesktopAppOrigin.installed && draft.tags.isNotEmpty ? draft.tags : null,
      );
    }
    await source.setPicked(mode, draft.picked ? [id] : {id, ...draft.ids}, picked: draft.picked);
  }

  /// Deletes one of the user's own apps, with its picks and edits.
  Future<void> delete(String id) => ref.read(desktopAppDataSourceProvider).deleteCustomApp(id);

  /// Unpicks every app in this mode and ticks every program again, so nothing of the old selection lingers; the
  /// programs the user added, their tags and their own apps stay.
  Future<void> clearAll() async {
    final source = ref.read(desktopAppDataSourceProvider);
    await source.clearPicks(mode);
    for (final e in await source.watchEdits().first) {
      if (e.removed.isNotEmpty) await source.saveEdit(e.appId, added: e.added, tags: e.tags);
    }
  }

  /// Every pick in both modes, the user's own apps (of every platform) and their edits.
  Future<String> exportJson() async {
    final source = ref.read(desktopAppDataSourceProvider);
    return DesktopAppBackup(
      picks: {
        for (final m in AppProxyMode.values) m: [for (final p in await source.watchPicks(m).first) p.appId],
      },
      custom: [for (final platform in DesktopPlatform.values) ...await source.watchCustomApps(platform).first],
      edits: await source.watchEdits().first,
    ).encode();
  }

  /// Replaces the picks of both modes with the file's, and adds its apps and edits.
  Future<void> importJson(String input) async {
    final backup = DesktopAppBackup.decode(input);
    final source = ref.read(desktopAppDataSourceProvider);
    for (final c in backup.custom) {
      await source.saveCustomApp(c);
    }
    for (final e in backup.edits) {
      await source.saveEdit(e.appId, added: e.added, removed: e.removed, tags: e.tags);
    }
    for (final m in AppProxyMode.values) {
      await source.clearPicks(m);
      await source.setPicked(m, backup.picks[m] ?? const [], picked: true);
    }
  }

  Future<void> importClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    final toast = ref.read(inAppNotificationControllerProvider);
    try {
      final input = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      await importJson(input ?? '');
      toast.showSuccessToast(t.common.msg.import.success);
    } catch (e) {
      toast.showErrorToast(t.common.msg.import.failure);
    }
  }

  Future<void> importFile() async {
    final t = ref.read(translationsProvider).requireValue;
    final toast = ref.read(inAppNotificationControllerProvider);
    try {
      final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
      if (picked == null) return;
      await importJson(utf8.decode(await picked.readAsBytes()));
      toast.showSuccessToast(t.common.msg.import.success);
    } catch (e) {
      toast.showErrorToast(t.common.msg.import.failure);
    }
  }

  Future<void> exportClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    final toast = ref.read(inAppNotificationControllerProvider);
    try {
      await Clipboard.setData(ClipboardData(text: await exportJson()));
      toast.showSuccessToast(t.common.msg.export.clipboard.success);
    } catch (e) {
      toast.showErrorToast(t.common.msg.export.clipboard.failure);
    }
  }

  Future<void> exportFile() async {
    final t = ref.read(translationsProvider).requireValue;
    final toast = ref.read(inAppNotificationControllerProvider);
    try {
      final saved = await FilePicker.saveFile(
        fileName: 'app-based routing.json',
        bytes: utf8.encode(await exportJson()),
      );
      if (saved != null) toast.showSuccessToast(t.common.msg.export.file.success);
    } catch (e) {
      toast.showErrorToast(t.common.msg.export.file.failure);
    }
  }
}
