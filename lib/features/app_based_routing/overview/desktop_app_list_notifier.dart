import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';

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
  /// unticking the last ticked one unpicks the app and keeps its other programs as they were.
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
}
