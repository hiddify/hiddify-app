import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A box to type a site in, and where a connection to it would go: what DNS answers and through
/// which DNS rules and servers, the route rule, and the proxies it goes through.
class RouteTestCard extends HookConsumerWidget {
  const RouteTestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final r = t.pages.connections.routeTest;
    final theme = Theme.of(context);
    final controller = useTextEditingController();
    // the program the connection comes from, for the rules by app; none when empty
    final app = useTextEditingController();
    final running = ref.watch(serviceRunningProvider);
    final result = ref.watch(routeTestNotifierProvider);
    final busy = result?.isLoading ?? false;

    void test() {
      if (!running || busy) return;
      ref.read(routeTestNotifierProvider.notifier).test(controller.text, process: app.text);
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.title, style: theme.textTheme.titleMedium),
            Text(r.subtitle, style: theme.textTheme.bodySmall),
            const Gap(12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: running,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.search,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: r.hint,
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => test(),
                  ),
                ),
                const Gap(8),
                FilledButton(
                  onPressed: running && !busy ? test : null,
                  child: busy
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(r.test),
                ),
              ],
            ),
            const Gap(8),
            TextField(
              controller: app,
              enabled: running,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: PlatformUtils.isAndroid ? r.appHintAndroid : r.appHint,
                prefixIcon: const Icon(Icons.apps_rounded),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => test(),
            ),
            if (running)
              switch (result) {
                null || AsyncLoading() => const SizedBox.shrink(),
                AsyncError(:final error) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(r.error(message: error), style: TextStyle(color: theme.colorScheme.error)),
                ),
                AsyncData(:final value) => _RouteTestResult(response: value),
              },
          ],
        ),
      ),
    );
  }
}

class _RouteTestResult extends ConsumerWidget {
  const _RouteTestResult({required this.response});

  final RouteTestResponse response;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final r = t.pages.connections.routeTest;
    final theme = Theme.of(context);
    final error = theme.colorScheme.error;

    // the test could not run at all: nothing was routed
    if (response.error.isNotEmpty && response.outbound.isEmpty && response.rule.isEmpty && response.ruleIndex < 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(r.error(message: response.error), style: TextStyle(color: error)),
      );
    }

    final hijack = response.action.startsWith('hijack-dns');
    final blocked = response.error.isNotEmpty;
    final chain = response.chain.map(displayTag).where((tag) => tag.isNotEmpty).join(' → ');
    // behind the local proxy (no TUN) the program asks no DNS: only a resolve rule may ask
    final askedDns = response.addresses.isNotEmpty || response.dnsError.isNotEmpty;
    final rows = <(String, String, Color?)>[
      if (response.domain.isNotEmpty && askedDns)
        (
          r.dnsAnswer,
          response.addresses.isNotEmpty ? response.addresses.join(', ') : response.dnsError,
          response.addresses.isEmpty ? error : null,
        ),
      if (response.domain.isNotEmpty && (askedDns || response.dnsRules.isNotEmpty))
        (
          r.dnsRules,
          response.dnsRules.isEmpty
              ? r.noDnsRule
              : response.dnsRules.map((rule) => "[${rule.index}] ${rule.rule} => ${rule.action}").join('\n'),
          null,
        ),
      if (response.dnsServers.isNotEmpty)
        (
          r.dnsServers,
          response.dnsServers.map((server) => "${displayTag(server.tag)} (${server.type})").join(', '),
          null,
        ),
      (
        r.rule,
        response.ruleIndex < 0 ? r.noRule : "[${response.ruleIndex}] ${response.rule} => ${response.action}",
        null,
      ),
      if (hijack)
        (r.outbound, r.dnsHijack, null)
      else if (blocked)
        (r.blocked, response.error, error)
      else
        (r.outbound, chain.isNotEmpty ? chain : displayTag(response.outbound), theme.colorScheme.primary),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (response.destination.isNotEmpty)
            SelectableText(
              [response.destination, if (response.inbound.isNotEmpty) response.inbound].join('  ·  '),
              style: theme.textTheme.labelLarge,
            ),
          for (final (label, value, color) in rows)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  SelectableText(value, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
                ],
              ),
            ),
          const Gap(8),
          Text(r.note, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
        ],
      ),
    );
  }
}
