import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hiddify/core/db/provider/db_providers.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_source.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_rules.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/data/hiddify_app_list_repository.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';

part 'desktop_app_data_providers.g.dart';

/// This computer's platform, or null on Android and iOS.
DesktopPlatform? get currentDesktopPlatform => PlatformUtils.isWindows
    ? DesktopPlatform.windows
    : PlatformUtils.isMacOS
    ? DesktopPlatform.macos
    : PlatformUtils.isLinux
    ? DesktopPlatform.linux
    : null;

/// Where app-geo publishes the compiled lists: its dist branch (tool/app_list/FORMAT.md). For now the fork that
/// builds them; it moves to hiddify/app-geo once that repository takes the build.
const hiddifyAppListBase = 'https://raw.githubusercontent.com/veto9292/app-geo/dist';

String hiddifyAppListUrl(DesktopPlatform platform) => '$hiddifyAppListBase/${platform.name}.json';

/// iOS's list, in the same format: each app's sites and IP addresses, compiled from its rule sets and edits, which
/// iOS App-based routing shows and routes by.
const hiddifyIosAppListUrl = '$hiddifyAppListBase/ios.json';

@Riverpod(keepAlive: true)
DesktopAppDataSource desktopAppDataSource(Ref ref) => DesktopAppDao(ref.watch(dbProvider));

@Riverpod(keepAlive: true)
HiddifyAppListRepository hiddifyAppListRepository(Ref ref) {
  final platform = currentDesktopPlatform!;
  return HiddifyAppListRepositoryImpl(
    loadBundled: () => rootBundle.loadString('assets/app_list/${platform.name}.json'),
    cacheFile: File('${ref.watch(appDirectoriesProvider).requireValue.workingDir.path}/app_list.json'),
    download: () async => (await ref.read(httpClientProvider).get<String>(hiddifyAppListUrl(platform))).data!,
    dataSource: ref.watch(desktopAppDataSourceProvider),
    platform: platform,
  );
}

/// Hiddify's app list in use on this computer.
@Riverpod(keepAlive: true)
Future<HiddifyAppList> hiddifyAppList(Ref ref) => ref.watch(hiddifyAppListRepositoryProvider).current();

final _scanner = DesktopAppScanner.forPlatform();

/// The apps installed on this computer. Scanned once, then again each time the desktop list opens.
@Riverpod(keepAlive: true)
Future<List<DesktopApp>> installedDesktopApps(Ref ref) async => await _scanner?.scan() ?? const [];

/// Full paths of the programs running now, every few seconds while the list shows them.
@riverpod
Stream<Set<String>> runningDesktopPrograms(Ref ref) async* {
  final scanner = _scanner;
  if (scanner == null) return;
  while (true) {
    yield (await scanner.runningPrograms()).keys.toSet();
    await Future<void>.delayed(const Duration(seconds: 3));
  }
}

/// The icons of the installed apps, by icon source: loaded together once the scan is in.
@Riverpod(keepAlive: true)
Future<Map<String, Uint8List>> desktopAppIcons(Ref ref) async {
  final apps = await ref.watch(installedDesktopAppsProvider.future);
  return await _scanner?.icons(apps.map((a) => a.iconSource).nonNulls) ?? const {};
}

/// An installed app's icon as PNG, or null.
@Riverpod(keepAlive: true)
Future<Uint8List?> desktopAppIcon(Ref ref, String iconSource) async => _scanner?.icon(iconSource);

/// The route rules desktop App-based routing adds at connect; none on Android and iOS, where it is native.
@Riverpod(keepAlive: true)
Stream<List<Rule>> desktopAppRouteRules(Ref ref) async* {
  final platform = currentDesktopPlatform;
  final mode = ref.watch(Preferences.perAppProxyModeInUse);
  if (platform == null || mode == null) {
    yield const [];
    return;
  }
  final list = await ref.watch(hiddifyAppListProvider.future);
  final source = ref.watch(desktopAppDataSourceProvider);
  // any change to picks, edits or custom apps builds the rules again
  yield* Rx.combineLatest3(
    source.watchPicks(mode),
    source.watchEdits(),
    source.watchCustomApps(platform),
    (picks, edits, customApps) => (picks: {for (final p in picks) p.appId}, edits: edits, customApps: customApps),
  ).asyncMap((s) async {
    // only a picked installed app the list lacks needs the scan
    final custom = {for (final c in s.customApps) c.id};
    final needsScan = s.picks.any((id) => list.byId(id) == null && !custom.contains(id));
    final catalog = DesktopAppCatalog(
      platform: platform,
      list: list,
      customApps: s.customApps,
      edits: {for (final e in s.edits) e.appId: e},
      installed: needsScan ? await ref.read(installedDesktopAppsProvider.future) : const [],
    );
    return desktopAppRules(mode, catalog, s.picks);
  });
}
