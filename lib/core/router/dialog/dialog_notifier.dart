import 'package:hiddify/core/preferences/actions_at_closing.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/widgets/action_at_closing_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/admin_bg_service_dialogs.dart';
import 'package:hiddify/core/router/dialog/widgets/chain_license_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/confirmation_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/custom_alert_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/deep_search_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/experimental_feature_notice.dart';
import 'package:hiddify/core/router/dialog/widgets/free_profile_consent_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/new_version_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/no_active_profile_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/ok_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/proxy_info_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/save_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_checkbox_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_input_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_picker_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_radio_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_slider_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/setting_text_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/sort_profiles_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/telegram_channel_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/unknown_domains_warning_dialog.dart';
import 'package:hiddify/core/router/dialog/widgets/window_closing_dialog.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/common/qr_code_dialog.dart';
import 'package:hiddify/features/common/qr_code_scanner_screen.dart';
import 'package:hiddify/features/crash_report/widget/crash_report_dialog.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/overview/remove_inactive_profiles_dialog.dart';
import 'package:hiddify/features/profile/widget/download_failure_dialog.dart';
import 'package:hiddify/features/profile/widget/invalid_profile_dialog.dart';
import 'package:hiddify/features/profile/widget/skipped_links_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_dialog.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/proxy/widget/upload_test_dialog.dart';
import 'package:hiddify/features/qr_image/widget/qr_codes_dialog.dart';
import 'package:hiddify/features/route_rules/notifier/rule_proxies_provider.dart';
import 'package:hiddify/features/route_rules/widget/rule_proxies_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dialog_notifier.g.dart';

@Riverpod(keepAlive: true)
class DialogNotifier extends _$DialogNotifier {
  @override
  void build() {}

  /// Shows [child], a dialog of a feature's own, and answers what it pops with. With [barrierDismissible]
  /// false a tap beside it does not close it.
  Future<T?> show<T>(Widget child, {bool barrierDismissible = true}) =>
      _show<T>(child, barrierDismissible: barrierDismissible);

  Future<T?> _show<T>(Widget child, {bool barrierDismissible = true}) async {
    final context = rootNavKey.currentContext;
    if (context == null) return null;
    // ref.read(popupCountNotifierProvider.notifier).increase();
    return await Navigator.of(context)
        .push<T>(
          DialogRoute(context: context, barrierDismissible: barrierDismissible, builder: (context) => child),
        )
        .then((value) {
          // ref.read(popupCountNotifierProvider.notifier).decrease();
          return value;
        });
  }

  /// [hint] says which code to scan.
  Future<String?> showQrScanner({String? hint}) async {
    return await _show<String?>(QrCodeScannerDialog(hint: hint));
  }

  /// Several QR codes read from one image: the ones the user picks to add, or null.
  Future<List<String>?> showQrCodes(List<String> codes) => _show<List<String>>(QrCodesDialog(codes: codes));

  Future<void> showCrashReport() async {
    return await _show<void>(const CrashReportDialog());
  }

  Future<void> showReportProblem() async {
    return await _show<void>(const ReportProblemDialog());
  }

  Future<void> showSortProfiles() async {
    return await _show<void>(const SortProfilesDialog());
  }

  /// The ids of the [inactive] subscriptions the user chose to delete, or null.
  Future<List<String>?> showRemoveInactiveProfiles(List<InactiveProfile> inactive) async {
    return await _show<List<String>?>(RemoveInactiveProfilesDialog(inactive));
  }

  /// Whether the user agreed to the terms of [mode]'s provider (WARP, Psiphon): asked here, with
  /// that provider's own dialog, the first time; remembered once agreed. True for a mode with no
  /// terms. A decline is not remembered, so the next choice of the mode asks again.
  Future<bool> askChainConsent(ChainMode mode) async {
    final consent = Preferences.chainConsent(mode);
    if (consent == null || ref.read(consent)) return true;
    final agreed = await _show<bool?>(ChainLicenseDialog(mode: mode)) ?? false;
    if (agreed) await ref.read(consent.notifier).update(true);
    return agreed;
  }

  /// One proxy's configuration, [loadConfig], to copy, share, save or scan.
  Future<void> showShareProxy({
    required String name,
    required Future<String> Function() loadConfig,
    required String title,
    required String configHint,
  }) async {
    return await _show<void>(
      ShareProfileDialog(name: name, loadConfig: loadConfig, title: title, configHint: configHint),
    );
  }

  /// Shows [link] as a QR code that the copy button also copies.
  Future<void> showQrCode(String link, {required String title}) async {
    return await _show<void>(QrCodeDialog(link, title: title, link: link));
  }

  /// [link] only for a profile that has one; [loadConfig] builds its configuration JSON.
  /// [encryptedText] for an encrypted profile: only that is shared.
  Future<void> showShareProfile({
    required String name,
    required Future<String> Function() loadConfig,
    String? link,
    String? encryptedText,
  }) async {
    return await _show<void>(
      ShareProfileDialog(name: name, link: link, loadConfig: loadConfig, encryptedText: encryptedText),
    );
  }

  /// [onPick] when the user just picked proxy mode: the dialog then offers not to show again.
  Future<void> showLocalProxy({bool onPick = false}) async {
    return await _show<void>(ProxyDialog(onPick: onPick));
  }

  Future<void> showLanSharingQr() async {
    return await _show<void>(const ProxyDialog(otherDevices: true));
  }

  Future<void> showOk(String title, String description) async {
    return await _show<void>(OkDialog(title: title, description: description));
  }

  Future<double?> showSettingSlider({
    required String title,
    required double initialValue,
    VoidCallback? onReset,
    double min = 0,
    double max = 1,
    int? divisions,
    String Function(double value)? labelGen,
  }) async {
    return await _show<double?>(
      SettingsSliderDialog(
        title: title,
        initialValue: initialValue,
        onReset: onReset,
        min: min,
        max: max,
        divisions: divisions,
        labelGen: labelGen,
      ),
    );
  }

  Future<void> showNewVersion({
    required String currentVersion,
    required RemoteVersionEntity newVersion,
    required bool canIgnore,
  }) async {
    return await _show<void>(NewVersionDialog(currentVersion, newVersion, canIgnore: canIgnore));
  }

  Future<void> showTelegramChannel() async {
    return await _show<void>(const TelegramChannelDialog());
  }

  Future<bool> showConfirmation({
    required String title,
    required String message,
    IconData? icon,
    String? positiveBtnTxt,
  }) async {
    return await _show<bool>(
          ConfirmationDialog(title: title, message: message, icon: icon, positiveBtnTxt: positiveBtnTxt),
        ) ??
        false;
  }

  Future<ActionsAtClosing?> showActionAtClosing({required ActionsAtClosing selected}) async {
    return await _show<ActionsAtClosing?>(ActionsAtClosingDialog(selected: selected));
  }

  Future<bool> showExperimentalFeatureNotice() async {
    final hasExperimental = ref.read(ConfigOptions.hasExperimentalFeatures);
    final canShowNotice = !ref.read(disableExperimentalFeatureNoticeProvider);
    if (hasExperimental && canShowNotice) {
      return await _show<bool?>(const ExperimentalFeatureNoticeDialog()) ?? false;
    }
    return true;
  }

  Future<void> showNoActiveProfile() async {
    return await _show<void>(const NoActiveProfileDialog());
  }

  Future<bool> showFreeProfileConsent({required String title, required String consent}) async {
    return await _show<bool?>(FreeProfileConsentDialog(title: title, consent: consent)) ?? false;
  }

  Future<bool> showUnknownDomainsWarning({required String url}) async {
    return await _show<bool?>(UnknownDomainsWarningDialog(url: url)) ?? false;
  }

  /// Which of [profile]'s [proxies] run, all of it in one dialog ([KeepTopDialog]): its override with
  /// the choices, not saved yet; null when dismissed. With [hop], those the hop runs of it.
  Future<UserOverride?> showKeepTop({
    required ProfileEntity profile,
    required List<ProfileProxy> proxies,
    List<(String, int)> regions = const [],
    int? currentPing,
    ChainType? hop,
  }) async {
    return await _show<UserOverride?>(
      KeepTopDialog(profile: profile, proxies: proxies, regions: regions, currentPing: currentPing, hop: hop),
    );
  }

  /// Which of [profile]'s [proxies] run, by their tags; null when dismissed.
  Future<List<String>?> showKeepTags({
    required ProfileEntity profile,
    required List<ProfileProxy> proxies,
    ChainType? hop,
  }) async {
    return await _show<List<String>?>(KeepTagsDialog(profile: profile, proxies: proxies, hop: hop));
  }

  /// The ones of [proxies] a routing rule names, by their names; null when dismissed.
  Future<List<String>?> showRuleProxies({required List<RuleProxy> proxies, required Iterable<String> selected}) async {
    return await _show<List<String>?>(RuleProxiesDialog(proxies: proxies, selected: selected));
  }

  /// How a speed test of the proxy list runs, saved: of all [proxies], when known, or of those not
  /// tested yet; which, once saved, or null when dismissed. With [start], its button starts the test.
  Future<SpeedTestTarget?> showSpeedTest({List<OutboundInfo>? proxies, bool start = true}) async {
    return await _show<SpeedTestTarget?>(
      SpeedTestDialog(
        count: proxies?.length,
        untested: proxies == null ? null : (direction) => withoutSpeed(proxies, direction).length,
        start: start,
      ),
    );
  }

  /// The speed test of the proxy picker: of the [shown] proxies or the [chosen] ones; which, once
  /// saved and to start, or null when dismissed.
  Future<SpeedTestTarget?> showPickerSpeedTest({required int shown, required int chosen}) async {
    return await _show<SpeedTestTarget?>(SpeedTestDialog(count: shown, chosen: chosen, limited: false));
  }

  /// Whether the user wants a deep search on [name], whose search for a way through gave up, or,
  /// with [region] (the Psiphon country chosen), any country instead.
  Future<DeepSearchChoice> showDeepSearch({required String name, String? region}) async {
    return await _show<DeepSearchChoice?>(DeepSearchDialog(name: name, region: region)) ?? DeepSearchChoice.notNow;
  }

  Future<void> showProxyInfo({required OutboundInfo outboundInfo}) async {
    return await _show<void>(ProxyInfoDialog(outboundInfo: outboundInfo));
  }

  Future<String?> showSettingText({
    required String lable,
    String value = '',
    String? defaultValue,
    FormFieldValidator<String>? validator,
  }) async {
    return await _show<String?>(
      SettingTextDialog(lable: lable, value: value, defaultValue: defaultValue, validator: validator),
    );
  }

  Future<List<ProtobufEnum>?> showSettingCheckbox({
    required String title,
    required List<ProtobufEnum> values,
    required List<ProtobufEnum> selectedValues,
    List<ProtobufEnum>? defaultValue,
    Map<String, String>? t,
  }) async {
    return await _show<List<ProtobufEnum>?>(
      SettingCheckboxDialog(
        title: title,
        values: values,
        selectedValues: selectedValues,
        defaultValue: defaultValue,
        t: t,
      ),
    );
  }

  Future<T?> showSettingRadio<T>({
    required String title,
    required List<T> values,
    required T value,
    T? defaultValue,
    Map<String, String>? t,
  }) async {
    return await _show<T?>(
      SettingRadioDialog(title: title, values: values, value: value, defaultValue: defaultValue, t: t),
    );
  }

  Future<T?> showSettingInput<T>({
    required String title,
    required T initialValue,
    T? Function(String value)? mapTo,
    bool Function(String value)? validator,
    String Function(T value)? valueFormatter,
    List<T>? possibleValues,
    VoidCallback? onReset,
    (String text, VoidCallback)? optionalAction,
    IconData? icon,
    bool digitsOnly = false,
  }) async {
    return await _show<T?>(
      SettingInputDialog(
        title: title,
        initialValue: initialValue,
        mapTo: mapTo,
        validator: validator,
        valueFormatter: valueFormatter,
        possibleValues: possibleValues,
        onReset: onReset,
        optionalAction: optionalAction,
        icon: icon,
        digitsOnly: digitsOnly,
      ),
    );
  }

  Future<T?> showSettingPicker<T>({
    required String title,
    bool showFlag = false,
    required T selected,
    required List<T> options,
    required String Function(T e) getTitle,
    VoidCallback? onReset,
    Widget? Function(T e)? getSecondary,
  }) async {
    return await _show<T?>(
      SettingPickerDialog(
        title: title,
        showFlag: showFlag,
        selected: selected,
        options: options,
        getTitle: getTitle,
        onReset: onReset,
        getSecondary: getSecondary,
      ),
    );
  }

  Future<bool?> showSave({required String title, required String description}) async {
    return await _show<bool?>(SaveDialog(title: title, description: description));
  }

  Future<void> showWindowClosing() async {
    return await _show<void>(const WindowClosingDialog());
  }

  Future<void> showCustomAlert({String? title, required String message}) async {
    return await _show<void>(CustomAlertDialog(title: title, message: message));
  }

  Future<void> showCustomAlertFromErr(({String type, String? message}) err) async {
    return await _show<void>(CustomAlertDialog.fromErr(err));
  }

  /// Why a subscription could not be downloaded, in plain words; [action] is what failed.
  /// [gone] is the profile of it, when the dialog offers to delete that.
  Future<void> showDownloadFailure(ProfileDownloadFailure failure, {String? action, ProfileEntity? gone}) async {
    return await _show<void>(DownloadFailureDialog(failure: failure, action: action, gone: gone));
  }

  /// A profile that holds no config the app can read, with what was received in its details.
  Future<void> showInvalidProfile(
    ProfileInvalidConfigFailure failure, {
    required ReceivedSubscription received,
    String? action,
  }) async {
    return await _show<void>(InvalidProfileDialog(failure: failure, received: received, action: action));
  }

  /// The configs of a profile just saved that could not be read, each with its reason.
  Future<void> showSkippedLinks(SkippedLinks skipped) => _show<void>(SkippedLinksDialog(skipped: skipped));

  /// Mode B: VPN needs elevated admin_bgservice.
  Future<VpnAdminBgDialogResult> showVpnAdminBgService({
    bool waiting = false,
    bool systemProxy = true,
    bool router = false,
  }) async {
    return await _show<VpnAdminBgDialogResult?>(
          VpnAdminBgServiceDialog(waiting: waiting, systemProxy: systemProxy, router: router),
        ) ??
        VpnAdminBgDialogResult.cancel;
  }

  /// Shows the Mode B waiting dialog while [work] runs.
  /// Returns `true` when [work] finishes, `false` when the user taps Stop.
  Future<bool> runWhileVpnAdminWaiting(Future<void> work) async {
    final context = rootNavKey.currentContext;
    if (context == null) {
      await work;
      return true;
    }

    final navigator = Navigator.of(context);
    final route = DialogRoute<VpnAdminBgDialogResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const VpnAdminBgServiceDialog(waiting: true),
    );
    final dialogFuture = navigator.push<VpnAdminBgDialogResult>(route);

    try {
      final stopped = await Future.any<bool>([work.then((_) => false), dialogFuture.then((_) => true)]);
      if (!stopped && navigator.canPop()) {
        navigator.removeRoute(route);
      }
      return !stopped;
    } catch (error) {
      if (navigator.canPop()) navigator.removeRoute(route);
      rethrow;
    }
  }

  /// Mode C: proxy features that optionally need admin_bgservice.
  /// Returns (choice, neverAskAgain).
  Future<(ProxyAdminBgDialogResult, bool)> showProxyAdminBgService({
    required List<AdminNeededProxy> proxies,
    bool elevationFailed = false,
  }) async {
    final result = await _show<(ProxyAdminBgDialogResult, bool)?>(
      ProxyAdminBgServiceDialog(proxies: proxies, elevationFailed: elevationFailed),
    );
    return result ?? (ProxyAdminBgDialogResult.cancel, false);
  }
}
