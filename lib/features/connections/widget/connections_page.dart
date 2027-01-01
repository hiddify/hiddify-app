import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:grpc/grpc.dart' show GrpcError;
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/features/connections/widget/route_test_card.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/number_formatters.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The totals with their arrows, left to right in every language: in a right-to-left text each arrow stood
/// next to the other's number.
String trafficTotals(int upload, int download) => '\u2066↑ ${upload.size()}  ↓ ${download.size()}\u2069';

/// The connections the core carries now, with the rule and the proxies each went through and its
/// traffic, and a route test: where a site would go, without opening it.
class ConnectionsPage extends HookConsumerWidget {
  const ConnectionsPage({super.key, this.openRouteTest = false});

  /// Whether the page opens with the fields of the route test.
  final bool openRouteTest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final c = t.pages.connections;
    final connections = ref.watch(connectionsNotifierProvider);
    final filter = useState('');
    final routeTest = ref.watch(routeTestNotifierProvider);
    final list = connections.value;
    final shown = list?.connections.where((connection) => connectionMatches(connection, filter.value)).toList();
    final query = filter.value.trim();

    useEffect(() {
      // a provider cannot change while the widgets build
      if (openRouteTest) Future.microtask(() => context.mounted ? ref.read(routeTestNotifierProvider.notifier).open() : null);
      return null;
    }, const []);

    // one box both searches the connections and names a site to test the route of; with no site, the
    // test opens to fill in
    void testRoute() {
      if (routeTest?.result?.isLoading ?? false) return;
      final notifier = ref.read(routeTestNotifierProvider.notifier);
      query.isEmpty ? notifier.open() : notifier.testSite(query);
    }

    Future<void> close(String? id) async {
      final result = await ref.read(connectionsNotifierProvider.notifier).close(id);
      result.match(
        (error) => ref.read(inAppNotificationControllerProvider).showErrorToast(c.closeFailed(message: error)),
        (_) {},
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(c.title),
        actions: [
          if (list != null && list.connections.isNotEmpty)
            IconButton(
              tooltip: c.closeAll,
              icon: const Icon(Icons.clear_all_rounded),
              onPressed: () => close(null),
            ),
          const Gap(8),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                sliver: SliverToBoxAdapter(
                  child: TextField(
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.search,
                    autocorrect: false,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: c.filter,
                      hintMaxLines: 2,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: c.testRoute,
                        icon: const Icon(Icons.alt_route_rounded),
                        onPressed: testRoute,
                      ),
                    ),
                    onChanged: (value) => filter.value = value,
                    onSubmitted: (_) => testRoute(),
                  ),
                ),
              ),
              if (query.isNotEmpty && list != null && shown!.isEmpty && routeTest?.result == null)
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(child: Text(c.noMatch(query: query), style: Theme.of(context).textTheme.bodyMedium)),
                        const Gap(8),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.alt_route_rounded),
                          label: Text(c.testRoute),
                          onPressed: testRoute,
                        ),
                      ],
                    ),
                  ),
                ),
              if (routeTest != null)
                const SliverPadding(
                  padding: EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                  sliver: SliverToBoxAdapter(child: RouteTestCard()),
                ),
              // iOS cannot tell which app opened a connection
              if (!PlatformUtils.isIOS)
                SliverToBoxAdapter(
                  child: SwitchListTile.adaptive(
                    title: Text(c.showPrograms),
                    subtitle: Text(c.showProgramsMsg),
                    secondary: const Icon(Icons.apps_rounded),
                    value: ref.watch(ConfigOptions.findProcess),
                    onChanged: ref.read(ConfigOptions.findProcess.notifier).update,
                  ),
                ),
              ...switch (connections) {
                // also over a list read before: it no longer changes until the stream is back
                AsyncError(:final error) => [
                  _message(context, c.error(message: _errorText(error)), Icons.error_outline_rounded),
                ],
                _ when list == null && connections.isLoading => [
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                ],
                _ when list == null => [_message(context, c.notRunning, Icons.link_off_rounded)],
                _ => [
                  SliverPadding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        "${c.count(n: shown!.length)}  ·  ${trafficTotals(list.uploadTotal.toInt(), list.downloadTotal.toInt())}",
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ),
                  // a search with no match offers its route test above instead
                  if (shown.isEmpty && query.isEmpty)
                    _message(context, c.empty, Icons.inbox_outlined)
                  else
                    SliverList.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, index) => _ConnectionTile(
                        key: ValueKey(shown[index].id),
                        connection: shown[index],
                        onClose: () => close(shown[index].id),
                      ),
                    ),
                ],
              },
              SliverGap(32 + MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _message(BuildContext context, String text, IconData icon) {
    final theme = Theme.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.outline),
            const Gap(8),
            Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  static String _errorText(Object error) {
    // its toString is "gRPC Error (code: 9, codeName: FAILED_PRECONDITION, message: ..., ...)"
    if (error is GrpcError) return error.message ?? error.codeName;
    return error.toString();
  }
}

class _ConnectionTile extends ConsumerWidget {
  const _ConnectionTile({super.key, required this.connection, required this.onClose});

  final Connection connection;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final c = t.pages.connections;
    final theme = Theme.of(context);
    final program = programName(connection.process);
    final title = connection.host.isNotEmpty ? connection.host : connection.destination;
    final details = [
      if (program.isNotEmpty) program,
      [connection.network, if (connection.protocol.isNotEmpty) connection.protocol].join('/'),
      if (connection.host.isNotEmpty && connection.destination.isNotEmpty) connection.destination,
    ].join('  ·  ');
    final chain = connection.chain.map(displayTag).where((tag) => tag.isNotEmpty).join(' → ');
    final rule = connection.rule.isEmpty ? c.finalRule : connection.rule;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return ListTile(
      leading: Icon(connection.network == 'udp' ? Icons.podcasts_rounded : Icons.swap_horiz_rounded),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(details, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
          if (chain.isNotEmpty)
            Text(
              chain,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
            ),
          Text(rule, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
        ],
      ),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text("↑ ${connection.uploadSpeed.toInt().speed()}", style: muted),
              Text("↓ ${connection.downloadSpeed.toInt().speed()}", style: muted),
              Text(
                "${connection.upload.toInt().size()} / ${connection.download.toInt().size()}",
                style: muted,
              ),
            ],
          ),
          IconButton(tooltip: c.close, icon: const Icon(Icons.close_rounded), onPressed: onClose),
        ],
      ),
    );
  }
}
