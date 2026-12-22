import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Above the connect button, when no server answers because Windows forwards IPv4 on the network
/// adapter: it then sends the core's own connections back into the VPN (#3015). Turning forwarding
/// off can end the user's hotspot, so it happens only with this button.
class ForwardingCard extends HookConsumerWidget with PresLogger {
  const ForwardingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adapter = ref.watch(
      connectionNotifierProvider.select(
        (s) => switch (s.value) {
          NoAvailableProxies(:final forwardingAdapter) => forwardingAdapter,
          _ => null,
        },
      ),
    );
    final busy = useState(false);
    if (adapter == null) return const SizedBox.shrink();
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Future<void> turnOff() async {
      busy.value = true;
      final result = await ref.read(hiddifyCoreServiceProvider).disableEgressForwarding().run();
      if (!context.mounted) return;
      busy.value = false;
      // done, the core reports the new status and the card goes
      result.match((error) {
        loggy.warning("turning IP forwarding off failed: $error");
        ref.read(inAppNotificationControllerProvider).showErrorToast(t.connection.forwarding.failed);
      }, (_) {});
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.wifi_tethering_error_rounded, color: colors.onErrorContainer),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.connection.forwarding.title,
                    style: theme.textTheme.titleSmall?.copyWith(color: colors.onErrorContainer),
                  ),
                  const Gap(4),
                  Text(
                    t.connection.forwarding.message(adapter: adapter),
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onErrorContainer),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      style: TextButton.styleFrom(foregroundColor: colors.onErrorContainer),
                      onPressed: busy.value ? null : turnOff,
                      child: Text(t.connection.forwarding.turnOff),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
