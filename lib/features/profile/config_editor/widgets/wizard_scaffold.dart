import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:material_ui/material_ui.dart';

/// The page of a wizard that sets up one proxy: the step's title and fields, how far it is, and Back and Next.
/// The last step's button makes the draft.
class WizardScaffold extends StatelessWidget {
  const WizardScaffold({
    super.key,
    required this.title,
    required this.avatar,
    required this.index,
    required this.total,
    required this.stepTitle,
    required this.stepSubtitle,
    required this.onBack,
    required this.onNext,
    required this.t,
    required this.children,
    this.error,
  });

  final String title;
  final Widget avatar;

  /// The step shown, from 0, of [total].
  final int index;
  final int total;
  final String stepTitle;
  final String stepSubtitle;

  /// Why Next stayed on this step, or null.
  final String? error;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final Translations t;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = t.pages.configEditor.wizard;
    final last = index == total - 1;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (index + 1) / total),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => LinearProgressIndicator(value: value, minHeight: 4),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(.04, 0), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  ),
                  child: ListView(
                    key: ValueKey(index),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    children: [
                      Row(
                        children: [
                          avatar,
                          const Gap(10),
                          Text(
                            w.step(n: index + 1, total: total),
                            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                          ),
                        ],
                      ),
                      const Gap(16),
                      Text(stepTitle, style: theme.textTheme.headlineSmall),
                      const Gap(6),
                      Text(
                        stepSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const Gap(20),
                      ...children,
                      if (error != null) ...[
                        const Gap(12),
                        Text(error!, style: TextStyle(color: theme.colorScheme.error)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: theme.colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    if (index > 0)
                      TextButton.icon(
                        onPressed: onBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: Text(w.back),
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: onNext,
                      icon: Icon(last ? Icons.check_rounded : Icons.arrow_forward_rounded),
                      label: Text(last ? w.createDraft : w.next),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A large option with an icon, a title and what it means, picked like a radio button.
class WizardChoice extends StatelessWidget {
  const WizardChoice({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.primaryContainer.withValues(alpha: .6) : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant.withValues(alpha: .6),
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(icon, color: selected ? scheme.primary : scheme.onSurfaceVariant),
                  const Gap(14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        if (subtitle.isNotEmpty) ...[
                          const Gap(2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Gap(8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      key: ValueKey(selected),
                      color: selected ? scheme.primary : scheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
