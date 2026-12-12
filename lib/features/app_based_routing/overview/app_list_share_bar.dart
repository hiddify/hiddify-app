import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';

/// Under an app list while the user has apps or changes the shared list lacks: what that is, and Share. It can't be
/// closed, so contributions keep coming. Android's and the desktop list use it.
class AppListShareBar extends StatelessWidget {
  const AppListShareBar({required this.title, required this.counts, required this.label, required this.onShare});

  final String title;
  final String counts;
  final String label;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    return Material(
      color: theme.colorScheme.secondaryContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(color: color)),
                    Text(counts, style: theme.textTheme.bodySmall?.copyWith(color: color)),
                  ],
                ),
              ),
              const Gap(8),
              FilledButton(onPressed: onShare, child: Text(label)),
            ],
          ),
        ),
      ),
    );
  }
}
