import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Holding a button in [child] with a keyboard's or a TV remote's activate key, as a finger holds it.
/// A button hears only a press from those keys, also again and again while one is held down.
///
/// While [enabled], a press of the key is a hold and not a tap: [onHoldStart] when it goes down,
/// [onHoldEnd] when it comes up, [onHoldCancel] when the focus leaves first. A key that began a hold
/// stays the hold's until it comes up, also when the hold ended what it was for: its repeats must
/// not press the button that then means something else.
class KeyHold extends StatefulWidget {
  const KeyHold({
    super.key,
    required this.enabled,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onHoldCancel,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final VoidCallback onHoldCancel;
  final Widget child;

  /// The keys that press a focused button (WidgetsApp's default shortcuts).
  static final activateKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.gameButtonA,
  };

  @override
  State<KeyHold> createState() => _KeyHoldState();
}

class _KeyHoldState extends State<KeyHold> {
  LogicalKeyboardKey? _held;

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event.logicalKey == _held) {
      if (event is KeyUpEvent) {
        _held = null;
        widget.onHoldEnd();
      }
      return KeyEventResult.handled;
    }
    if (!widget.enabled || !KeyHold.activateKeys.contains(event.logicalKey)) return KeyEventResult.ignored;
    if (event is KeyDownEvent && _held == null) {
      _held = event.logicalKey;
      widget.onHoldStart();
    }
    // a repeat of a press from before the hold was there (the one that connected) is no press either
    return event is KeyUpEvent ? KeyEventResult.ignored : KeyEventResult.handled;
  }

  void _onFocusChange(bool focused) {
    if (focused || _held == null) return;
    _held = null;
    widget.onHoldCancel();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: _onKey,
    onFocusChange: _onFocusChange,
    child: widget.child,
  );
}
