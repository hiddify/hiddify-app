import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A profile that was received but holds no config the app can read: what it is instead (empty, a
/// web page, a plain text, or links none of which could be read), the steps to try, the core's reason, and what was
/// received, its headers and its content, folded away for the user to look at.
class InvalidProfileDialog extends HookConsumerWidget {
  const InvalidProfileDialog({super.key, required this.failure, required this.received, this.action});

  final ProfileInvalidConfigFailure failure;
  final ReceivedSubscription received;

  /// What failed, such as "Failed to add profile".
  final String? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final texts = t.errors.profiles.content;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detailsOpen = useState(false);
    final (title, why) = switch (received.kind) {
      ReceivedKind.empty => (texts.empty.title, texts.empty.why),
      ReceivedKind.html => (texts.html.title, texts.html.why),
      ReceivedKind.text => (texts.text.title, texts.text.why),
      ReceivedKind.other => (texts.unreadable.title, texts.unreadable.why),
    };
    final reason = failure.message;
    final mono = theme.textTheme.bodySmall!.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Consolas', 'Roboto Mono'],
      color: colors.onSurfaceVariant,
      height: 1.4,
    );
    final headers = received.headerLines;
    final receivedText = [
      texts.headers,
      if (headers.isEmpty) texts.noHeaders else headers,
      '',
      texts.body,
      received.text,
    ].join('\n');

    Widget section(String label, String text, {String? note}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.textTheme.labelLarge!.copyWith(color: colors.primary)),
        if (note != null) Text(note, style: theme.textTheme.labelSmall!.copyWith(color: colors.onSurfaceVariant)),
        const Gap(4),
        Container(
          constraints: const BoxConstraints(maxHeight: 220),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
          child: SingleChildScrollView(
            child: SelectableText(text, textDirection: TextDirection.ltr, style: mono),
          ),
        ),
      ],
    );

    return AlertDialog(
      title: action != null ? Text(action!) : null,
      content: SizedBox(
        width: 468,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
              const Gap(8),
              Text(why, style: theme.textTheme.bodyMedium!.copyWith(color: colors.onSurfaceVariant)),
              const Gap(12),
              for (final tip in texts.tips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, size: 16, color: colors.primary),
                      const Gap(8),
                      Expanded(child: Text(tip, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
              if (reason != null && reason.isNotEmpty) ...[
                const Gap(6),
                Text(texts.reason, style: theme.textTheme.labelLarge!.copyWith(color: colors.onSurfaceVariant)),
                const Gap(2),
                SelectableText(reason, textDirection: TextDirection.ltr, style: mono),
              ],
              const Gap(4),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => detailsOpen.value = !detailsOpen.value,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(Icons.code_rounded, size: 16, color: colors.onSurfaceVariant),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          t.errors.download.details,
                          style: theme.textTheme.labelLarge!.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ),
                      AnimatedRotation(
                        turns: detailsOpen.value ? .5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.expand_more_rounded, size: 20, color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: detailsOpen.value
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(texts.received, style: theme.textTheme.titleSmall),
                          const Gap(8),
                          section(texts.headers, headers.isEmpty ? texts.noHeaders : headers),
                          const Gap(10),
                          section(
                            texts.body,
                            received.text,
                            note: received.truncated
                                ? texts.truncated(shown: ReceivedSubscription.maxShown, total: received.size)
                                : null,
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              // the received content holds the user's servers: copied only when asked, on its own
                              onPressed: () async {
                                await Clipboard.setData(ClipboardData(text: receivedText));
                                ref
                                    .read(inAppNotificationControllerProvider)
                                    .showSuccessToast(t.common.msg.export.clipboard.success);
                              },
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: Text(texts.copy),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // the dialog's words and the reason, for a report: not what was received
        TextButton.icon(
          onPressed: () async {
            final report = [?action, title, why, if (reason != null && reason.isNotEmpty) reason].join('\n\n');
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
