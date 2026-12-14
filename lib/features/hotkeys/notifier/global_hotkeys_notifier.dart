import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hiddify/features/desktop_control/desktop_actions.dart';
import 'package:hiddify/features/hotkeys/data/hotkey_preferences.dart';
import 'package:hiddify/features/hotkeys/data/hotkeys_channel.dart';
import 'package:hiddify/features/hotkeys/model/hotkey.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'global_hotkeys_notifier.g.dart';

@Riverpod(keepAlive: true)
HotkeysChannel hotkeysChannel(Ref ref) => MethodHotkeysChannel();

/// What a hotkey does: the same as the tray's items (desktop_actions.dart), with the same limits
/// of the kill switch.
class HotkeyActions {
  HotkeyActions(this._ref);

  final Ref _ref;

  /// Why [action] did not happen; null when it did.
  Future<String?> run(HotkeyAction action) => switch (action) {
    HotkeyAction.toggleConnection => toggleConnectionFromDesktop(_ref),
    HotkeyAction.cycleServiceMode => cycleServiceModeFromDesktop(_ref),
  };
}

@Riverpod(keepAlive: true)
HotkeyActions hotkeyActions(Ref ref) => HotkeyActions(ref);

/// Registers the global hotkeys the user set ([HotkeyPreferences]) with the system, again whenever
/// one changes, and runs an action when its hotkey is pressed, whichever app has the focus.
///
/// The state is the actions whose hotkey could not be registered: taken by another app, set for
/// both actions, or not supported on this desktop (Wayland). Desktop only.
@Riverpod(keepAlive: true)
class GlobalHotkeysNotifier extends _$GlobalHotkeysNotifier with AppLogger {
  bool _recording = false;

  @override
  Set<HotkeyAction> build() {
    if (!PlatformUtils.isDesktop) return const {};
    final channel = ref.watch(hotkeysChannelProvider);
    channel.setPressedHandler(_onPressed);
    ref.onDispose(() => channel.setPressedHandler(null));
    for (final action in HotkeyAction.values) {
      ref.listen(action.preference, (_, _) => _applyLogged());
    }
    _applyLogged();
    return const {};
  }

  /// While the settings page records a new hotkey, no hotkey is registered: the system would
  /// otherwise keep the keys of a hotkey already set from reaching the page.
  Future<void> pauseForRecording() {
    _recording = true;
    return _apply();
  }

  /// Registers the hotkeys again after [pauseForRecording].
  Future<void> resumeAfterRecording() {
    _recording = false;
    return _apply();
  }

  // One registration at a time, in order: a change that comes while one runs is registered by
  // one more run after it, with the values of that moment.
  Future<void>? _running;
  bool _stale = false;

  Future<void> _apply() {
    _stale = true;
    return _running ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_stale) {
        _stale = false;
        await _register();
      }
    } finally {
      _running = null;
    }
  }

  void _applyLogged() {
    _apply().catchError((Object e, StackTrace st) => loggy.error("[hotkeys] error", e, st));
  }

  Future<void> _register() async {
    final recording = _recording;
    final wanted = <int, Hotkey>{};
    final failed = <HotkeyAction>{};
    if (!recording) {
      for (final action in HotkeyAction.values) {
        final hotkey = ref.read(action.preference);
        if (hotkey == null) continue;
        // the same keys for two actions: the first keeps them, the other is reported
        if (wanted.containsValue(hotkey)) {
          failed.add(action);
          continue;
        }
        wanted[action.id] = hotkey;
      }
    }
    Set<int> failedIds;
    try {
      failedIds = await ref.read(hotkeysChannelProvider).setHotkeys(wanted);
    } on MissingPluginException {
      // a build without the native side
      failedIds = wanted.keys.toSet();
    } on PlatformException catch (e, st) {
      loggy.warning("[hotkeys] registering failed", e, st);
      failedIds = wanted.keys.toSet();
    }
    failed.addAll(HotkeyAction.values.where((action) => failedIds.contains(action.id)));
    if (failed.isNotEmpty) loggy.info("[hotkeys] not registered: ${failed.map((a) => a.name).join(', ')}");
    // while recording nothing is registered: the page keeps showing what was before
    if (!recording) state = failed;
  }

  // Actions run one after the other, in the order their keys were pressed.
  Future<void> _actions = Future.value();

  void _onPressed(int id) {
    final action = HotkeyAction.byId(id);
    if (action == null || _recording) return;
    loggy.debug("[hotkeys] pressed: [${action.name}]");
    _actions = _actions.then((_) => _run(action));
  }

  Future<void> _run(HotkeyAction action) async {
    try {
      final refusal = await ref.read(hotkeyActionsProvider).run(action);
      if (refusal != null) loggy.info("[hotkeys] [${action.name}] refused: $refusal");
    } catch (e, st) {
      loggy.error("[hotkeys] [${action.name}] failed", e, st);
    }
  }
}
