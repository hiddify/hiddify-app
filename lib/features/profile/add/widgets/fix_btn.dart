import 'package:gap/gap.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class FixBtn extends ConsumerWidget {
  const FixBtn({
    super.key,
    required this.height,
    required this.title,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final double height;
  final String title;
  final IconData icon;
  final GestureTapCallback onTap;

  /// What the button takes, shown on hover.
  final String? tooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isMobile = Breakpoint(context).isMobile();
    final color = theme.colorScheme.primary;
    final borderRadius = BorderRadius.circular(18);

    final button = InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Container(
        alignment: Alignment.center,
        // a minimum: a language whose letters are taller (Chinese, Burmese) needs more than the square
        constraints: BoxConstraints(minHeight: height),
        // the content is centered in the square: a small padding leaves it room on a narrow window
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: isMobile ? 32 : 40, color: color),
            Gap(isMobile ? 4 : 8),
            // the sheet is as tall as the square buttons: a name too long for one line gets smaller
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: isMobile
                    ? theme.textTheme.titleSmall!.copyWith(color: color)
                    : theme.textTheme.titleMedium!.copyWith(color: color),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
    final tooltip = this.tooltip;
    return Expanded(
      child: tooltip == null
          ? button
          // above the button, clear of its name
          : Tooltip(message: tooltip, preferBelow: false, verticalOffset: height / 2 + 4, child: button),
    );
  }
}
