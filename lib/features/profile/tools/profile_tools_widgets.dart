import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hiddify/features/profile/tools/profile_tools_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The label of a quick filter chip.
String profileFilterLabel(TranslationsEn t, ProfileListFilter filter) => switch (filter) {
  ProfileListFilter.all => t.pages.profiles.tools.filter.all,
  ProfileListFilter.remote => t.pages.profiles.tools.filter.remote,
  ProfileListFilter.local => t.pages.profiles.tools.filter.local,
  ProfileListFilter.pinned => t.pages.profiles.tools.filter.pinned,
  ProfileListFilter.expired => t.pages.profiles.tools.filter.expired,
  ProfileListFilter.lowTraffic => t.pages.profiles.tools.filter.lowTraffic,
  ProfileListFilter.expiringSoon => t.pages.profiles.tools.filter.expiringSoon,
};

IconData profileFilterIcon(ProfileListFilter filter) => switch (filter) {
  ProfileListFilter.all => Icons.list_rounded,
  ProfileListFilter.remote => Icons.cloud_rounded,
  ProfileListFilter.local => Icons.folder_rounded,
  ProfileListFilter.pinned => Icons.push_pin_rounded,
  ProfileListFilter.expired => Icons.event_busy_rounded,
  ProfileListFilter.lowTraffic => Icons.data_usage_rounded,
  ProfileListFilter.expiringSoon => Icons.schedule_rounded,
};

/// Search field and quick filter chips above the profiles list. [counts]
/// comes from the unfiltered list, so a chip says what choosing it shows.
class ProfileListToolsBar extends HookConsumerWidget {
  const ProfileListToolsBar({super.key, required this.counts});

  final Map<ProfileListFilter, int> counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final query = ref.watch(profileListQueryProvider);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: ref.read(profileListQueryProvider.notifier).setQuery,
          decoration: InputDecoration(
            hintText: t.pages.profiles.tools.searchHint,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    tooltip: t.pages.profiles.tools.clearSearch,
                    onPressed: ref.read(profileListQueryProvider.notifier).clearQuery,
                  ),
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const Gap(8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in ProfileListFilter.values) ...[
                FilterChip(
                  avatar: Icon(profileFilterIcon(filter), size: 16),
                  label: Text('${profileFilterLabel(t, filter)} (${counts[filter] ?? 0})'),
                  selected: query.filter == filter,
                  onSelected: (_) => ref.read(profileListQueryProvider.notifier).setFilter(filter),
                  visualDensity: VisualDensity.compact,
                ),
                const Gap(8),
              ],
              if (query.isNarrowed)
                ActionChip(
                  avatar: const Icon(Icons.filter_alt_off_rounded, size: 16),
                  label: Text(t.pages.profiles.tools.clearFilters),
                  onPressed: ref.read(profileListQueryProvider.notifier).clearAll,
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
        if (query.isNarrowed) ...[
          const Gap(4),
          Text(
            t.pages.profiles.tools.showingFiltered(count: counts[query.filter] ?? 0),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// The bar that replaces the add button while profiles are being selected:
/// how many, the selection shortcuts, and the bulk actions. Actions with
/// nothing selected are disabled rather than hidden, so the bar does not
/// change shape as the first profile is picked.
class ProfileSelectionBar extends HookConsumerWidget {
  const ProfileSelectionBar({super.key, required this.visible, required this.all});

  /// The profiles on screen (after search and filter): select-all and
  /// invert act on these.
  final List<ProfileEntity> visible;

  /// Every profile, for resolving the selected ids to profiles.
  final List<ProfileEntity> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final selection = ref.watch(profileSelectionProvider);
    final theme = Theme.of(context);
    final selected = [
      for (final profile in all)
        if (selection.isSelected(profile.id)) profile,
    ];
    final hasSelection = selected.isNotEmpty;
    final bulk = ref.read(bulkProfilesProvider.notifier);
    final tools = t.pages.profiles.tools;

    return Material(
      elevation: 3,
      color: theme.colorScheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: tools.selection.done,
                    onPressed: ref.read(profileSelectionProvider.notifier).stop,
                  ),
                  Expanded(
                    child: Text(
                      tools.selection.count(count: selection.count),
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.read(profileSelectionProvider.notifier).selectAll(visible.map((p) => p.id)),
                    child: Text(tools.selection.all),
                  ),
                  TextButton(
                    onPressed: hasSelection ? ref.read(profileSelectionProvider.notifier).selectNone : null,
                    child: Text(tools.selection.none),
                  ),
                  TextButton(
                    onPressed: () => ref.read(profileSelectionProvider.notifier).invert(visible.map((p) => p.id)),
                    child: Text(tools.selection.invert),
                  ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _BulkAction(
                      icon: Icons.sync_rounded,
                      label: tools.bulk.update,
                      onPressed: hasSelection ? () => _update(context, ref, selected) : null,
                    ),
                    _BulkAction(
                      icon: Icons.push_pin_rounded,
                      label: tools.bulk.pin,
                      onPressed: hasSelection ? () => bulk.setPinnedSelected(selected, pinned: true) : null,
                    ),
                    _BulkAction(
                      icon: Icons.push_pin_outlined,
                      label: tools.bulk.unpin,
                      onPressed: hasSelection ? () => bulk.setPinnedSelected(selected, pinned: false) : null,
                    ),
                    _BulkAction(
                      icon: Icons.link_rounded,
                      label: tools.bulk.copyLinks,
                      onPressed: hasSelection ? () => bulk.copyLinksSelected(selected) : null,
                    ),
                    _BulkAction(
                      icon: Icons.delete_rounded,
                      label: tools.bulk.delete,
                      destructive: true,
                      onPressed: hasSelection ? () => _delete(context, ref, selected) : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, List<ProfileEntity> selected) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => BulkDeleteDialog(profiles: selected),
    );
    if (confirmed == true) {
      await ref.read(bulkProfilesProvider.notifier).deleteSelected(selected);
    }
  }

  Future<void> _update(BuildContext context, WidgetRef ref, List<ProfileEntity> selected) async {
    final future = ref.read(bulkProfilesProvider.notifier).updateSelected(selected);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BulkUpdateProgressDialog(future: future),
    );
  }
}

class _BulkAction extends StatelessWidget {
  const _BulkAction({required this.icon, required this.label, required this.onPressed, this.destructive = false});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: OutlinedButton.icon(
        icon: Icon(icon, size: 18),
        label: Text(label),
        onPressed: onPressed,
        style: destructive ? OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error) : null,
      ),
    );
  }
}

/// Confirms deleting the selected profiles. Names them, and says plainly
/// that the active one is kept: a bulk delete never disconnects the VPN.
class BulkDeleteDialog extends HookConsumerWidget {
  const BulkDeleteDialog({super.key, required this.profiles});

  final List<ProfileEntity> profiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final tools = t.pages.profiles.tools;
    final active = profiles.where((p) => p.active).firstOrNull;
    final deletable = profiles.where((p) => !p.active).length;

    return AlertDialog(
      title: Text(tools.bulk.deleteTitle(count: deletable)),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tools.bulk.deleteMessage(names: profileNamesSummary(profiles))),
              if (active != null) ...[const Gap(12), Text(tools.bulk.deleteKeepsActive(name: active.name))],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.common.cancel)),
        FilledButton(
          onPressed: deletable == 0 ? null : () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          child: Text(tools.bulk.delete),
        ),
      ],
    );
  }
}

/// Progress while selected subscriptions update, then closes itself. The
/// summary toast is the bulk notifier's job; this only shows the wait.
class BulkUpdateProgressDialog extends HookConsumerWidget {
  const BulkUpdateProgressDialog({super.key, required this.future});

  final Future<BulkResult> future;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final progress = ref.watch(bulkProgressProvider);

    future.whenComplete(() {
      if (context.mounted) Navigator.of(context).pop();
    });

    return AlertDialog(
      title: Text(t.pages.profiles.tools.bulk.updateTitle),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(value: progress?.ratio),
            const Gap(12),
            Text(
              progress == null
                  ? t.pages.profiles.tools.bulk.updatePreparing
                  : t.pages.profiles.tools.bulk.updateProgress(
                      done: progress.done,
                      total: progress.total,
                      name: progress.currentName,
                    ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// A small badge for a subscription that expired, is about to, or is out of
/// (or nearly out of) traffic. Healthy profiles show nothing.
class ProfileHealthBadge extends HookConsumerWidget {
  const ProfileHealthBadge({super.key, required this.profile});

  final ProfileEntity profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = profileHealth(profile, DateTime.now());
    if (!health.needsBadge) return const SizedBox.shrink();
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final (label, icon) = switch (health) {
      ProfileHealth.expired => (t.pages.profiles.tools.health.expired, Icons.event_busy_rounded),
      ProfileHealth.trafficExhausted => (t.pages.profiles.tools.health.noTraffic, Icons.data_usage_rounded),
      ProfileHealth.expiringSoon => (t.pages.profiles.tools.health.expiringSoon, Icons.schedule_rounded),
      ProfileHealth.lowTraffic => (t.pages.profiles.tools.health.lowTraffic, Icons.battery_alert_rounded),
      ProfileHealth.healthy => ('', Icons.check_rounded),
    };
    final color = health.isDead ? theme.colorScheme.error : theme.colorScheme.tertiary;
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const Gap(4),
            Text(label, style: theme.textTheme.labelSmall?.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

/// Lists duplicate groups and removes the copies, keeping the active or
/// newest of each. Scanning reads local configs, so it runs when the
/// dialog opens, with a spinner, not before.
class DuplicateProfilesDialog extends HookConsumerWidget {
  const DuplicateProfilesDialog({super.key, required this.profiles});

  final List<ProfileEntity> profiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final tools = t.pages.profiles.tools;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(tools.duplicates.title),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: FutureBuilder<List<DuplicateGroup>>(
          future: ref.read(bulkProfilesProvider.notifier).findDuplicates(profiles),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final groups = snapshot.data!;
            if (groups.isEmpty) return Text(tools.duplicates.none);
            final removable = groups.fold(0, (sum, g) => sum + g.remove.length);
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tools.duplicates.hint),
                  const Gap(12),
                  for (final group in groups) ...[
                    Text(
                      group.kind == DuplicateKind.sameLink ? tools.duplicates.sameLink : tools.duplicates.sameContent,
                      style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
                    ),
                    for (final profile in group.profiles)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          profile.id == group.keep.id
                              ? Icons.check_circle_rounded
                              : Icons.remove_circle_outline_rounded,
                          color: profile.id == group.keep.id ? theme.colorScheme.primary : theme.colorScheme.error,
                        ),
                        title: Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          profile.id == group.keep.id ? tools.duplicates.keep : tools.duplicates.willRemove,
                        ),
                      ),
                    const Divider(),
                  ],
                  const Gap(4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
                      const Gap(8),
                      FilledButton(
                        onPressed: () async {
                          await ref.read(bulkProfilesProvider.notifier).removeDuplicates(groups);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: Text(tools.duplicates.remove(count: removable)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Shown when search or filter leaves nothing: says so, and offers the way
/// back, instead of an empty list that reads as profiles having vanished.
class ProfileListEmpty extends HookConsumerWidget {
  const ProfileListEmpty({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const Gap(12),
            Text(t.pages.profiles.tools.noMatches, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const Gap(8),
            Text(
              t.pages.profiles.tools.noMatchesHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const Gap(16),
            FilledButton.tonal(
              onPressed: ref.read(profileListQueryProvider.notifier).clearAll,
              child: Text(t.pages.profiles.tools.clearFilters),
            ),
          ],
        ),
      ),
    );
  }
}
