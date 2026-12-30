import 'package:hiddify/core/localization/translations.dart';
import 'package:material_ui/material_ui.dart';

enum ProfilesSort {
  lastUpdate,
  name,

  /// Soonest expiry first (or latest, flipped). Profiles without an expiry
  /// stand last in either direction.
  expiry,

  /// Most traffic used first (or least, flipped).
  trafficUsed,

  /// Least traffic left first (or most, flipped). Unlimited subscriptions
  /// stand last in either direction.
  trafficRemaining,

  /// The order the user moved the profiles into by hand.
  manual;

  String present(TranslationsEn t) {
    return switch (this) {
      lastUpdate => t.dialogs.sortProfiles.sort.lastUpdate,
      name => t.dialogs.sortProfiles.sort.name,
      expiry => t.dialogs.sortProfiles.sort.expiry,
      trafficUsed => t.dialogs.sortProfiles.sort.trafficUsed,
      trafficRemaining => t.dialogs.sortProfiles.sort.trafficRemaining,
      manual => t.dialogs.sortProfiles.sort.manual,
    };
  }

  /// Human-readable label for the current sort direction, worded per type;
  /// null for a sort that has no direction.
  String? directionLabel(TranslationsEn t, SortMode mode) {
    return switch (this) {
      lastUpdate =>
        mode == SortMode.descending
            ? t.dialogs.sortProfiles.direction.newestFirst
            : t.dialogs.sortProfiles.direction.oldestFirst,
      name => mode == SortMode.ascending ? "A → Z" : "Z → A",
      expiry =>
        mode == SortMode.ascending
            ? t.dialogs.sortProfiles.direction.soonestFirst
            : t.dialogs.sortProfiles.direction.latestFirst,
      trafficUsed =>
        mode == SortMode.descending
            ? t.dialogs.sortProfiles.direction.mostFirst
            : t.dialogs.sortProfiles.direction.leastFirst,
      trafficRemaining =>
        mode == SortMode.ascending
            ? t.dialogs.sortProfiles.direction.leastFirst
            : t.dialogs.sortProfiles.direction.mostFirst,
      // a direction means nothing for an order the user chose
      manual => null,
    };
  }

  IconData get icon => switch (this) {
    lastUpdate => Icons.history_rounded,
    name => Icons.sort_by_alpha_rounded,
    expiry => Icons.event_rounded,
    trafficUsed => Icons.data_usage_rounded,
    trafficRemaining => Icons.battery_charging_full_rounded,
    manual => Icons.swap_vert_rounded,
  };
}

enum SortMode { ascending, descending }
