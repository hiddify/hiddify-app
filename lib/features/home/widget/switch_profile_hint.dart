import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Below the main profile card: once a second profile is added, tapping that
/// card is how profiles are switched, which is not obvious on its own (#2882).
class SwitchProfileHint extends ConsumerWidget {
  const SwitchProfileHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if ((ref.watch(profilesNotifierProvider).value?.length ?? 0) < 2) return const SizedBox.shrink();
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 8, start: 16, end: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.touch_app_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              t.pages.home.tapProfileToSwitch,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
