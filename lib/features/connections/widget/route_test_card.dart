import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a connection to the tested site ([RouteTestNotifier.target]) would go: what DNS answers and
/// through which DNS rules and servers, the route rule, and the proxies it goes through. The
/// connections page's search box asks for it ([ConnectionsPage]); nothing here opens the site. The app box tests it again as
/// that program's connection, for the rules by app.
class RouteTestCard extends HookConsumerWidget {
  const RouteTestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final c = t.pages.connections;
    final r = c.routeTest;
    final theme = Theme.of(context);
    // the program the connection comes from, for the rules by app; none when empty
    final app = useTextEditingController();
    final result = ref.watch(routeTestNotifierProvider);
    if (result == null) return const SizedBox.shrink();
    final query = ref.read(routeTestNotifierProvider.notifier).target;

    void retest() {
      if (result.isLoading) return;
      ref.read(routeTestNotifierProvider.notifier).test(query, process: app.text);
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(c.routeOf(query: query), style: theme.textTheme.titleMedium)),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: ref.read(routeTestNotifierProvider.notifier).clear,
                ),
              ],
            ),
            TextField(
              controller: app,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: PlatformUtils.isAndroid ? r.appHintAndroid : r.appHint,
                prefixIcon: const Icon(Icons.apps_rounded),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => retest(),
            ),
            const Gap(8),
            switch (result) {
              AsyncLoading() => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
              AsyncError(:final error) => Text(r.error(message: error), style: TextStyle(color: theme.colorScheme.error)),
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
    final routing = t.pages.settings.routing;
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
        response.ruleIndex < 0
            ? r.noRule
            // the last rule, with no condition: "Other traffic" set to Block (default-outbound)
            : response.rule.isEmpty
            ? "[${response.ruleIndex}] ${routing.defaultOutbound} => ${response.action}"
            : "[${response.ruleIndex}] ${response.rule} => ${response.action}",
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
