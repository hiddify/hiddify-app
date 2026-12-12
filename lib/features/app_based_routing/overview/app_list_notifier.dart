import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/app_based_routing/data/app_list_contribution.dart';
import 'package:hiddify/features/app_based_routing/data/selected_data_provider.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_backup.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/model/pkg_flag.dart';
import 'package:hiddify/features/app_based_routing/overview/auto_selection_notifier.dart';
import 'package:hiddify/features/crash_report/data/telegram_report_link.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_list_notifier.g.dart';

/// An app's logo, fetched once per run: the plugin lists every installed app for each lookup. Each logo stays in
/// memory until the app closes, so this is for a few logos, like the routing page's apps row, not for whole lists.
@Riverpod(keepAlive: true)
Future<Uint8List?> appLogo(Ref ref, String packageName) async => (await InstalledApps.getAppInfo(packageName))?.icon;

/// Opens the issues bot in Telegram, started for an app list (`t=a`). Every platform's share sheet uses it; the
/// caller reads its providers before calling, since the sheet can close while this waits.
Future<bool> openAppsBot({required Future<AppInfoEntity> info, required String language}) async {
  final app = await info;
  final link = await telegramReportLinkFor(
    type: TelegramReportType.apps,
    build: app.buildNumber,
    language: language,
    tv: await isAndroidTelevision(),
    release: app.release,
  );
  return UriUtils.tryLaunch(link);
}

@riverpod
class AppList extends _$AppList with AppLogger {
  @override
  Stream<Map<String, int>> build(AppProxyMode? mode) {
    if (mode == null) return Stream.value({});
    final appsInfo = InstalledApps.getInstalledApps(
      excludeSystemApps: false,
      excludeNonLaunchableApps: false,
      detectPlatformType: false,
    );
    return Stream.fromFuture(appsInfo).asyncExpand((appsInfo) {
      final phonePkgs = appsInfo.map((e) => e.packageName).toSet();
      return ref.watch(appProxyDataSourceProvider).watchFilterForDisplay(phonePkgs: phonePkgs, mode: mode).map((
        entryList,
      ) {
        return {for (final entry in entryList) entry.pkgName: entry.flags};
      });
    });
  }

  Future<void> updatePkg(String pkg) async {
    loggy.info('Updationg $pkg status');
    await ref.read(appProxyDataSourceProvider).updatePkg(pkg: pkg, mode: mode!);
  }

  Future<void> clearAll() async {
    loggy.info('Clearing all items');
    await ref.read(appProxyDataSourceProvider).clearAll(mode: mode!);
    await ref.read(Preferences.autoAppsSelectionRegion.notifier).update(null);
    ref.read(autoSelectionIssueProvider.notifier).update(null);
  }

  Future<bool> importClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final input = await Clipboard.getData(Clipboard.kTextPlain).then((value) => value?.text);
      await _importJson(input!);
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.import.success);
      return true;
    } catch (e, st) {
      loggy.warning("error importing from clipboard", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  Future<bool> importFile() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
      if (picked == null) throw Exception('no file picked');
      final bytes = await picked.readAsBytes();
      await _importJson(jsonDecode(utf8.decode(bytes)).toString());
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.import.success);
      return true;
    } catch (e, st) {
      loggy.warning("error importing config options from json file", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  Future<bool> exportClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final json = await _exportJson();
      await Clipboard.setData(ClipboardData(text: json));
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.clipboard.success);
      return true;
    } on PlatformException {
      ref.read(inAppNotificationControllerProvider).showInfoToast(t.common.msg.export.clipboard.contentTooLarge);
      return false;
    } catch (e, st) {
      loggy.warning("error exporting to clipboard", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.export.clipboard.failure);
      return false;
    }
  }

  Future<bool> exportFile() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final json = await _exportJson();
      final bytes = utf8.encode(jsonEncode(json));
      // the picker writes the bytes itself, on every platform
      final outputFile = await FilePicker.saveFile(fileName: 'app-based routing.json', bytes: bytes);
      if (outputFile == null) return false;
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.file.success);
      return true;
    } catch (e, st) {
      loggy.warning("error exporting config options to json file", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.export.file.failure);
      return false;
    }
  }

  /// Opens the issues bot in Telegram ([openAppsBot]), so a user who never wrote to it has its chat to pick when
  /// [shareWithBot] shares the file.
  Future<bool> openIssuesBot() =>
      openAppsBot(info: ref.read(appInfoProvider.future), language: ref.read(localePreferencesProvider).languageCode);

  /// Shares the apps you added to the region's list and the auto picks you removed as one
  /// `hiddify-apps-*.json` file ([AppListContribution]), with an issue-like caption, for the user
  /// to send to the issues bot: no GitHub account, and Telegram is what users here already reach.
  /// The share sheet has already shown both lists, so nothing asks again here.
  Future<bool> shareWithBot({
    required List<String> added,
    required List<String> removed,
    required Map<String, String> names,
  }) async {
    final region = ref.read(ConfigOptions.region);
    final mode = ref.read(Preferences.perAppProxyMode);
    final infoFuture = ref.read(appInfoProvider.future);
    final tvFuture = ref.read(isAndroidTvProvider.future);
    final tempDir = ref.read(appDirectoriesProvider).requireValue.tempDir;
    try {
      final info = await infoFuture;
      final (os, osVersion) = await reportSystem(tv: await tvFuture);
      final contribution = AppListContribution(
        region: region,
        mode: mode,
        added: added,
        removed: removed,
        names: names,
        appVersion: info.version,
        build: info.buildNumber,
        os: os,
        osVersion: osVersion,
        createdAt: DateTime.now(),
      );
      final file = File(p.join(tempDir.path, contribution.fileName));
      await file.writeAsString(contribution.encode(), flush: true);
      return await UriUtils.tryShareFile(file.uri, mimeType: 'application/json', text: contribution.caption());
    } catch (e, st) {
      loggy.warning('sharing the app list with the bot failed: $e', e, st);
      return false;
    }
  }

  /// Opens a new issue for the region's list, filled with the apps you added to it and the auto picks
  /// you removed. The share sheet has already shown both lists, so nothing asks again here.
  Future<void> shareOnGithub({required List<String> added, required List<String> removed}) async {
    final t = ref.read(translationsProvider).requireValue;
    final region = ref.read(ConfigOptions.region);
    final mode = ref.read(Preferences.perAppProxyMode);
    final title = '${region.name} | ${mode.present(t)}';
    final body =
        '```\n${const JsonEncoder.withIndent('  ').convert({'addedPkgs': added, 'removedPkgs': removed})}\n```';
    await UriUtils.tryLaunch(
      Uri.https('github.com', '/hiddify/Android-GFW-Apps/issues/new', {'title': title, 'body': body}),
    );
  }

  Future<void> _importJson(String input) async {
    final backup = PerAppProxyBackup.fromJson((jsonDecode(input) as Map).cast());
    await ref.read(appProxyDataSourceProvider).importPkgs(backup: backup);
  }

  Future<String> _exportJson() async {
    final ds = ref.read(appProxyDataSourceProvider);
    final backup = PerAppProxyBackup(
      include: PerAppProxyBackupMode(
        selected: await ds.getPkgsByFlag(mode: AppProxyMode.include, flag: PkgFlag.userSelection),
        deselected: await ds.getPkgsByFlag(mode: AppProxyMode.include, flag: PkgFlag.forceDeselection),
      ),
      exclude: PerAppProxyBackupMode(
        selected: await ds.getPkgsByFlag(mode: AppProxyMode.exclude, flag: PkgFlag.userSelection),
        deselected: await ds.getPkgsByFlag(mode: AppProxyMode.exclude, flag: PkgFlag.forceDeselection),
      ),
    );
    return const JsonEncoder.withIndent('  ').convert(backup.toJson());
  }
}
