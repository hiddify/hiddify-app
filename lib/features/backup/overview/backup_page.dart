import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/backup/data/backup_service.dart';
import 'package:hiddify/features/backup/model/backup_file.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Backup & restore: one file with every profile and the settings, for a new
/// phone or a reinstall, and resetting the settings to their defaults.
/// See docs/backup.md.
class BackupPage extends HookConsumerWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final b = t.pages.settings.backup;
    final busy = useState(false);

    Future<void> run(Future<void> Function() action) async {
      if (busy.value) return;
      busy.value = true;
      try {
        await action();
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(b.title)),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(b.intro, style: Theme.of(context).textTheme.bodyMedium),
          ),
          _WarningCard(text: b.secretWarning),
          const Gap(8),
          ListTile(
            leading: const Icon(Icons.backup_rounded),
            title: Text(b.export.title),
            subtitle: Text(b.export.subtitle),
            trailing: busy.value ? const _Busy() : const Icon(Icons.chevron_right_rounded),
            onTap: busy.value
                ? null
                : () => run(() async {
                    final confirmed = await ref
                        .read(dialogNotifierProvider.notifier)
                        .showConfirmation(title: b.export.title, message: b.export.confirm);
                    if (!confirmed) return;
                    final service = ref.read(backupServiceProvider);
                    final backup = await service.buildBackup();
                    final saved = await service.saveBackupFile(backup);
                    if (!context.mounted || !saved) return;
                    ref
                        .read(inAppNotificationControllerProvider)
                        .showSuccessToast(b.export.success(count: backup.profiles.length));
                  }),
          ),
          ListTile(
            leading: const Icon(Icons.restore_rounded),
            title: Text(b.restore.title),
            subtitle: Text(b.restore.subtitle),
            trailing: busy.value ? const _Busy() : const Icon(Icons.chevron_right_rounded),
            onTap: busy.value
                ? null
                : () => run(() async {
                    final service = ref.read(backupServiceProvider);
                    final BackupFile? backup;
                    try {
                      backup = await service.pickBackupFile();
                    } on BackupFormatException catch (e) {
                      if (!context.mounted) return;
                      ref.read(inAppNotificationControllerProvider).showErrorToast(switch (e.problem) {
                        BackupFormatProblem.notJson => b.restore.notJson,
                        BackupFormatProblem.notBackup => b.restore.notBackup,
                        BackupFormatProblem.newerVersion => b.restore.newerVersion,
                        BackupFormatProblem.tooLarge => b.restore.tooLarge,
                      });
                      return;
                    }
                    if (backup == null || !context.mounted) return;
                    final existing = await service.currentProfiles();
                    final duplicates = BackupService.duplicateCount(backup, existing);
                    if (!context.mounted) return;
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => _RestorePreviewDialog(backup: backup!, duplicates: duplicates),
                    );
                    if (confirmed != true || !context.mounted) return;
                    final result = await service.restore(backup);
                    if (!context.mounted) return;
                    ref
                        .read(inAppNotificationControllerProvider)
                        .showSuccessToast(
                          b.restore.success(
                            added: result.added,
                            skipped: result.skippedDuplicates,
                            failed: result.failed,
                          ),
                        );
                  }),
          ),
          const Divider(height: 32),
          ListTile(
            leading: Icon(Icons.restart_alt_rounded, color: Theme.of(context).colorScheme.error),
            title: Text(b.reset.title),
            subtitle: Text(b.reset.subtitle),
            trailing: busy.value ? const _Busy() : const Icon(Icons.chevron_right_rounded),
            onTap: busy.value
                ? null
                : () => run(() async {
                    final confirmed = await ref
                        .read(dialogNotifierProvider.notifier)
                        .showConfirmation(title: b.reset.title, message: b.reset.confirm);
                    if (!confirmed) return;
                    await ref.read(backupServiceProvider).resetSettings();
                    if (!context.mounted) return;
                    ref.read(inAppNotificationControllerProvider).showSuccessToast(b.reset.success);
                  }),
          ),
        ],
      ),
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_rounded, color: theme.colorScheme.onErrorContainer),
            const Gap(12),
            Expanded(
              child: Text(text, style: TextStyle(color: theme.colorScheme.onErrorContainer)),
            ),
          ],
        ),
      ),
    );
  }
}

/// What is in the picked file, before anything is applied: when it was made,
/// by which version, how many profiles of each kind, how many are already
/// here, and whether settings come with it.
class _RestorePreviewDialog extends ConsumerWidget {
  const _RestorePreviewDialog({required this.backup, required this.duplicates});

  final BackupFile backup;
  final int duplicates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final b = t.pages.settings.backup;
    final created = backup.createdAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final createdText =
        '${created.year}-${two(created.month)}-${two(created.day)} ${two(created.hour)}:${two(created.minute)}';
    return AlertDialog(
      title: Text(b.restore.previewTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(context, Icons.schedule_rounded, b.restore.createdAt(date: createdText)),
          if (backup.appVersion.isNotEmpty)
            _row(context, Icons.info_rounded, b.restore.appVersion(version: backup.appVersion)),
          _row(
            context,
            Icons.badge_rounded,
            b.restore.profiles(count: backup.profiles.length, remote: backup.remoteCount, local: backup.localCount),
          ),
          if (duplicates > 0) _row(context, Icons.copy_rounded, b.restore.duplicates(count: duplicates)),
          _row(context, Icons.tune_rounded, backup.hasSettings ? b.restore.withSettings : b.restore.withoutSettings),
          const Gap(12),
          Text(b.restore.previewNote, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.common.cancel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(b.restore.action)),
      ],
    );
  }

  Widget _row(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon, size: 20),
        const Gap(12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
