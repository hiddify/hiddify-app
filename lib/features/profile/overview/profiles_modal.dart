import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_update_dialog.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProfilesModal extends HookConsumerWidget {
  const ProfilesModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final asyncProfiles = ref.watch(profilesNotifierProvider);

    ref.listen(profilesNotifierProvider, (_, next) {
      if (next.hasValue && next.value!.isEmpty) {
        if (context.canPop()) context.pop();
      }
    });

    final initialSize = PlatformUtils.isDesktop ? .60 : .35;
    return SafeArea(
      child: asyncProfiles.when(
        data: (data) => DraggableScrollableSheet(
          initialChildSize: initialSize,
          maxChildSize: 0.85,
          expand: false,
          builder: (context, scrollController) => ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: Stack(
              children: [
                // the same list as the profiles page, which a phone does not have: its handles move a profile here too
                ReorderableListView.builder(
                  padding: const EdgeInsets.all(12).copyWith(bottom: 12 + 8 + 32),
                  scrollController: scrollController,
                  buildDefaultDragHandles: false,
                  proxyDecorator: profileDragDecorator,
                  onReorderItem: (oldIndex, newIndex) =>
                      ref.read(profilesNotifierProvider.notifier).reorder(oldIndex, newIndex),
                  itemBuilder: (context, index) => Padding(
                    key: ValueKey(data[index].id),
                    padding: EdgeInsets.only(bottom: index < data.length - 1 ? 12 : 0),
                    child: ProfileTile(profile: data[index], dragIndex: index),
                  ),
                  itemCount: data.length,
                ),
                Positioned(
                  bottom: 0,
                  left: 16,
                  right: 16,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton.icon(
                          label: Text(t.common.sort, maxLines: 1, overflow: TextOverflow.ellipsis),
                          icon: const Icon(Icons.sort_rounded),
                          onPressed: () => ref.read(dialogNotifierProvider.notifier).showSortProfiles(),
                        ),
                        FilledButton.icon(
                          label: Text(
                            t.pages.profiles.updateSubscriptions,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          icon: const Icon(Icons.sync_rounded),
                          onPressed: () => startProfilesUpdate(ref),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Text(t.presentShortError(error)),
      ),
    );
  }
}
