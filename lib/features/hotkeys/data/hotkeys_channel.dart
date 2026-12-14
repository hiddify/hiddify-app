import 'package:flutter/services.dart';
import 'package:hiddify/features/hotkeys/model/hotkey.dart';

/// The native side of the global hotkeys: channel `com.hiddify.app/hotkeys`, held by
/// windows/runner/flutter_window.cpp, macos/Runner/GlobalHotkeys.swift and linux/global_hotkeys.cc.
abstract interface class HotkeysChannel {
  /// Registers [hotkeys] (by id), replacing every hotkey registered before; an empty map
  /// unregisters all. Answers the ids that could not be registered: taken by another app, or not
  /// supported on this desktop (Wayland).
  Future<Set<int>> setHotkeys(Map<int, Hotkey> hotkeys);

  /// [onPressed] is called with the id of a registered hotkey the user pressed; null stops it.
  void setPressedHandler(void Function(int id)? onPressed);
}

class MethodHotkeysChannel implements HotkeysChannel {
  static const _channel = MethodChannel('com.hiddify.app/hotkeys');

  @override
  Future<Set<int>> setHotkeys(Map<int, Hotkey> hotkeys) async {
    final failed = await _channel.invokeListMethod<int>('setHotkeys', [
      for (final MapEntry(key: id, value: hotkey) in hotkeys.entries) hotkey.toChannel(id),
    ]);
    return failed?.toSet() ?? const {};
  }

  @override
  void setPressedHandler(void Function(int id)? onPressed) {
    if (onPressed == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'pressed' && call.arguments is int) onPressed(call.arguments as int);
    });
  }
}
