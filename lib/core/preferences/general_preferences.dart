import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hiddify/core/logger/ring/log_ring.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/preferences/actions_at_closing.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/features/profile/model/profile_sort_enum.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/legacy.dart' show StateNotifierProvider;
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

bool _debugIntroPage = false;

abstract class Preferences {
  static final introCompleted = PreferencesNotifier.create(
    "intro_completed",
    false,
    overrideValue: _debugIntroPage && kDebugMode ? false : null,
  );

  // Null means that auto selection has not been performed yet.
  static final autoAppsSelectionRegion = PreferencesNotifier.create<Region?, String?>(
    "auto_apps_selection_region",
    null,
    mapFrom: (value) => value == null || value.isEmpty ? null : Region.values.byName(value),
    mapTo: (value) => value == null ? '' : value.name,
  );

  static final autoAppsSelectionLastUpdate = PreferencesNotifier.create<DateTime?, String?>(
    "auto_apps_selection_last_update",
    null,
    mapFrom: (value) => value == null ? null : DateTime.tryParse(value),
    mapTo: (value) => value?.toIso8601String(),
  );

  // Set when the user turns auto selection off by hand. Until then it comes on by itself when App-based routing
  // is turned on.
  static final autoAppsSelectionOffByUser = PreferencesNotifier.create<bool, bool>(
    "auto_apps_selection_off_by_user",
    false,
  );

  // Set when the user picks an auto mode, until the main group is moved to the mode's group: the
  // core keeps the main group's last pick over the mode, also across a restart (#2522).
  static final autoModeSelectPending = PreferencesNotifier.create<bool, bool>("auto_mode_select_pending", false);

  /// The user's last pick in each selectable proxy group, by group tag. On the desktop each service
  /// mode can run its own core (the VPN service, the proxy engine), and each core remembers only the
  /// picks made in it: this one is shared by them all (#3078).
  static final selectedProxies = PreferencesNotifier.create<Map<String, String>, String>(
    "selected_proxies",
    const {},
    mapFrom: (value) => Map<String, String>.from(jsonDecode(value) as Map),
    mapTo: jsonEncode,
  );

  // Set once the system's own screen recording prompt was shown: it shows only once, so after that
  // the app explains where to turn the permission on.
  static final screenRecordingAsked = PreferencesNotifier.create<bool, bool>("screen_recording_asked", false);

  static final includeApps = PreferencesNotifier.create<List<String>, List<String>>(
    "per_app_proxy_include_list",
    <String>[],
  );

  static final excludeApps = PreferencesNotifier.create<List<String>, List<String>>(
    "per_app_proxy_exclude_list",
    <String>[],
  );

  static final windowMaximized = PreferencesNotifier.create<bool, bool>("window_maximized", false);

  /// Whether the proxy list shows the sleeping proxies keep top leaves at rest: open at first, then as the
  /// user left it.
  static final showSleepingProxies = PreferencesNotifier.create<bool, bool>("show_sleeping_proxies", true);

  /// The newest crash report the user was offered, by name, so each crash is offered once.
  static final lastSeenCrashReport = PreferencesNotifier.create<String, String>("last_seen_crash_report", "");

  /// When that report's crash happened (RFC 3339, UTC): a crash from before it is not offered
  /// either, so an older report never comes back once a newer one was offered (#2852). The first
  /// start of a new version sets it to its own time: older crashes are the old version's (#3037).
  static final lastSeenCrashAt = PreferencesNotifier.create<String, String>("last_seen_crash_at", "");

  /// The app version that last looked at the crash reports: a crash from an older version is dropped.
  static final crashReportsVersion = PreferencesNotifier.create<String, String>("crash_reports_version", "");

  /// "Don't show again" on the dialog that says the device closed Hiddify: such an end of a run is
  /// not shown any more; a crash still is.
  static final hideClosedByDevice = PreferencesNotifier.create<bool, bool>("hide_closed_by_device", false);

  static final windowPosition = PreferencesNotifier.create<Offset?, String?>(
    "window_position",
    null,
    mapFrom: (value) {
      if (value == null) return null;
      final list = value.split(',').map((e) => double.tryParse(e)).toList();
      return Offset(list[0]!, list[1]!);
    },
    mapTo: (value) {
      if (value == null) return null;
      return "${value.dx},${value.dy}";
    },
  );

  static final windowSize = PreferencesNotifier.create<Size, String>(
    "window_size",
    defaultWindowSize,
    mapFrom: (value) {
      final list = value.split(',').map((e) => double.tryParse(e)).toList();
      return Size(list[0]!, list[1]!);
    },
    mapTo: (value) => "${value.width},${value.height}",
  );

  /// Android: the exported shortcut activity connects and disconnects, for launchers' shortcuts,
  /// Tasker and other apps; off, it only opens the app. Android cannot tell who asked, so it is all
  /// or none. Read natively (Settings.externalControl).
  static final externalControl = PreferencesNotifier.create<bool, bool>("external_control", true);

  static final silentStart = PreferencesNotifier.create<bool, bool>("silent_start", false);

  /// Desktop: a hidden window keeps its Dock icon (macOS) or its taskbar button (Windows, Linux).
  static final keepInDock = PreferencesNotifier.create<bool, bool>("keep_in_dock", false);

  /// Desktop: the connected tray icon carries the service mode's letter.
  static final trayModeLetter = PreferencesNotifier.create<bool, bool>("tray_mode_letter", false);

  static final disableMemoryLimit = PreferencesNotifier.create<bool, bool>(
    "disable_memory_limit",
    // On where the system ends an app for its memory: iOS above the Network Extension's cap, Android
    // when the device runs short of it (hiddify-app#3214). Android's limit is far above what the core
    // needs (DeviceMemory.kt): near a limit the GC runs all the time and the connection lags (#2521).
    !(PlatformUtils.isIOS || PlatformUtils.isAndroid),
  );

  // iOS only: kept in step with the native side, which applies it (see VPNManager.setAlwaysOn).
  static final alwaysOnVpn = PreferencesNotifier.create<bool, bool>("always_on_vpn", false);

  static final perAppProxyEnabled = PreferencesNotifier.create<bool, bool>("per_app_proxy_enabled", false);

  // Kept while App-based routing is off, for when it is turned on again.
  static final perAppProxyMode = PreferencesNotifier.create<AppProxyMode, String>(
    "per_app_proxy_mode",
    AppProxyMode.exclude,
    mapFrom: AppProxyMode.values.byName,
    mapTo: (value) => value.name,
  );

  // The mode in use, or null while App-based routing is off.
  static final perAppProxyModeInUse = Provider<AppProxyMode?>(
    (ref) => ref.watch(perAppProxyEnabled) ? ref.watch(perAppProxyMode) : null,
  );

  /// The rows the quick settings sheet shows, by key: `mode`, `combine` (ConfigOptions.combineNetworks)
  /// and the QuickToggle keys (the kill switch keeps its own
  /// ConfigOptions.killSwitchInQuickSettings). The defaults are the rows it always had.
  static final quickSettingsItems = PreferencesNotifier.create<List<String>, List<String>>(
    "quick_settings_items",
    <String>["mode", "lan", "extra", "unblocker"],
  );

  static final markNewProfileActive = PreferencesNotifier.create<bool, bool>("mark_new_profile_active", true);

  static final dynamicNotification = PreferencesNotifier.create<bool, bool>("dynamic_notification", true);

  /// The beta channel: updates to pre-releases (a .dev tag, or one still a pre-release on GitHub)
  /// too, not only to stable releases.
  static final betaUpdates = PreferencesNotifier.create<bool, bool>("beta_updates", false);

  /// Whether a copy that updates itself (outside a store) looks for a new version on its own, once a
  /// day after the start. A check from About runs either way.
  static final autoCheckUpdates = PreferencesNotifier.create<bool, bool>("auto_check_updates", true);

  /// The dev build (version+build) that last joined the beta channel on its own, so that a dev
  /// build joins it once and the user can still leave it.
  static final betaUpdatesJoinedBy = PreferencesNotifier.create<String, String>("beta_updates_joined_by", "");

  static final startedByUser = PreferencesNotifier.create<bool, bool>("started_by_user", false);

  static final storeReviewedByUser = PreferencesNotifier.create<bool, bool>("store_reviewed_by_user", false);

  /// When this install first ran past the intro, so the Telegram channel is offered only after a while of use.
  static final firstUsedAt = PreferencesNotifier.create<DateTime?, String?>(
    "first_used_at",
    null,
    mapFrom: (value) => value == null ? null : DateTime.tryParse(value),
    mapTo: (value) => value?.toIso8601String(),
  );

  /// When the Telegram channel was last offered: it is offered again a month later.
  static final telegramChannelOfferedAt = PreferencesNotifier.create<DateTime?, String?>(
    "telegram_channel_offered_at",
    null,
    mapFrom: (value) => value == null ? null : DateTime.tryParse(value),
    mapTo: (value) => value?.toIso8601String(),
  );

  static final actionAtClose = PreferencesNotifier.create<ActionsAtClosing, String>(
    "action_at_close",
    ActionsAtClosing.ask,
    mapFrom: ActionsAtClosing.values.byName,
    mapTo: (value) => value.name,
  );

  static final warpConsentGiven = PreferencesNotifier.create<bool, bool>("warp-consent-given", false);

  static final psiphonConsentGiven = PreferencesNotifier.create<bool, bool>("psiphon-consent-given", false);

  /// Whether the user agreed to the terms of [mode]'s provider (WARP, Psiphon); null for a mode
  /// with no terms.
  static StateNotifierProvider<PreferencesNotifier<bool, bool>, bool>? chainConsent(ChainMode mode) => switch (mode) {
    ChainMode.warp => warpConsentGiven,
    ChainMode.psiphon => psiphonConsentGiven,
    ChainMode.profile => null,
  };

  /// How many records the in-memory log ring keeps. Saved, so a size picked
  /// once while chasing a bug is still there on the next run.
  static final logBufferSize = PreferencesNotifier.create<int, int>("log-buffer-size", 1000);

  /// The level filter on the logs page. Saved, so the page opens on the level
  /// picked last time.
  ///
  /// Starts at warn: below that the page is mostly the app narrating itself,
  /// which buries the lines somebody opened this page to find.
  static final logFilterLevel = PreferencesNotifier.create<Level, String>(
    "log-filter-level",
    Level.WARNING,
    mapFrom: (value) => Level.LEVELS.firstWhere((level) => level.name == value),
    mapTo: (value) => value.name,
  );

  /// The category filter on the logs page, saved the same way. Null shows every
  /// category.
  static final logFilterCategory = PreferencesNotifier.create<LogCategory?, String?>(
    "log-filter-category",
    null,
    mapFrom: (value) => value == null || value.isEmpty ? null : LogCategory.values.byName(value),
    mapTo: (value) => value == null ? '' : value.name,
  );

  static final profilesSort = PreferencesNotifier.create<({ProfilesSort by, SortMode mode}), String>(
    "profiles_sort",
    (by: ProfilesSort.lastUpdate, mode: SortMode.descending),
    mapFrom: (value) {
      final parts = value.split(":");
      return (
        by: ProfilesSort.values.asNameMap()[parts.first] ?? ProfilesSort.lastUpdate,
        mode: SortMode.values.asNameMap()[parts.last] ?? SortMode.descending,
      );
    },
    mapTo: (value) => "${value.by.name}:${value.mode.name}",
  );

  /// The quick filter above the profiles list. The search text is not kept:
  /// coming back to a list that is silently narrowed by an old search reads
  /// as profiles having vanished.
  static final profilesFilter = PreferencesNotifier.create<ProfileListFilter, String>(
    "profiles_filter",
    ProfileListFilter.all,
    mapFrom: (value) => ProfileListFilter.values.asNameMap()[value] ?? ProfileListFilter.all,
    mapTo: (value) => value.name,
  );
}
