import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'rules_notifier.g.dart';

const _geoUrl = 'https://raw.githubusercontent.com/hiddify/hiddify-geo/rule-set';
const _geositeUrl = 'https://raw.githubusercontent.com/SagerNet/sing-geosite/rule-set';

/// Rules the app ships with, in the order a new list starts with. They are always in the list: the user can
/// only switch and move them, and their content comes from here, so an update can change it.
enum BuiltinRule {
  bypassLan(enabledByDefault: true),
  systemDirect(enabledByDefault: false),
  blockAds(enabledByDefault: false),
  bypassRegion(enabledByDefault: true);

  const BuiltinRule({required this.enabledByDefault});

  final bool enabledByDefault;

  /// Saved as the rule's name; the list shows [present] instead.
  String get key => 'builtin:$name';

  /// The names built-in rules were saved under before, each with the rule it is now.
  static const _formerKeys = {_appleDirectKey: systemDirect};

  /// The name [systemDirect] was saved under while it held only Apple's services.
  static const _appleDirectKey = 'builtin:appleDirect';

  static BuiltinRule? of(Rule rule) =>
      values.where((builtin) => builtin.key == rule.name).firstOrNull ?? _formerKeys[rule.name];

  /// Whether [rule], a saved built-in rule, keeps its switch. One saved under a former name keeps it only where
  /// that name still means the same rule: Apple's services were on by default on every platform, and the rule
  /// is Android's, Microsoft's or Linux's services elsewhere, which the user never turned on.
  static bool keepsSwitch(Rule rule) => switch (rule.name) {
    _appleDirectKey => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    },
    _ => true,
  };

  String present(Translations t, Region region) => switch (this) {
    bypassLan => t.pages.settings.routing.builtinRules.bypassLan,
    systemDirect => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => t.pages.settings.routing.builtinRules.systemDirect.apple,
      TargetPlatform.windows => t.pages.settings.routing.builtinRules.systemDirect.microsoft,
      TargetPlatform.android || TargetPlatform.fuchsia => t.pages.settings.routing.builtinRules.systemDirect.android,
      TargetPlatform.linux => t.pages.settings.routing.builtinRules.systemDirect.linux,
    },
    blockAds => t.pages.settings.routing.builtinRules.blockAds,
    bypassRegion => t.pages.settings.routing.builtinRules.bypassRegion(region: region.presentName(t)),
  };

  Rule get rule => switch (this) {
    bypassLan => Rule(
      outbound: Outbound.direct,
      // the ranges sing-box treats as private (ip_is_private)
      ipCidrs: [
        '10.0.0.0/8',
        '172.16.0.0/12',
        '192.168.0.0/16',
        '127.0.0.0/8',
        '169.254.0.0/16',
        '224.0.0.0/4',
        '0.0.0.0/32',
        'fc00::/7',
        'fe80::/10',
        '::1/128',
        'ff00::/8',
        '::/128',
      ],
    ),
    // The system's own services (updates, app store, push, cloud sync) are not filtered and move a lot of
    // data, so they go direct instead of through the proxy. The rule set carries the full list; the suffixes
    // cover the main services until it is downloaded, and if it never is.
    systemDirect => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Rule(
        outbound: Outbound.direct,
        ruleSets: ['$_geositeUrl/geosite-apple.srs'],
        domainSuffixes: [
          'apple.com',
          'icloud.com',
          'icloud-content.com',
          'apple-dns.net',
          'cdn-apple.com',
          'mzstatic.com',
          'aaplimg.com',
          'itunes.com',
          'apple-cloudkit.com',
          'apple-mapkit.com',
          'testflight.apple.com',
        ],
      ),
      TargetPlatform.windows => Rule(
        outbound: Outbound.direct,
        ruleSets: ['$_geositeUrl/geosite-microsoft.srs'],
        domainSuffixes: [
          'microsoft.com',
          'windows.com',
          'windows.net',
          'windowsupdate.com',
          'msftconnecttest.com',
          'msftncsi.com',
          'live.com',
          'office.com',
          'office.net',
          'microsoftonline.com',
          'onedrive.com',
          'msedge.net',
        ],
      ),
      // Google Play is left out: it refuses some countries' addresses, so it only works through the proxy there.
      TargetPlatform.android || TargetPlatform.fuchsia => Rule(
        outbound: Outbound.direct,
        ruleSets: ['$_geositeUrl/geosite-android.srs', '$_geositeUrl/geosite-googlefcm.srs'],
        domainSuffixes: ['android.com', 'mtalk.google.com'],
      ),
      TargetPlatform.linux => Rule(
        outbound: Outbound.direct,
        ruleSets: [
          '$_geositeUrl/geosite-ubuntu.srs',
          '$_geositeUrl/geosite-debian.srs',
          '$_geositeUrl/geosite-fedora.srs',
          '$_geositeUrl/geosite-archlinux.srs',
        ],
        domainSuffixes: [
          'ubuntu.com',
          'debian.org',
          'fedoraproject.org',
          'archlinux.org',
          'flathub.org',
          'snapcraft.io',
        ],
      ),
    },
    blockAds => Rule(
      outbound: Outbound.block,
      ruleSets: [
        '$_geoUrl/block/geosite-category-ads-all.srs',
        '$_geoUrl/block/geosite-malware.srs',
        '$_geoUrl/block/geosite-phishing.srs',
        '$_geoUrl/block/geosite-cryptominers.srs',
        '$_geoUrl/block/geoip-malware.srs',
        '$_geoUrl/block/geoip-phishing.srs',
      ],
    ),
    bypassRegion => Rule(
      outbound: Outbound.direct,
      ruleSets: ['$_geoUrl/country/geosite-{region}.srs', '$_geoUrl/country/geoip-{region}.srs'],
    ),
  }..name = key;
}

@riverpod
class RulesNotifier extends _$RulesNotifier with AppLogger {
  late File file;

  @override
  List<Rule> build() {
    final directories = ref.watch(appDirectoriesProvider).requireValue;
    file = File('${directories.baseDir.path}/route_rule.proto');
    // the region rule goes with Other and comes back with any other region; a list never saved is still the
    // default one, so it keeps the default order (the intro sets the region on a new install)
    ref.listen(ConfigOptions.region, (_, _) async {
      state = _withBuiltins(file.existsSync() ? state : []);
      await _updateFile();
    });
    return _withBuiltins(_readFile());
  }

  List<Rule> _readFile() {
    if (!file.existsSync()) return [];
    try {
      return RouteRule.fromBuffer(file.readAsBytesSync()).rules;
    } catch (e, st) {
      loggy.error("the saved routing rules can not be read, using the default ones: ${e.runtimeType}", null, st);
      return [];
    }
  }

  /// Every built-in rule once, with the app's content and the user's switch and place; the ones missing go
  /// first, as in a new list. The region rule does nothing while the region is Other, so it's left out then.
  List<Rule> _withBuiltins(List<Rule> saved) {
    final region = ref.read(ConfigOptions.region);
    // the built-ins the list needs, in their own order; each one found in the saved list is crossed off
    final missing = {
      for (final builtin in BuiltinRule.values)
        if (builtin != BuiltinRule.bypassRegion || region != Region.other) builtin,
    };
    final rules = <Rule>[];
    for (final rule in saved) {
      final builtin = BuiltinRule.of(rule);
      if (builtin == null) {
        // the core refuses it on a rule that goes elsewhere, where it says nothing
        final strayDns = rule.outbound != Outbound.proxy && rule.hasProxyDns();
        rules.add(strayDns ? (rule.deepCopy()..clearProxyDns()) : rule);
      } else if (missing.remove(builtin)) {
        rules.add(builtin.rule..enabled = BuiltinRule.keepsSwitch(rule) ? rule.enabled : builtin.enabledByDefault);
      }
    }
    return _updateListOrder([
      for (final builtin in missing) builtin.rule..enabled = builtin.enabledByDefault,
      ...rules,
    ]);
  }

  /// A new rule goes first, so it's checked before every other rule.
  Future<void> addRule(Rule rule) async {
    assert(rule.hasName() && rule.hasOutbound());
    rule.enabled = true;
    state = _updateListOrder([rule, ...state]);
    await _updateFile();
  }

  /// A copy of a rule, placed right after the original and open to any change: the way to tailor a
  /// built-in rule, which itself cannot be edited. Returns the copy's list order.
  /// A copy of a built-in rule is named [builtinName], the name the list shows for the original.
  Future<int> duplicateRule(int listOrder, {String? builtinName}) async {
    final current = state;
    final index = current.indexWhere((element) => element.listOrder == listOrder);
    if (index == -1) return listOrder;
    final source = current[index];
    final builtin = BuiltinRule.of(source);
    final copy = source.deepCopy()
      ..name = builtin == null ? '${source.name} (2)' : builtinName ?? builtin.name
      ..enabled = false;
    state = _updateListOrder([...current.sublist(0, index + 1), copy, ...current.sublist(index + 1)]);
    await _updateFile();
    return index + 1;
  }

  Future<void> updateRule(Rule rule) async {
    final current = state;
    final index = current.indexWhere((element) => element.listOrder == rule.listOrder);
    if (index == -1) return;
    current[index] = rule;
    state = current.toList();
    await _updateFile();
  }

  Future<void> deleteRule(int listOrder) async {
    final current = state;
    state = _updateListOrder(current.where((element) => element.listOrder != listOrder).toList());
    await _updateFile();
  }

  /// [newIndex] is the position after [oldIndex] is removed, as onReorderItem gives it.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final current = state;
    final rule = current.removeAt(oldIndex);
    current.insert(newIndex, rule);
    state = _updateListOrder(current).toList();
    await _updateFile();
  }

  Future<void> updateEnabled(bool enabled, int listOrder) async {
    final current = state;
    current.firstWhere((rule) => rule.listOrder == listOrder).enabled = enabled;
    state = current.toList();
    await _updateFile();
  }

  //export Clipboard
  Future<bool> exportJsonToClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final routeRules = RouteRule(rules: state);
      final base64Data = base64Url.encode(utf8.encode(jsonEncode(routeRules.writeToJson())));
      await Clipboard.setData(ClipboardData(text: 'hiddify:///settings/routing-options?routeRule=$base64Data'));
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.clipboard.success);
      return true;
    } on PlatformException {
      ref.read(inAppNotificationControllerProvider).showInfoToast(t.common.msg.export.clipboard.contentTooLarge);
      return false;
    } catch (e, st) {
      loggy.warning("error exporting route rules to clipboard", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.export.clipboard.failure);
      return false;
    }
  }

  //import clipboard
  Future<bool> importRulesFromClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain).then((value) => value?.text);
      if (clipboardData == null) return false;
      final encodedBase64 = Uri.parse(clipboardData).queryParameters['routeRule'];
      if (encodedBase64 == null) return false;
      return await importRules(encodedBase64);
    } catch (e, st) {
      loggy.warning("error importing route rules from clipboard", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  //import deep link
  Future<bool> importRulesFromDeepLink(String encodedBase64) async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final isConfirmed = await ref
          .read(dialogNotifierProvider.notifier)
          .showConfirmation(
            title: t.dialogs.confirmation.importRouteRuleByDeepLinkWarning.title,
            message: t.dialogs.confirmation.importRouteRuleByDeepLinkWarning.message,
          );
      if (isConfirmed) {
        return await importRules(encodedBase64);
      }
      return false;
    } catch (e, st) {
      loggy.warning("error importing route rules from deep link", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  //import
  Future<bool> importRules(String encodedBase64) async {
    final t = ref.read(translationsProvider).requireValue;
    // a link of an older version has standard base64, whose + the query of a link reads as a space
    final base64Content = base64.decode(encodedBase64.replaceAll(' ', '+'));
    final routeRules = RouteRule.fromJson(jsonDecode(utf8.decode(base64Content)) as String);
    state = _withBuiltins(routeRules.rules);
    await _updateFile();
    ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.import.success);
    return true;
  }

  /// The rules of an exported options file, its `route-rule`, in place of the ones here.
  Future<void> importOptions(Map<String, dynamic> routeRule) async {
    final RouteRule imported;
    try {
      imported = RouteRule()..mergeFromProto3Json(routeRule, ignoreUnknownFields: true);
    } catch (e) {
      // the type alone: a rule can name the user's sites
      loggy.warning("routing rules not imported: ${e.runtimeType}");
      return;
    }
    state = _withBuiltins(imported.rules);
    await _updateFile();
  }

  //export JSON
  Future<bool> saveRulesAsJsonFile() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final bytes = utf8.encode(RouteRule(rules: state).writeToJson());
      // the picker writes the bytes itself, on every platform
      final outputFile = await FilePicker.saveFile(fileName: 'route_rules.json', bytes: bytes);
      if (outputFile == null) return false;
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.file.success);
      return true;
    } catch (e, st) {
      loggy.warning("error exporting route rules to json file", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.export.file.failure);
      return false;
    }
  }

  //import JSON
  Future<bool> importRulesFromJsonFile() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
      if (picked == null) return false;
      final bytes = await picked.readAsBytes();
      final routeRules = RouteRule.fromJson(utf8.decode(bytes));
      state = _withBuiltins(routeRules.rules);
      await _updateFile();
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.import.success);
      return true;
    } catch (e, st) {
      loggy.warning("error importing route rules from json file", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  Future<void> resetRules() async {
    final target = file;
    await _inOrder(() async {
      if (await target.exists()) await target.delete(recursive: true);
    });
    state = _withBuiltins([]);
  }

  /// The list is always in its order: every change renumbers it or keeps each rule's place.
  Future<void> _updateFile() async {
    // read before the wait: this notifier can be disposed by the end of it
    final bytes = RouteRule(rules: state).writeToBuffer();
    final target = file;
    await _inOrder(() async {
      await target.parent.create(recursive: true);
      // renamed over the old file once whole: an app that ends meanwhile leaves the old rules
      final temp = File('${target.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
    });
  }

  /// Kept over the notifier's rebuilds: the last change to the file, which the next one waits for.
  static Future<void> _lastWrite = Future.value();

  static Future<void> _inOrder(Future<void> Function() change) {
    final done = _lastWrite.then((_) => change());
    _lastWrite = done.catchError((_) {});
    return done;
  }

  List<Rule> _updateListOrder(List<Rule> rules) {
    for (var i = 0; i < rules.length; i++) {
      rules[i].listOrder = i;
    }
    return rules;
  }
}
