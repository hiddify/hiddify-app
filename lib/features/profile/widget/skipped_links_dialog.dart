import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/model/skipped_links.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The configs of a subscription that are not in the profile: the number of each among the configs of the
/// subscription, when it is known, its name, when it has one, and why it could not be read.
class SkippedLinksDialog extends ConsumerWidget {
  const SkippedLinksDialog({super.key, required this.skipped});

  final SkippedLinks skipped;

  static String _place(UnreadLink link) =>
      [?link.file, if (link.number > 0) '#${link.number}', if (link.name.isNotEmpty) link.name].join(' ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = t.pages.profiles.msg.skippedLinks(count: skipped.count, reason: '').trim();
    final links = skipped.links;
    final more = skipped.count - links.length;

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 468,
        child: SelectionArea(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: links.length + (more > 0 ? 1 : 0),
            separatorBuilder: (_, _) => const Gap(10),
            // the core's words are English in every language
            itemBuilder: (context, index) => Directionality(
              textDirection: TextDirection.ltr,
              child: index == links.length
                  ? Text('+$more', style: theme.textTheme.labelLarge!.copyWith(color: colors.onSurfaceVariant))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_place(links[index]).isNotEmpty)
                          Text(
                            _place(links[index]),
                            style: theme.textTheme.labelLarge!.copyWith(color: colors.primary),
                          ),
                        Text(
                          links[index].reason,
                          style: theme.textTheme.bodyMedium!.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            final report = [
              title,
              for (final link in links) '${_place(link)} ${link.reason}'.trim(),
              if (more > 0) '+$more',
            ].join('\n');
            await Clipboard.setData(ClipboardData(text: report));
            ref.read(inAppNotificationControllerProvider).showSuccessToast(t.common.msg.export.clipboard.success);
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(t.common.addToClipboard),
        ),
        TextButton(onPressed: () => context.pop(), child: Text(t.common.ok)),
      ],
    );
  }
}
