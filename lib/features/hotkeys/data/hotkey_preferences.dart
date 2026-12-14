import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hiddify/features/hotkeys/model/hotkey.dart';
import 'package:hooks_riverpod/legacy.dart';

/// What a global hotkey does. [id] is the number the native side reports in `pressed`.
enum HotkeyAction {
  toggleConnection(1, 'hotkey_toggle_connection'),
  cycleServiceMode(2, 'hotkey_cycle_service_mode');

  const HotkeyAction(this.id, this.preferenceKey);

  final int id;
  final String preferenceKey;

  static HotkeyAction? byId(int id) => values.where((action) => action.id == id).firstOrNull;

  /// The hotkey the user set for this action; null (saved as "") when off, the default.
  StateNotifierProvider<PreferencesNotifier<Hotkey?, String>, Hotkey?> get preference => switch (this) {
    toggleConnection => HotkeyPreferences.toggleConnection,
    cycleServiceMode => HotkeyPreferences.cycleServiceMode,
  };
}

abstract class HotkeyPreferences {
  static final toggleConnection = _create(HotkeyAction.toggleConnection.preferenceKey);

  static final cycleServiceMode = _create(HotkeyAction.cycleServiceMode.preferenceKey);

  // A saved value that is no longer valid reads as off.
  static StateNotifierProvider<PreferencesNotifier<Hotkey?, String>, Hotkey?> _create(String key) =>
      PreferencesNotifier.create<Hotkey?, String>(
        key,
        null,
        mapFrom: Hotkey.tryParse,
        mapTo: (value) => value?.toJson() ?? '',
      );
}
