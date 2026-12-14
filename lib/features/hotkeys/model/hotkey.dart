import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A modifier of a global hotkey, in the order a hotkey is written ("ctrl+alt+shift+meta+H").
/// Its [name] is what the native side reads (`com.hiddify.app/hotkeys`).
enum HotkeyModifier {
  ctrl,
  alt,
  shift,

  /// The Windows key, Command on macOS, Super on Linux.
  meta;

  /// The label on the key: these are not translated, keyboards print them in English.
  String label(TargetPlatform platform) => switch (this) {
    ctrl => platform == TargetPlatform.macOS ? 'Control' : 'Ctrl',
    alt => platform == TargetPlatform.macOS ? 'Option' : 'Alt',
    shift => 'Shift',
    meta => switch (platform) {
      TargetPlatform.macOS => 'Command',
      TargetPlatform.windows => 'Win',
      _ => 'Super',
    },
  };
}

/// A global hotkey: at least one modifier and one key, which every desktop can register.
///
/// Saved and sent to the native side as a compact string, "ctrl+alt+H": the modifiers in
/// [HotkeyModifier] order, then the key. [key] is one of [keys].
@immutable
class Hotkey {
  Hotkey(this.key, Set<HotkeyModifier> modifiers)
    : modifiers = Set.unmodifiable(
        HotkeyModifier.values.where(modifiers.contains),
      ) {
    if (!keys.contains(key)) throw ArgumentError.value(key, 'key', 'not a hotkey key');
    if (modifiers.isEmpty) throw ArgumentError.value(modifiers, 'modifiers', 'a hotkey needs a modifier');
  }

  final String key;

  /// In [HotkeyModifier] order.
  final Set<HotkeyModifier> modifiers;

  /// The keys every desktop maps (windows/runner/flutter_window.cpp, macos/Runner/GlobalHotkeys.swift,
  /// linux/global_hotkeys.cc): "A".."Z", "0".."9", "F1".."F12", "Space".
  static final List<String> keys = List.unmodifiable([
    for (var c = 'A'.codeUnitAt(0); c <= 'Z'.codeUnitAt(0); c++) String.fromCharCode(c),
    for (var d = 0; d <= 9; d++) '$d',
    for (var f = 1; f <= 12; f++) 'F$f',
    'Space',
  ]);

  /// The key [physicalKey] is, where it is on a US keyboard, or null when it is not one of [keys].
  /// The physical key, so that a letter is the same key under any keyboard layout, as the native
  /// side registers it.
  static String? keyOf(PhysicalKeyboardKey physicalKey) => _physicalKeys[physicalKey];

  static final Map<PhysicalKeyboardKey, String> _physicalKeys = {
    PhysicalKeyboardKey.keyA: 'A',
    PhysicalKeyboardKey.keyB: 'B',
    PhysicalKeyboardKey.keyC: 'C',
    PhysicalKeyboardKey.keyD: 'D',
    PhysicalKeyboardKey.keyE: 'E',
    PhysicalKeyboardKey.keyF: 'F',
    PhysicalKeyboardKey.keyG: 'G',
    PhysicalKeyboardKey.keyH: 'H',
    PhysicalKeyboardKey.keyI: 'I',
    PhysicalKeyboardKey.keyJ: 'J',
    PhysicalKeyboardKey.keyK: 'K',
    PhysicalKeyboardKey.keyL: 'L',
    PhysicalKeyboardKey.keyM: 'M',
    PhysicalKeyboardKey.keyN: 'N',
    PhysicalKeyboardKey.keyO: 'O',
    PhysicalKeyboardKey.keyP: 'P',
    PhysicalKeyboardKey.keyQ: 'Q',
    PhysicalKeyboardKey.keyR: 'R',
    PhysicalKeyboardKey.keyS: 'S',
    PhysicalKeyboardKey.keyT: 'T',
    PhysicalKeyboardKey.keyU: 'U',
    PhysicalKeyboardKey.keyV: 'V',
    PhysicalKeyboardKey.keyW: 'W',
    PhysicalKeyboardKey.keyX: 'X',
    PhysicalKeyboardKey.keyY: 'Y',
    PhysicalKeyboardKey.keyZ: 'Z',
    PhysicalKeyboardKey.digit0: '0',
    PhysicalKeyboardKey.digit1: '1',
    PhysicalKeyboardKey.digit2: '2',
    PhysicalKeyboardKey.digit3: '3',
    PhysicalKeyboardKey.digit4: '4',
    PhysicalKeyboardKey.digit5: '5',
    PhysicalKeyboardKey.digit6: '6',
    PhysicalKeyboardKey.digit7: '7',
    PhysicalKeyboardKey.digit8: '8',
    PhysicalKeyboardKey.digit9: '9',
    PhysicalKeyboardKey.f1: 'F1',
    PhysicalKeyboardKey.f2: 'F2',
    PhysicalKeyboardKey.f3: 'F3',
    PhysicalKeyboardKey.f4: 'F4',
    PhysicalKeyboardKey.f5: 'F5',
    PhysicalKeyboardKey.f6: 'F6',
    PhysicalKeyboardKey.f7: 'F7',
    PhysicalKeyboardKey.f8: 'F8',
    PhysicalKeyboardKey.f9: 'F9',
    PhysicalKeyboardKey.f10: 'F10',
    PhysicalKeyboardKey.f11: 'F11',
    PhysicalKeyboardKey.f12: 'F12',
    PhysicalKeyboardKey.space: 'Space',
  };

  /// Reads "ctrl+alt+H" (any case, spaces around the parts allowed); null when it is empty or not
  /// a valid hotkey: an unknown or repeated modifier, no modifier, or a key not in [keys].
  static Hotkey? tryParse(String value) {
    final parts = value.split('+').map((part) => part.trim()).toList();
    if (parts.length < 2 || parts.any((part) => part.isEmpty)) return null;
    final key = _normalizeKey(parts.last);
    if (key == null) return null;
    final modifiers = <HotkeyModifier>{};
    for (final part in parts.take(parts.length - 1)) {
      final modifier = HotkeyModifier.values.where((m) => m.name == part.toLowerCase()).firstOrNull;
      if (modifier == null || !modifiers.add(modifier)) return null;
    }
    return Hotkey(key, modifiers);
  }

  /// [tryParse], throwing a [FormatException] for a value that is not a hotkey.
  factory Hotkey.fromJson(String value) =>
      tryParse(value) ?? (throw FormatException('not a hotkey', value));

  static String? _normalizeKey(String key) {
    final upper = key.toUpperCase();
    if (upper == 'SPACE') return 'Space';
    return keys.contains(upper) ? upper : null;
  }

  /// "ctrl+alt+H".
  String toJson() => [...modifiers.map((m) => m.name), key].join('+');

  /// What the user reads: "Ctrl+Alt+H", with this platform's names of the modifiers.
  String present(TargetPlatform platform) => [...modifiers.map((m) => m.label(platform)), key].join('+');

  /// The map the native side reads in `setHotkeys`.
  Map<String, Object> toChannel(int id) => {'id': id, 'key': key, 'modifiers': modifiers.map((m) => m.name).toList()};

  @override
  bool operator ==(Object other) => other is Hotkey && other.key == key && setEquals(other.modifiers, modifiers);

  @override
  int get hashCode => Object.hash(key, Object.hashAllUnordered(modifiers));

  @override
  String toString() => toJson();
}
