import 'package:flutter/widgets.dart';

/// Makes an arrow key move the focus out of a text field when the caret cannot move that way: at
/// the start or end of the text, or on its first or last line. Elsewhere the arrow moves the caret
/// as usual.
///
/// A text field takes all four arrow keys for its caret and never hands one to focus traversal,
/// even when the caret has nowhere to go. A TV remote has only the arrows and OK, so once a field
/// had the focus nothing else could get it back: in the crash report dialog, Continue could not
/// be reached (#2658). An Android EditText does the same as this: an arrow it cannot use moves
/// the focus.
///
/// Above the app, it covers every text field: [EditableText] lets an ancestor override the
/// actions of its caret intents.
class ArrowKeysLeaveTextField extends StatelessWidget {
  const ArrowKeysLeaveTextField({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Actions(
      actions: {
        ExtendSelectionByCharacterIntent: _LeaveAtEdge<ExtendSelectionByCharacterIntent>(
          (intent) => intent.forward ? TraversalDirection.right : TraversalDirection.left,
        ),
        // The up and down arrows' override is found under this base class before Flutter 3.50 and
        // under the line intent since. Both keep the base class as the type argument: the field's
        // own action, which callingAction is cast to, is typed with it, and a line-intent type
        // argument fails that cast on every up or down arrow.
        DirectionalCaretMovementIntent: _LeaveAtEdge<DirectionalCaretMovementIntent>(_vertical),
        ExtendSelectionVerticallyToAdjacentLineIntent: _LeaveAtEdge<DirectionalCaretMovementIntent>(_vertical),
      },
      child: child,
    );
  }

  static TraversalDirection _vertical(DirectionalCaretMovementIntent intent) =>
      intent.forward ? TraversalDirection.down : TraversalDirection.up;
}

/// Runs the field's own caret action, and moves the focus when it left the selection as it was.
class _LeaveAtEdge<T extends DirectionalCaretMovementIntent> extends ContextAction<T> {
  _LeaveAtEdge(this.direction);

  /// Which way the key points: the arrow left is `forward: false` in every text direction.
  final TraversalDirection Function(T intent) direction;

  @override
  bool get isActionEnabled => callingAction?.isActionEnabled ?? false;

  @override
  bool consumesKey(T intent) => callingAction?.consumesKey(intent) ?? false;

  @override
  Object? invoke(T intent, [BuildContext? context]) {
    final field = context?.findAncestorStateOfType<EditableTextState>();
    final before = field?.textEditingValue.selection;
    final result = callingAction?.invoke(intent);
    // shift extends a selection: that one stays in the field
    if (field != null && field.mounted && intent.collapseSelection && field.textEditingValue.selection == before) {
      field.widget.focusNode.focusInDirection(direction(intent));
    }
    return result;
  }
}
