import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/http_client/github_download.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/app_update/notifier/app_update_notifier.dart';
import 'package:hiddify/features/app_update/notifier/app_updater.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A new release: "update now" downloads it and starts its installer where this install can
/// (AppUpdater), and opens the release page where it can not, or when the update failed.
/// A GitHub release shows the "Change Logs" section of its notes under the versions.
class NewVersionDialog extends HookConsumerWidget with PresLogger {
  NewVersionDialog(this.currentVersion, this.newVersion, {super.key, this.canIgnore = true});

  final String currentVersion;
  final RemoteVersionEntity newVersion;
  final bool canIgnore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.dialogs.newVersion;
    final theme = Theme.of(context);
    final updater = ref.watch(appUpdaterProvider);
    final busy = updater is AppUpdaterDownloading || updater is AppUpdaterInstalling;
    // this release downloaded before, by a run the system ended since: "Install", not a new download
    useEffect(() {
      Future.microtask(() => ref.read(appUpdaterProvider.notifier).findDownloaded(newVersion));
      return null;
    }, [newVersion]);

    Future<void> openPage() => UriUtils.tryLaunch(Uri.parse(newVersion.url));
    Future<void> update() async {
      final updating = await ref.read(appUpdaterProvider.notifier).update(newVersion);
      if (!updating) await openPage();
    }

    return PopScope(
      // the download goes on only while the dialog shows it
      canPop: !busy,
      child: AlertDialog(
        title: Row(
          children: [
            Expanded(child: Text(text.title)),
            // the direct link of the file for this device, for a download manager or another device
            IconButton(
              key: const Key('new_version_share'),
              tooltip: t.common.share,
              icon: const Icon(Icons.share_rounded),
              onPressed: () async =>
                  UriUtils.tryShareLink(await ref.read(appUpdaterProvider.notifier).downloadLink(newVersion)),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: AlertDialogConst.boxConstraints,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text.msg),
              const Gap(8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: "${text.currentVersion} ", style: theme.textTheme.bodySmall),
                    TextSpan(text: currentVersion, style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: "${text.newVersion} ", style: theme.textTheme.bodySmall),
                    TextSpan(text: newVersion.presentVersion, style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
              if (newVersion.changelog case final changelog?) ...[
                const Gap(12),
                Text(text.changelog, style: theme.textTheme.titleSmall),
                const Gap(4),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: SingleChildScrollView(
                      child: MarkdownBody(
                        data: changelog,
                        // the notes come from GitHub: no remote images load before the user asks
                        imageBuilder: (_, _, _) => const SizedBox.shrink(),
                        onTapLink: (_, href, _) {
                          if (href != null) UriUtils.tryLaunch(Uri.parse(href));
                        },
                      ),
                    ),
                  ),
                ),
              ],
              ...switch (updater) {
                AppUpdaterDownloading(:final progress) => [
                  const Gap(16),
                  LinearProgressIndicator(value: progress),
                  const Gap(6),
                  Text(
                    progress == null ? text.downloading : '${text.downloading} ${(progress * 100).round()}%',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                AppUpdaterInstalling() => [const Gap(16), Text(text.installing, style: theme.textTheme.bodySmall)],
                AppUpdaterNeedsPermission() => [
                  const Gap(16),
                  Text(text.allowInstall, style: theme.textTheme.bodySmall),
                ],
                AppUpdaterReady() => [const Gap(16), Text(text.ready, style: theme.textTheme.bodySmall)],
                AppUpdaterFailed(:final error) => [
                  const Gap(16),
                  Text(
                    // GitHub blocked and no mirror reached: a proxy is the way left
                    '${text.failed}\n${error is GithubUnreachable ? t.errors.githubUnreachable : t.presentShortError(error)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                  ),
                ],
                AppUpdaterIdle() => [
                  if (canIgnore) ...[
                    const Gap(8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        key: const Key('new_version_ignore'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          visualDensity: VisualDensity.compact,
                          foregroundColor: theme.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () async {
                          await ref.read(appUpdateNotifierProvider.notifier).ignoreRelease(newVersion);
                          if (context.mounted) context.pop();
                        },
                        child: Text(t.common.ignore),
                      ),
                    ),
                  ],
                ],
              },
            ],
          ),
        ),
        actions: switch (updater) {
          AppUpdaterDownloading() => [
            TextButton(onPressed: ref.read(appUpdaterProvider.notifier).cancel, child: Text(t.common.cancel)),
          ],
          AppUpdaterInstalling() => const <Widget>[],
          AppUpdaterFailed() => [
            TextButton(onPressed: openPage, child: Text(text.openPage)),
            TextButton(onPressed: update, child: Text(text.tryAgain)),
          ],
          AppUpdaterNeedsPermission() => [
            TextButton(onPressed: context.pop, child: Text(t.common.later)),
            TextButton(onPressed: update, child: Text(text.tryAgain)),
          ],
          AppUpdaterReady() => [
            TextButton(onPressed: context.pop, child: Text(t.common.later)),
            FilledButton(onPressed: update, child: Text(text.install)),
          ],
          // "ignore" is in the content: three buttons did not fit one row on a phone in longer
          // languages (Persian, Russian), and the dialog stacked them
          AppUpdaterIdle() => [
            TextButton(onPressed: context.pop, child: Text(t.common.later)),
            FilledButton(onPressed: update, child: Text(text.updateNow)),
          ],
        },
      ),
    );
  }
}
