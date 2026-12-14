import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/bottom_sheets/widgets/quick_settings_modal.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/app_based_routing/model/app_package_info.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_contribution.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_draft.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_share_modal.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_share_sheet.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_sheet.dart';
import 'package:hiddify/features/connection/widget/connection_health_sheet.dart';
import 'package:hiddify/features/log/overview/logs_modals.dart';
import 'package:hiddify/features/profile/add/add_profile_modal.dart';
import 'package:hiddify/features/profile/overview/profiles_modal.dart';
import 'package:hiddify/utils/link_parsers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bottom_sheets_notifier.g.dart';

@riverpod
class BottomSheetsNotifier extends _$BottomSheetsNotifier {
  @override
  void build() {}

  Future<T?> _show<T>({required Widget child, required bool isScrollControlled, bool enableDrag = true}) async {
    final context = rootNavKey.currentContext;
    if (context == null) return null;
    // ref.read(popupCountNotifierProvider.notifier).increase();
    // showModalBottomSheet also gives the dimmed layer behind the sheet its screen reader label and hint
    return await showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      constraints: BottomSheetConst.boxConstraints,
      isScrollControlled: isScrollControlled,
      enableDrag: enableDrag,
      builder: (context) => ClipRRect(
        borderRadius: BottomSheetConst.borderRadius,
        child: Material(
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: child,
          ),
        ),
      ),
    ).then((value) {
      // ref.read(popupCountNotifierProvider.notifier).decrease();
      return value;
    });
  }

  /// The host the deep link would actually fetch from, for the confirmation
  /// message. [url] is the deep link itself (`hiddify://import/?url=...`), so
  /// its own host is always `import` — unwrap it to the subscription link first.
  String _deepLinkHost(String url) {
    final target = LinkParser.parse(url)?.url ?? url;
    final host = Uri.tryParse(target)?.host ?? '';
    return host.isNotEmpty ? host : target;
  }

  Future<void> showAddProfile({String? url, bool triggeredByDeepLink = false}) async {
    if (url != null && triggeredByDeepLink) {
      // Preventing Zero-click SSRF
      final t = ref.watch(translationsProvider).requireValue;
      final isConfirmed = await ref
          .read(dialogNotifierProvider.notifier)
          .showConfirmation(
            title: t.dialogs.confirmation.addProfileByDeepLinkWarning.title,
            message: t.dialogs.confirmation.addProfileByDeepLinkWarning.message(host: _deepLinkHost(url)),
          );
      if (isConfirmed) {
        await _show(isScrollControlled: true, child: AddProfileModal(url: url));
      }
    } else {
      await _show(isScrollControlled: true, child: AddProfileModal(url: url));
    }
  }

  Future<void> showProfilesOverview() async => await _show(isScrollControlled: true, child: const ProfilesModal());

  Future<void> showQuickSettings() async => await _show(isScrollControlled: false, child: const QuickSettingsModal());

  Future<void> showLogsShare() async => await _show(isScrollControlled: false, child: const LogsShareModal());

  Future<void> showLogsRecent() async => await _show(isScrollControlled: false, child: const LogsRecentModal());

  Future<void> showConnectionHealth() async =>
      await _show(isScrollControlled: true, child: const ConnectionHealthSheet());

  Future<void> showAppListShare({
    required List<String> added,
    required List<String> removed,
    required Map<String, AppPackageInfo> apps,
  }) async => await _show(
    isScrollControlled: true,
    child: AppListShareModal(added: added, removed: removed, apps: apps),
  );

  /// Desktop App-based routing: where a program comes from, Browse or Type a name.
  Future<DesktopProgramSource?> showDesktopProgramSource({required String title}) =>
      _show<DesktopProgramSource>(isScrollControlled: false, child: DesktopProgramSourceSheet(title: title));

  /// Desktop App-based routing: what Share sends to Hiddify's app list, before it leaves.
  Future<void> showDesktopAppShare(DesktopAppContribution contribution) =>
      _show<void>(isScrollControlled: true, child: DesktopAppShareSheet(contribution: contribution));

  /// Desktop App-based routing: one app's sheet, to edit it or to add a new one.
  Future<void> showDesktopApp({
    required AppProxyMode mode,
    required DesktopAppDraft draft,
    DesktopAppEntry? app,
    String? note,
  }) => _show<void>(
    isScrollControlled: true,
    // a drag would close a new app without its question (a drag pops past PopScope)
    enableDrag: !draft.isNew,
    child: DesktopAppSheet(mode: mode, initial: draft, app: app, note: note),
  );
}
