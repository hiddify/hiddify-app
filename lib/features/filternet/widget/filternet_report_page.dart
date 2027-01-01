import 'dart:async';

import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/filternet/notifier/filternet_report_notifier.dart';
import 'package:hiddify/features/log/overview/logs_modals.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Runs FilterNet (github.com/v7lthronyx1/filternet) from the device, without the VPN, and opens
/// its report. The core runs it; it runs only while the VPN is off, since while it is on the
/// tests would go through it.
class FilternetReportPage extends ConsumerWidget {
  const FilternetReportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final fn = t.pages.filternet;
    final theme = Theme.of(context);
    final disconnected = ref.watch(connectionNotifierProvider).value?.isDisconnected ?? true;
    final report = ref.watch(filternetReportNotifierProvider);
    final notifier = ref.read(filternetReportNotifierProvider.notifier);
    // connecting in the middle would send the rest of the tests through the VPN
    ref.listen<ConnectionStatus?>(connectionNotifierProvider.select((s) => s.value), (_, next) {
      if (!(next?.isDisconnected ?? true) && ref.read(filternetReportNotifierProvider) is FilternetRunning) {
        notifier.stop();
      }
    });
    final running = report is FilternetRunning;

    return Scaffold(
      appBar: AppBar(title: Text(fn.title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              Text(fn.intro, style: theme.textTheme.bodyMedium),
              const Gap(8),
              Text(fn.checks, style: theme.textTheme.bodyMedium),
              const Gap(8),
              Text(fn.privacy, style: theme.textTheme.bodySmall),
              const Gap(12),
              if (!disconnected) ...[_Notice(icon: Icons.vpn_lock_rounded, text: fn.disconnectFirst), const Gap(12)],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: disconnected && !running ? notifier.start : null,
                    icon: running
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(report is FilternetIdle ? Icons.troubleshoot_rounded : Icons.refresh_rounded),
                    label: Text(report is FilternetIdle ? fn.start : fn.again),
                  ),
                  if (running) OutlinedButton(onPressed: notifier.stop, child: Text(fn.stop)),
                ],
              ),
              const Gap(12),
              switch (report) {
                FilternetRunning(:final percent, :final stage) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(value: percent > 0 ? percent / 100 : null),
                    const Gap(8),
                    Text(fn.running(percent: percent), style: theme.textTheme.bodyMedium),
                    if (_stageText(t, stage) case final text?) Text(text, style: theme.textTheme.bodySmall),
                  ],
                ),
                FilternetDone(:final file) => Card.filled(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fn.done, style: theme.textTheme.titleMedium),
                        const Gap(12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => unawaited(notifier.openReport(file)),
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: Text(fn.open),
                            ),
                            OutlinedButton.icon(
                              // a save dialog on a phone too, not the share sheet: else both
                              // buttons did the same there (#2957)
                              onPressed: () => saveFileAs(
                                file,
                                t: t,
                                notifications: ref.read(inAppNotificationControllerProvider),
                                saveOnPhone: true,
                                mimeType: filternetReportMimeType,
                              ),
                              icon: const Icon(Icons.save_alt_rounded),
                              label: Text(fn.save),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => unawaited(ref.read(filternetShareReportProvider)(file)),
                              icon: const Icon(Icons.share_rounded),
                              label: Text(t.common.share),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                FilternetFailed(:final error) => _Notice(
                  icon: Icons.error_outline_rounded,
                  text: fn.failed(error: error is FilternetNoReport ? fn.noReport : '$error'),
                ),
                FilternetIdle() => const SizedBox.shrink(),
              },
              const Gap(24),
              Card.outlined(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.favorite_border_rounded),
                  title: Text(fn.credit),
                  subtitle: Text(fn.creditSubtitle),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () => UriUtils.tryLaunch(filternetRepoUri),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String? _stageText(Translations t, String stage) => switch (stage) {
    'region' => t.pages.filternet.stages.region,
    'probes' => t.pages.filternet.stages.probes,
    'speedtest' => t.pages.filternet.stages.speedtest,
    'analyze' => t.pages.filternet.stages.analyze,
    _ => null,
  };
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        title: Text(text, style: theme.textTheme.bodyMedium),
      ),
    );
  }
}
