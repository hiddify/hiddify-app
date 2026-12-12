import 'package:material_ui/material_ui.dart';

/// One line whose text changes in turn: the old text fades out in the first half, then the new one
/// fades in with a small lift, so the two never share the line.
class SlidingText extends StatelessWidget {
  const SlidingText(
    this.text, {
    super.key,
    this.style,
    this.leading,
    this.duration = const Duration(milliseconds: 560),
  });

  final String text;
  final TextStyle? style;

  /// Shown before the text and changing with it, such as a warning's icon.
  final Widget? leading;

  /// The whole change, out and in.
  final Duration duration;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration,
    // for the outgoing text the animation runs backwards, so this interval is its first half
    switchInCurve: const Interval(.5, 1, curve: Curves.easeOutCubic),
    switchOutCurve: const Interval(.5, 1, curve: Curves.easeInCubic),
    layoutBuilder: (current, previous) =>
        Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(animation),
        child: child,
      ),
    ),
    child: leading == null
        ? Text(text, key: ValueKey(text), maxLines: 1, overflow: TextOverflow.ellipsis, style: style)
        : Row(
            key: ValueKey(text),
            mainAxisSize: MainAxisSize.min,
            children: [
              leading!,
              const SizedBox(width: 6),
              Flexible(
                child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
              ),
            ],
          ),
  );
}
