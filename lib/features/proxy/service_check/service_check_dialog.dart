import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/service_check/service_check_view.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The service check of one proxy, run by the core while something shows it: closing that stops
/// the checks, and nothing of it runs otherwise. An empty tag is the proxy in use.
final serviceCheckProvider = StreamProvider.autoDispose.family<ServiceCheckReport, String>(
  (ref, tag) => ref.watch(proxyRepositoryProvider).checkServices(tag),
  // a failed check is not run again by itself: each run asks every service once more
  retry: (_, _) => null,
);

/// Whether ChatGPT, Netflix, Google Search and the like work through [tag], and where they place
/// it, as the core finds through that proxy alone.
class ServiceCheckDialog extends ConsumerWidget {
  const ServiceCheckDialog({super.key, required this.tag, required this.name});

  final String tag;
  final String name;

  static Future<void> show(BuildContext context, {required String tag, required String name}) => showDialog<void>(
    context: context,
    builder: (_) => ServiceCheckDialog(tag: tag, name: name),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.dialogs.serviceCheck;
    final theme = Theme.of(context);
    final check = ref.watch(serviceCheckProvider(tag));
    final report = check.value;
    final running = check.isLoading || (report != null && !report.done);
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.title),
          const Gap(4),
          Text(
            [name, if (report != null && report.ip.isNotEmpty) strings.seenAs(ip: report.ip)].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, minWidth: 300),
        child: ServiceCheckBody(check: check),
      ),
      // one row: the request button is an icon, so the three fit a phone
      // instead of stacking one under the other
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const ServiceRequestButton(iconOnly: true),
            TextButton.icon(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: running ? null : () => ref.invalidate(serviceCheckProvider(tag)),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(strings.checkAgain),
            ),
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: context.pop,
              child: Text(t.common.close),
            ),
          ],
        ),
      ],
    );
  }
}

/// A check's results, or why it could not run, or a spinner before the first answer.
class ServiceCheckBody extends ConsumerWidget {
  const ServiceCheckBody({super.key, required this.check, this.scrolls = true});

  final AsyncValue<ServiceCheckReport> check;

  /// Scrolls by itself: false inside a list that scrolls already.
  final bool scrolls;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final report = check.value;
    if (report == null) {
      if (check.hasError) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Text(
            t.dialogs.serviceCheck.failed(error: '${check.error}'),
            style: TextStyle(color: theme.colorScheme.error),
          ),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!scrolls) return ServiceCheckResults(report);
    return SingleChildScrollView(
      child: Padding(padding: const EdgeInsets.only(bottom: 8), child: ServiceCheckResults(report)),
    );
  }
}
