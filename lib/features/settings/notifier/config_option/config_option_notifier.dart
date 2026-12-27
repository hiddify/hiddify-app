import 'dart:convert';

import 'package:dartx/dartx_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/model/tun_excluded_range.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:json_path/json_path.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'config_option_notifier.g.dart';

@Riverpod(keepAlive: true)
class ConfigOptionNotifier extends _$ConfigOptionNotifier with AppLogger {
  @override
  Future<bool> build() async {
    final serviceRunning = ref.watch(serviceRunningProvider);

    ref.listen(ConfigOptions.singboxConfigOptions, (previous, next) async {
      if (!serviceRunning || previous == null) return;
      // Read on every change: a hot reload keeps the status connected, so this
      // notifier is not rebuilt, and a snapshot taken in build would go stale.
      // Null when the app did not start this connection (a widget or the system did, or it outlived
      // the app). The settings before this change stand in for the ones it runs with, so only this
      // change counts: null taken as a change of everything, every setting reconnected it. They can
      // differ: a start without the app uses what the core was last sent (iOS), not a setting changed
      // while disconnected. The reload below sends all the settings, so that one is applied now too,
      // and the core refuses to hot reload a changed TUN: HiddifyCoreService.reload then restarts it.
      final serviceSingboxOptions = ref.read(connectionRepositoryProvider).configOptionsSnapshot ?? previous;
      if (next != previous && next != serviceSingboxOptions) {
        if (_lastUpdate == null || DateTime.now().difference(_lastUpdate!) > const Duration(milliseconds: 100)) {
          _lastUpdate = DateTime.now();
          // router mode readies the system (IP forwarding) only when the core starts, so a change
          // between it and VPN mode, the same TUN, is a reconnect too, never a hot reload; and so is
          // combining connections: Android asks for mobile data as its service starts
          final connection = ref.read(connectionNotifierProvider.notifier);
          if (serviceSingboxOptions.enableTun != next.enableTun ||
              serviceSingboxOptions.routerMode != next.routerMode ||
              serviceSingboxOptions.combineNetworks != next.combineNetworks) {
            loggy.debug("tun, router mode or combine networks changed, reconnecting");
            await connection.following(() async {
              await connection.toggleConnection();
              // The first toggle returns when the stop is sent; the status becomes Disconnected a
              // little later, through the status stream. A toggle before that finds Disconnecting
              // and does nothing, so the connection never came back: on Windows and Linux, where
              // the stop also tears down the admin service, VPN ↔ proxy modes always lost that race.
              await _untilDisconnected();
              await connection.toggleConnection();
            });
          } else {
            return await connection.following(
              () async => connection.reconnect(await ref.read(activeProfileProvider.future)),
            );
          }
          state = const AsyncData(false);
        }
      }
    }, fireImmediately: true);
    return false;
  }

  DateTime? _lastUpdate;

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
    if (jsonDecode(input) case final Map<String, dynamic> map) {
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
      if (map['route-rule'] case final Map<String, dynamic> rules) {
        await ref.read(rulesNotifierProvider.notifier).importOptions(rules);
      }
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
    ref.invalidateSelf();
  }
}
