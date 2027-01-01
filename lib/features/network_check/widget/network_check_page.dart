import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/network_check/notifier/network_check_provider.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The color of a check's status, with the connect button's green for one that works.
Color networkCheckColor(BuildContext context, NetworkCheckStatus status) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  return switch (status) {
    NetworkCheckStatus.NETWORK_CHECK_STATUS_OK => theme.extension<ConnectionButtonTheme>()!.connectedColor!,
    NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL => dark ? const Color(0xFFFFB74D) : const Color(0xFFB26A00),
    NetworkCheckStatus.NETWORK_CHECK_STATUS_FAILED => theme.colorScheme.error,
    _ => theme.colorScheme.primary,
  };
}

/// Checks, from the device and without the VPN, what the network lets through, and suggests the
/// kind of proxy that can get out. The core runs the checks; they run only while the VPN is off,
/// since while it is on they would go through it.
class NetworkCheckPage extends HookConsumerWidget {
  const NetworkCheckPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final nc = t.pages.networkCheck;
    final status = ref.watch(connectionNotifierProvider).value;
    final disconnected = status?.isDisconnected ?? true;
    // the check runs once asked, and again for each "check again"
    final started = useState(false);
    final check = started.value && disconnected ? ref.watch(networkCheckProvider) : null;
    final report = check?.value;
    final running = check != null && (check.isLoading || (report != null && !report.done));

    void start() {
      if (started.value) {
        ref.invalidate(networkCheckProvider);
      } else {
        started.value = true;
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(nc.title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              Text(nc.intro, style: Theme.of(context).textTheme.bodyMedium),
              const Gap(12),
              if (!disconnected) ...[_Notice(icon: Icons.vpn_lock_rounded, text: nc.disconnectFirst), const Gap(12)],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: disconnected && !running ? start : null,
                  icon: running
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(started.value ? Icons.refresh_rounded : Icons.network_check_rounded),
                  label: Text(started.value ? nc.again : nc.start),
                ),
              ),
              if (check != null && check.hasError && report == null) ...[
                const Gap(12),
                _Notice(
                  icon: Icons.error_outline_rounded,
                  text: nc.failed(error: '${check.error}'),
                ),
              ],
              if (report != null) ...[
                if (report.done) ...[const Gap(16), _SuggestionCard(report: report)],
                const Gap(16),
                for (final result in report.results) _CheckTile(result: result),
              ],
            ],
          ),
        ),
      ),
    );
  }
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

/// What the finished checks say can get out, and what to try.
class _SuggestionCard extends ConsumerWidget {
  const _SuggestionCard({required this.report});
  final NetworkCheckReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(translationsProvider).requireValue.pages.networkCheck.suggestion;
    final theme = Theme.of(context);
    // the core's suggestion looks at TLS first: with no answer over QUIC, not every protocol gets out
    final quicBlocked = report.results.any(
      (result) =>
          result.id == NetworkCheckId.NETWORK_CHECK_QUIC &&
          result.status == NetworkCheckStatus.NETWORK_CHECK_STATUS_FAILED,
    );
    final (icon, title, text, status) = switch (report.suggestion) {
      NetworkSuggestion.NETWORK_SUGGESTION_OPEN when quicBlocked => (
        Icons.lock_outline_rounded,
        s.openNoUdp.title,
        s.openNoUdp.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL,
      ),
      NetworkSuggestion.NETWORK_SUGGESTION_OPEN => (
        Icons.public_rounded,
        s.open.title,
        s.open.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_OK,
      ),
      NetworkSuggestion.NETWORK_SUGGESTION_TLS => (
        Icons.lock_outline_rounded,
        s.tls.title,
        s.tls.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL,
      ),
      NetworkSuggestion.NETWORK_SUGGESTION_UDP => (
        Icons.bolt_rounded,
        s.udp.title,
        s.udp.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL,
      ),
      NetworkSuggestion.NETWORK_SUGGESTION_PLAIN => (
        Icons.http_rounded,
        s.plain.title,
        s.plain.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL,
      ),
      NetworkSuggestion.NETWORK_SUGGESTION_DNS_TUNNEL => (
        Icons.dns_outlined,
        s.dnsTunnel.title,
        s.dnsTunnel.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL,
      ),
      NetworkSuggestion.NETWORK_SUGGESTION_CAPTIVE => (
        Icons.login_rounded,
        s.captive.title,
        s.captive.text,
        NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL,
      ),
      _ => (Icons.cloud_off_rounded, s.offline.title, s.offline.text, NetworkCheckStatus.NETWORK_CHECK_STATUS_FAILED),
    };
    final color = networkCheckColor(context, status);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: .6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const Gap(4),
                  Text(text, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One check: its status, what it tests, and each server it tried.
class _CheckTile extends ConsumerWidget {
  const _CheckTile({required this.result});
  final NetworkCheckResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nc = ref.watch(translationsProvider).requireValue.pages.networkCheck;
    final theme = Theme.of(context);
    final (title, about) = switch (result.id) {
      NetworkCheckId.NETWORK_CHECK_HTTP => (nc.checks.http.title, nc.checks.http.about),
      NetworkCheckId.NETWORK_CHECK_SYSTEM_DNS => (nc.checks.systemDns.title, nc.checks.systemDns.about),
      NetworkCheckId.NETWORK_CHECK_UDP_DNS => (nc.checks.udpDns.title, nc.checks.udpDns.about),
      NetworkCheckId.NETWORK_CHECK_TLS => (nc.checks.tls.title, nc.checks.tls.about),
      NetworkCheckId.NETWORK_CHECK_QUIC => (nc.checks.quic.title, nc.checks.quic.about),
      NetworkCheckId.NETWORK_CHECK_IPV6 => (nc.checks.ipv6.title, nc.checks.ipv6.about),
      // a check of a newer core: its id is all there is to show
      _ => (result.id.name, ''),
    };
    final ok = result.targets.where((target) => target.status == NetworkCheckStatus.NETWORK_CHECK_STATUS_OK).length;
    final checking = result.status == NetworkCheckStatus.NETWORK_CHECK_STATUS_CHECKING;
    final statusText = switch (result.status) {
      NetworkCheckStatus.NETWORK_CHECK_STATUS_OK => nc.status.ok,
      NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL => nc.status.partial,
      NetworkCheckStatus.NETWORK_CHECK_STATUS_FAILED => nc.status.failed,
      _ => nc.status.checking,
    };
    return ExpansionTile(
      key: ValueKey(result.id),
      tilePadding: const EdgeInsetsDirectional.only(start: 4, end: 8),
      leading: _StatusIcon(status: result.status),
      title: Text(title),
      subtitle: Text(
        [statusText, if (!checking) nc.answered(ok: ok, total: result.targets.length)].join(' · '),
        style: theme.textTheme.bodySmall?.copyWith(color: networkCheckColor(context, result.status)),
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsetsDirectional.only(start: 16, end: 8, bottom: 8),
      children: [
        if (about.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(about, style: theme.textTheme.bodySmall),
          ),
        for (final target in result.targets)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: _StatusIcon(status: target.status, size: 18),
            title: Text(target.name, textDirection: TextDirection.ltr),
            subtitle: target.detail.isEmpty
                ? null
                : Text(target.detail, textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall),
            trailing: target.status == NetworkCheckStatus.NETWORK_CHECK_STATUS_CHECKING
                ? null
                : Text(nc.time(ms: target.durationMs.toInt()), style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status, this.size = 24});
  final NetworkCheckStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = networkCheckColor(context, status);
    return switch (status) {
      NetworkCheckStatus.NETWORK_CHECK_STATUS_OK => Icon(Icons.check_circle_rounded, color: color, size: size),
      NetworkCheckStatus.NETWORK_CHECK_STATUS_PARTIAL => Icon(Icons.error_rounded, color: color, size: size),
      NetworkCheckStatus.NETWORK_CHECK_STATUS_FAILED => Icon(Icons.cancel_rounded, color: color, size: size),
      _ => SizedBox.square(
        dimension: size,
        child: Padding(padding: EdgeInsets.all(size / 6), child: const CircularProgressIndicator(strokeWidth: 2)),
      ),
    };
  }
}
