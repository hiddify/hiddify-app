import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Which of a profile's proxies run, in its settings: what is set now, in a line, and the one dialog
/// that sets it (KeepTopDialog), the same as on the proxies page, for a profile that is not connected
/// too. [onChanged] gets the profile's override with the choices; the page saves it.
class ProfileFilterSection extends ConsumerWidget {
  const ProfileFilterSection({super.key, required this.profile, required this.onChanged});

  final ProfileEntity profile;
  final ValueChanged<UserOverride> onChanged;

  /// Shows the dialog for [profile] and gives [onChanged] what the user changed.
  static Future<void> edit(WidgetRef ref, ProfileEntity profile, ValueChanged<UserOverride> onChanged) async {
    final edited = await ref.read(keepTopNotifierProvider.notifier).edit(profile);
    if (edited != null && edited != (profile.userOverride ?? const UserOverride())) onChanged(edited);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    void open() => edit(ref, profile, onChanged);
    return ListTile(
      leading: Icon(profile.filters ? Icons.filter_alt_rounded : Icons.filter_alt_outlined),
      title: Text(
        t.pages.proxies.filter.title,
        style: theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurface),
      ),
      subtitle: Text(keepTopSummary(t, profile), maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
        onPressed: open,
        icon: const Icon(Icons.tune_rounded, size: 18),
        label: Text(t.pages.proxies.keepTop.change),
      ),
      onTap: open,
    );
  }
}
