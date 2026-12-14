import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/hotkeys/data/hotkey_preferences.dart';
import 'package:hiddify/features/hotkeys/model/hotkey.dart';
import 'package:hiddify/features/hotkeys/notifier/global_hotkeys_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The global hotkeys in Settings: a tile per action with its hotkey, or Off. Desktop only.
class HotkeysSection extends ConsumerWidget {
  const HotkeysSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
          child: Text(
            t.pages.settings.hotkeys.title,
            style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
        const _HotkeyTile(HotkeyAction.toggleConnection, icon: Icons.power_settings_new_rounded),
        const _HotkeyTile(HotkeyAction.cycleServiceMode, icon: Icons.swap_horiz_rounded),
      ],
    );
  }
}

class _HotkeyTile extends ConsumerWidget {
  const _HotkeyTile(this.action, {required this.icon});

  final HotkeyAction action;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final hotkey = ref.watch(action.preference);
    final failed = hotkey != null && ref.watch(globalHotkeysNotifierProvider).contains(action);
    final platform = defaultTargetPlatform;
    final title = _title(t, action);
    final errorColor = Theme.of(context).colorScheme.error;
    final shown = hotkey?.present(platform) ?? t.pages.settings.hotkeys.off;

    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: failed
          ? Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$shown\n'),
                  TextSpan(
                    text: PlatformUtils.isLinux
                        ? t.pages.settings.hotkeys.failedLinux
                        : t.pages.settings.hotkeys.failed,
                    style: TextStyle(color: errorColor),
                  ),
                ],
              ),
            )
          : Text(shown),
      trailing: failed ? Icon(Icons.warning_amber_rounded, color: errorColor) : null,
      onTap: () async {
        final taken = {
          for (final other in HotkeyAction.values)
            if (other != action) ?ref.read(other.preference),
        };
        final preference = ref.read(action.preference.notifier);
        final hotkeys = ref.read(globalHotkeysNotifierProvider.notifier);
        // nothing is registered while recording, so a hotkey already set reaches the dialog
        await hotkeys.pauseForRecording();
        try {
          if (!context.mounted) return;
          final result = await showDialog<_Recorded>(
            context: context,
            builder: (_) => _RecordHotkeyDialog(title: title, current: hotkey, taken: taken),
          );
          if (result != null) await preference.update(result.hotkey);
        } finally {
          await hotkeys.resumeAfterRecording();
        }
      },
    );
  }
}

String _title(Translations t, HotkeyAction action) => switch (action) {
  HotkeyAction.toggleConnection => t.pages.settings.hotkeys.toggleConnection,
  HotkeyAction.cycleServiceMode => t.pages.settings.hotkeys.cycleServiceMode,
};

/// What the dialog recorded: a hotkey, or null when the user cleared it.
typedef _Recorded = ({Hotkey? hotkey});

/// Records the next key combination pressed. Esc cancels, Clear turns the hotkey off.
class _RecordHotkeyDialog extends ConsumerStatefulWidget {
  const _RecordHotkeyDialog({required this.title, required this.current, required this.taken});

  final String title;
  final Hotkey? current;

  /// The hotkeys of the other actions.
  final Set<Hotkey> taken;

  @override
  ConsumerState<_RecordHotkeyDialog> createState() => _RecordHotkeyDialogState();
}

class _RecordHotkeyDialogState extends ConsumerState<_RecordHotkeyDialog> {
  String? _error;

  static final _modifierKeys = <LogicalKeyboardKey>{
    LogicalKeyboardKey.control,
    LogicalKeyboardKey.controlLeft,
    LogicalKeyboardKey.controlRight,
    LogicalKeyboardKey.alt,
    LogicalKeyboardKey.altLeft,
    LogicalKeyboardKey.altRight,
    LogicalKeyboardKey.altGraph,
    LogicalKeyboardKey.shift,
    LogicalKeyboardKey.shiftLeft,
    LogicalKeyboardKey.shiftRight,
    LogicalKeyboardKey.meta,
    LogicalKeyboardKey.metaLeft,
    LogicalKeyboardKey.metaRight,
    LogicalKeyboardKey.capsLock,
    LogicalKeyboardKey.numLock,
    LogicalKeyboardKey.fn,
  };

  static Set<HotkeyModifier> _pressedModifiers() {
    final keyboard = HardwareKeyboard.instance;
    return {
      if (keyboard.isControlPressed) HotkeyModifier.ctrl,
      if (keyboard.isAltPressed) HotkeyModifier.alt,
      if (keyboard.isShiftPressed) HotkeyModifier.shift,
      if (keyboard.isMetaPressed) HotkeyModifier.meta,
    };
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final t = ref.read(translationsProvider).requireValue;
    if (event is KeyUpEvent || _modifierKeys.contains(event.logicalKey)) {
      // the modifiers held so far are shown
      setState(() {});
      return KeyEventResult.handled;
    }
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    final key = Hotkey.keyOf(event.physicalKey);
    final modifiers = _pressedModifiers();
    final hotkey = key != null && modifiers.isNotEmpty ? Hotkey(key, modifiers) : null;
    if (hotkey != null && !widget.taken.contains(hotkey)) {
      Navigator.of(context).pop<_Recorded>((hotkey: hotkey));
      return KeyEventResult.handled;
    }
    setState(() {
      _error = switch (hotkey) {
        _ when key == null => t.pages.settings.hotkeys.unsupportedKey,
        null => t.pages.settings.hotkeys.needModifier(meta: HotkeyModifier.meta.label(defaultTargetPlatform)),
        _ => t.pages.settings.hotkeys.inUse,
      };
    });
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final platform = defaultTargetPlatform;
    final held = _pressedModifiers();
    final shown = held.isNotEmpty
        ? [...HotkeyModifier.values.where(held.contains).map((m) => m.label(platform)), '…'].join('+')
        : widget.current?.present(platform) ?? t.pages.settings.hotkeys.off;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: AlertDialog(
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.pages.settings.hotkeys.recordMsg(meta: HotkeyModifier.meta.label(platform))),
            const SizedBox(height: 16),
            Text(
              shown,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleLarge,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
        actions: [
          if (widget.current != null)
            TextButton(
              onPressed: () => Navigator.of(context).pop<_Recorded>((hotkey: null)),
              child: Text(t.common.clear),
            ),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
        ],
      ),
    );
  }
}
