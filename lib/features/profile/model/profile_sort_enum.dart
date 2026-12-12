import 'package:hiddify/core/localization/translations.dart';
import 'package:material_ui/material_ui.dart';

enum ProfilesSort {
  lastUpdate,
  name,

  /// The order the user moved the profiles into by hand.
  manual;

  String present(TranslationsEn t) {
    return switch (this) {
      lastUpdate => t.dialogs.sortProfiles.sort.lastUpdate,
      name => t.dialogs.sortProfiles.sort.name,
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
      // a direction means nothing for an order the user chose
      manual => null,
    };
  }

  IconData get icon => switch (this) {
    lastUpdate => Icons.history_rounded,
    name => Icons.sort_by_alpha_rounded,
    manual => Icons.swap_vert_rounded,
  };
}

enum SortMode { ascending, descending }
