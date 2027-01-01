import 'dart:convert';

import 'package:dartx/dartx_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/utils/proxy_secret.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/model/tun_excluded_range.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart' show RouteRule;
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart' show Provider;
import 'package:json_path/json_path.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'config_option_notifier.g.dart';

/// What a running connection follows: the core's options, and the apps the VPN routes.
typedef _Followed = ({SingboxConfigOption options, String? apps});

/// App-based routing as VPNService.openTun reads it: its mode and that mode's apps, null while it is
/// off. As text, so an equal list is no change. Only Android has it, so elsewhere it stays null.
final _routedApps = Provider<String?>((ref) {
  final mode = ref.watch(Preferences.perAppProxyModeInUse);
  if (mode == null) return null;
  final apps = ref.watch(mode == AppProxyMode.include ? Preferences.includeApps : Preferences.excludeApps);
  return '${mode.name}: ${(apps.toSet().toList()..sort()).join(';')}';
});

@Riverpod(keepAlive: true)
class ConfigOptionNotifier extends _$ConfigOptionNotifier with AppLogger {
  @override
  Future<bool> build() async {
    final serviceRunning = ref.watch(serviceRunningProvider);

    void onChange(_Followed before) {
      if (!serviceRunning || _following) return; // a pass that runs looks for later changes itself
      ref.read(connectionNotifierProvider.notifier).following(() => _follow(before)).ignore();
    }

    // the one that did not change is the same before and after
    ref.listen(ConfigOptions.singboxConfigOptions, (previous, _) {
      if (previous != null) onChange((options: previous, apps: ref.read(_routedApps)));
    }, fireImmediately: true);
    ref.listen(_routedApps, (previous, _) {
      onChange((options: ref.read(ConfigOptions.singboxConfigOptions), apps: previous));
    });
    return false;
  }

  /// Set while the connection follows a change ([_follow]).
  bool _following = false;

  /// Makes the running connection follow what changed since [before]. Changes that come while it does
  /// (an options file sets many) are followed together after it, so the last one always counts.
  Future<void> _follow(_Followed before) async {
    _following = true;
    try {
      var last = before;
      while (true) {
        final now = (options: ref.read(ConfigOptions.singboxConfigOptions), apps: ref.read(_routedApps));
        if (now == last || !ref.read(serviceRunningProvider)) return;
        try {
          await _apply(last, now);
        } catch (e, st) {
          // the ones that came meanwhile are still followed, with this one: all the settings are sent (#3211)
          loggy.warning("error applying a changed setting", e, st);
        }
        last = now;
      }
    } finally {
      _following = false;
    }
  }

  Future<void> _apply(_Followed before, _Followed now) async {
    final next = now.options;
    // Read on every change: a hot reload keeps the status connected, so this
    // notifier is not rebuilt, and a snapshot taken in build would go stale.
    // Null when the app did not start this connection (a widget or the system did, or it outlived
    // the app). The settings before this change stand in for the ones it runs with, so only this
    // change counts: null taken as a change of everything, every setting reconnected it. They can
    // differ: a start without the app uses what the core was last sent (iOS), not a setting changed
    // while disconnected. The reload below sends all the settings, so that one is applied now too,
    // and the core refuses to hot reload a changed TUN: HiddifyCoreService.reload then restarts it.
    final running = ref.read(connectionRepositoryProvider).configOptionsSnapshot ?? before.options;
    // Android reads which apps go through the VPN as it opens the TUN: a reload keeps the old ones
    final appsChanged = now.apps != before.apps && next.enableTun;
    if (!appsChanged && (next == before.options || next == running)) return;

    final connection = ref.read(connectionNotifierProvider.notifier);
    // router mode readies the system (IP forwarding) only when the core starts, so a change
    // between it and VPN mode, the same TUN, is a reconnect too, never a hot reload; and so is
    // combining connections: Android asks for mobile data as its service starts
    if (running.enableTun != next.enableTun ||
        running.routerMode != next.routerMode ||
        running.combineNetworks != next.combineNetworks) {
      loggy.debug("tun, router mode or combine networks changed, reconnecting");
      await _stopAndStart(next);
    } else {
      await connection.reconnect(await ref.read(activeProfileProvider.future), restart: appsChanged);
    }
  }

  Future<void> _stopAndStart(SingboxConfigOption next) async {
    final startedByUser = ref.read(Preferences.startedByUser.notifier);
    // a widget or the system may have started it; cleared when the user disconnects meanwhile
    await startedByUser.update(true);
    // the app connects again right after, so the kill switch stays closed; a mode without it was
    // the user's choice, which ends it
    final keepKillSwitch = next.enableTun && next.killSwitch;
    await ref.read(connectionRepositoryProvider).disconnect(byUser: !keepKillSwitch).mapLeft((err) {
      loggy.warning("error disconnecting to apply a changed setting", err);
    }).run();
    // The status becomes Disconnected a little later, through the status stream. A toggle before
    // that finds Disconnecting and does nothing, so the connection never came back: on Windows and
    // Linux, where the stop also tears down the admin service, VPN ↔ proxy modes always lost that race.
    await _untilDisconnected();
    if (!ref.read(Preferences.startedByUser)) return loggy.info("the user disconnected, not connecting again");
    await ref.read(connectionNotifierProvider.notifier).toggleConnection();
  }

  /// Waits for the connection to report Disconnected (or a failure), at most [_stopWait].
  Future<void> _untilDisconnected() async {
    final deadline = DateTime.now().add(_stopWait);
    while (DateTime.now().isBefore(deadline)) {
      final status = ref.read(connectionNotifierProvider);
      if (status is AsyncError || status.value is Disconnected) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    loggy.warning("the core did not report disconnected within $_stopWait; connecting anyway");
  }

  /// Longer than the stop's own bounds (12 s for a managed core), so a stop that gives up still
  /// reports first.
  static const _stopWait = Duration(seconds: 15);

  Future<String?> _exportJson(bool excludePrivate) async {
    try {
      final options = ref.read(ConfigOptions.ownSingboxConfigOptions);
      Map map = options.toJson();
      _addAppOnlySettings(map);
      if (excludePrivate) {
        for (final key in ConfigOptions.privatePreferencesKeys) {
          final query = key.split('.').map((e) => '["$e"]').join();
          final res = JsonPath('\$$query').read(map).firstOrNull;
          if (res != null) {
            map = res.pointer.remove(map)! as Map;
          }
        }
      }
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(map);
    } catch (e, st) {
      loggy.warning("error creating config options json", e, st);
      return null;
    }
  }

  /// Adds to [map], the options the core gets, the settings it has no field for (the service mode, the
  /// speed test's, …), each as it is stored: every setting an import reads is in the file.
  void _addAppOnlySettings(Map map) {
    for (final MapEntry(:key, value: provider) in ConfigOptions.preferences.entries) {
      final path = key.split('.');
      Object? parent = map;
      for (final part in path.take(path.length - 1)) {
        parent = parent is Map ? parent[part] : null;
      }
      if (parent is! Map || parent.containsKey(path.last)) continue;
      parent[path.last] = ref.read(provider.notifier).raw();
    }
  }

  Future<bool> exportJsonClipboard({bool excludePrivate = true}) async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final json = await _exportJson(excludePrivate);
      if (json == null) return false;
      await Clipboard.setData(ClipboardData(text: json));
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.clipboard.success);
      return true;
    } on PlatformException {
      ref.read(inAppNotificationControllerProvider).showInfoToast(t.common.msg.export.clipboard.contentTooLarge);
      return false;
    } catch (e, st) {
      loggy.warning("error exporting config options to clipboard", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.export.clipboard.failure);
      return false;
    }
  }

  Future<bool> exportJsonFile({bool excludePrivate = true}) async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final json = await _exportJson(excludePrivate);
      if (json == null) return false;
      final bytes = utf8.encode(json);
      // the picker writes the bytes itself, on every platform
      final outputFile = await FilePicker.saveFile(fileName: 'options.json', bytes: bytes);
      if (outputFile == null) return false;
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.file.success);
      return true;
    } catch (e, st) {
      loggy.warning("error exporting config options to json file", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.export.file.failure);
      return false;
    }
  }

  @visibleForTesting
  Future<String?> exportJson({bool excludePrivate = true}) => _exportJson(excludePrivate);

  @visibleForTesting
  Future<void> importJson(String input) => _importJson(input);

  Future<void> _importJson(String input) async {
    final Object? map;
    try {
      map = jsonDecode(input);
    } on FormatException {
      // its text quotes the input, which may be anything that was on the clipboard, and goes in the log
      throw const FormatException('Not an options file');
    }
    if (map is! Map<String, dynamic>) throw const FormatException('Not an options file');
    // A malformed rule list must not leave the old rules with a new fallback policy, or vice versa.
    for (final key in ['strict-proxy-filter', 'enable-fake-dns']) {
      if (map.containsKey(key) && map[key] is! bool) throw FormatException('Invalid setting: $key');
    }
    if (map.containsKey('default-outbound') && map['default-outbound'] is! String) {
      throw const FormatException('Invalid setting: default-outbound');
    }
    RouteRule? rules;
    if (map.containsKey('route-rule')) {
      final value = map['route-rule'];
      if (value is! Map<String, dynamic>) throw const FormatException('Invalid routing rules');
      try {
        rules = RouteRule()..mergeFromProto3Json(value, ignoreUnknownFields: true);
      } catch (_) {
        // A parser error can include the user's private domains.
        throw const FormatException('Invalid routing rules');
      }
    }

    for (final option in ConfigOptions.preferences.entries) {
      final query = option.key.split('.').map((e) => '["$e"]').join();
      final res = JsonPath('\$$query').read(map).firstOrNull;
      if (res?.value case final value?) {
        try {
          if (value is List && identical(option.value, ConfigOptions.tunExcludeRanges)) {
            // the file has only the ranges that are on: the user's others stay in the list, off
            final ranges = TunExcludedRange.withEnabled(ref.read(ConfigOptions.tunExcludeRanges), value.cast());
            await ref.read(ConfigOptions.tunExcludeRanges.notifier).update(ranges);
          } else {
            await ref.read(option.value.notifier).importValue(value);
          }
        } catch (e) {
          // the type alone: the value can be a secret of the user's
          loggy.warning("setting [${option.key}] not imported: ${e.runtimeType}");
        }
      }
    }
    // after the region, which decides whether the list has the region's rule
    if (rules != null) {
      await ref.read(rulesNotifierProvider.notifier).importOptions(rules);
    }
  }

  Future<bool> importFromClipboard() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final input = await Clipboard.getData(Clipboard.kTextPlain).then((value) => value?.text);
      if (input == null) return false;
      await _importJson(input);
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.import.success);
      return true;
    } catch (e, st) {
      loggy.warning("error importing config options from clipboard", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  Future<bool> importFromJsonFile() async {
    final t = ref.read(translationsProvider).requireValue;
    try {
      final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
      if (picked == null) return false;
      final bytes = await picked.readAsBytes();
      await _importJson(utf8.decode(bytes));
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.import.success);
      return true;
    } catch (e, st) {
      loggy.warning("error importing config options from json file", e, st);
      ref.read(inAppNotificationControllerProvider).showErrorToast(t.common.msg.import.failure);
      return false;
    }
  }

  Future<void> resetOption() async {
    for (final option in ConfigOptions.preferences.values) {
      await ref.read(option.notifier).reset();
    }
    // as on a new install: without one, LAN sharing would let the whole network in
    await ref.read(ConfigOptions.lanSharingPassword.notifier).update(generateProxySecret());
    ref.invalidateSelf();
  }
}
