import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_update_dialog.dart';
import 'package:hiddify/features/profile/tools/profile_tools.dart';
import 'package:hiddify/features/profile/tools/profile_tools_notifier.dart';
import 'package:hiddify/features/profile/tools/profile_tools_widgets.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProfilesPage extends HookConsumerWidget {
  const ProfilesPage({super.key});

  Future<void> _removeInactive(WidgetRef ref) async {
    final notifier = ref.read(profilesNotifierProvider.notifier);
    final inactive = await notifier.findInactive();
    if (inactive.isEmpty) {
      final t = ref.read(translationsProvider).requireValue;
      ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.profiles.removeInactive.none);
      return;
    }
    final ids = await ref.read(dialogNotifierProvider.notifier).showRemoveInactiveProfiles(inactive);
    if (ids == null || ids.isEmpty) return;
    await notifier.deleteProfiles([
      for (final item in inactive)
        if (ids.contains(item.profile.id)) item.profile,
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final asyncProfiles = ref.watch(profilesNotifierProvider);
    final query = ref.watch(profileListQueryProvider);
    final selection = ref.watch(profileSelectionProvider);
    final tools = t.pages.profiles.tools;

    ref.listen(hasAnyProfileProvider, (_, next) {
      if (next.value == false) {
        context.goNamed('home');
      }
    });

    // a selection pointing at profiles that were deleted elsewhere would
    // keep counting ghosts in the bar
    ref.listen(profilesNotifierProvider, (_, next) {
      final profiles = next.value;
      if (profiles != null) {
        ref.read(profileSelectionProvider.notifier).prune(profiles.map((p) => p.id));
      }
    });

    final all = asyncProfiles.value ?? const <ProfileEntity>[];
    final now = DateTime.now();
    final visible = filterProfiles(all, filter: query.filter, query: query.query, now: now);
    final counts = profileFilterCounts(all, now);
    // dragging reorders the whole list by index, which only lines up when
    // nothing is hidden by search or filter and selection is off
    final canReorder = !query.isNarrowed && !selection.active;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.pages.profiles.title),
        actions: [
          IconButton(
            onPressed: () => startProfilesUpdate(ref),
            icon: const Icon(Icons.sync_rounded),
            tooltip: t.pages.profiles.updateSubscriptions,
          ),
          IconButton(
            onPressed: all.isEmpty
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (_) => DuplicateProfilesDialog(profiles: all),
                  ),
            icon: const Icon(Icons.content_copy_rounded),
            tooltip: tools.duplicates.action,
          ),
          IconButton(
            onPressed: () => _removeInactive(ref),
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: t.pages.profiles.removeInactive.action,
          ),
          IconButton(
            onPressed: () => ref.read(dialogNotifierProvider.notifier).showSortProfiles(),
            icon: const Icon(Icons.sort_rounded),
            tooltip: t.common.sort,
          ),
          IconButton(
            onPressed: selection.active
                ? ref.read(profileSelectionProvider.notifier).stop
                : () => ref.read(profileSelectionProvider.notifier).start(),
            icon: Icon(selection.active ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded),
            tooltip: tools.selection.action,
          ),
          const Gap(8),
        ],
      ),
      floatingActionButton: selection.active
          ? null
          : FloatingActionButton.extended(
              onPressed: () async => await ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
              label: Text(t.pages.profiles.add),
              icon: const Icon(Icons.add_rounded),
            ),
      bottomNavigationBar: selection.active ? ProfileSelectionBar(visible: visible, all: all) : null,
      body: asyncProfiles.when(
        data: (data) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: ProfileListToolsBar(counts: counts),
            ),
            Expanded(
              child: visible.isEmpty
                  ? const ProfileListEmpty()
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.all(12).copyWith(bottom: selection.active ? 12 : 84),
                      buildDefaultDragHandles: false,
                      proxyDecorator: profileDragDecorator,
                      // onReorderItem reports newIndex already adjusted for the dragged item's removal
                      onReorderItem: (oldIndex, newIndex) =>
                          ref.read(profilesNotifierProvider.notifier).reorder(oldIndex, newIndex),
                      itemBuilder: (context, index) => Padding(
                        // the gap a separated list would put between items, kept on the item itself
                        key: ValueKey(visible[index].id),
                        padding: EdgeInsets.only(bottom: index < visible.length - 1 ? 12 : 0),
                        child: ProfileTile(
                          profile: visible[index],
                          dragIndex: canReorder ? index : null,
                          selectionMode: selection.active,
                          selected: selection.isSelected(visible[index].id),
                          onToggleSelection: () =>
                              ref.read(profileSelectionProvider.notifier).toggle(visible[index].id),
                          onLongPress: () => ref.read(profileSelectionProvider.notifier).start(visible[index].id),
                        ),
                      ),
                      itemCount: visible.length,
                    ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Text(t.presentShortError(error)),
      ),
    );
  }
}
