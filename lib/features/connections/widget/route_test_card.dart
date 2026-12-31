import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/app_based_routing/data/installed_apps_list.dart';
import 'package:hiddify/features/app_based_routing/model/app_package_info.dart';
import 'package:hiddify/features/connections/model/route_test_query.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/features/connections/widget/app_picker_dialog.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The route test ([RouteTestNotifier]): the site, its IP address, the app, the port and the network of a
/// connection, and where it would go: what DNS answers and through which DNS rules and servers, the route
/// rule, and the proxies it goes through. Nothing here opens the site. The connections page's search box
/// fills in the site, or the IP address, too ([ConnectionsPage]).
class RouteTestCard extends HookConsumerWidget {
  const RouteTestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final c = t.pages.connections;
    final r = c.routeTest;
    final theme = Theme.of(context);
    final test = ref.watch(routeTestNotifierProvider);
    final query = test?.query ?? const RouteTestQuery();
    final site = _useField(query.target);
    final address = _useField(query.address);
    final app = _useField(query.process);
    final port = _useField(query.port == 0 ? '' : '${query.port}');
    // where the system has no list of apps to pick from, the programs of the connections now
    final hasApps =
        PlatformUtils.isAndroid ||
        ref.watch(
          connectionsNotifierProvider.select((list) => list.value?.connections.any((c) => c.process.isNotEmpty) ?? false),
        );
    if (test == null) return const SizedBox.shrink();
    final notifier = ref.read(routeTestNotifierProvider.notifier);
    final result = test.result;
    final canTest = !query.isEmpty && !(result?.isLoading ?? false);

    void run() {
      if (canTest) notifier.test();
    }

    Future<List<AppPackageInfo>> apps() async {
      if (PlatformUtils.isAndroid) return installedApps(hideSystem: false);
      final programs = {
        for (final connection in ref.read(connectionsNotifierProvider).value?.connections ?? const <Connection>[])
          if (connection.process.isNotEmpty) programName(connection.process),
      }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return [for (final name in programs) AppPackageInfo(packageName: name, name: name, icon: null)];
    }

    Future<void> pickApp() async {
      final picked = await ref.read(dialogNotifierProvider.notifier).show<String>(AppPickerDialog(load: apps));
      if (picked == null || !context.mounted) return;
      final current = ref.read(routeTestNotifierProvider);
      if (current != null) notifier.edit(current.query.copyWith(process: picked));
    }

    Widget field(
      TextEditingController controller,
      String label,
      RouteTestQuery Function(String value) edited, {
      String? hint,
      String? helper,
      Widget? suffix,
      TextInputType? keyboard,
      List<TextInputFormatter>? formatters,
    }) => TextField(
      controller: controller,
      autocorrect: false,
      keyboardType: keyboard,
      inputFormatters: formatters,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        suffixIcon: suffix,
        // so the hint shows: the port tested when none is given
        floatingLabelBehavior: keyboard == TextInputType.number ? FloatingLabelBehavior.always : null,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) => notifier.edit(edited(value)),
      onSubmitted: (_) => run(),
    );

    final siteField = field(
      site,
      r.site,
      (value) => query.copyWith(target: value),
      hint: r.hint,
      keyboard: TextInputType.url,
    );
    final addressField = field(
      address,
      r.address,
      (value) => query.copyWith(address: value),
      hint: '203.0.113.7',
      helper: r.addressHelp,
    );
    final appField = field(
      app,
      r.app,
      (value) => query.copyWith(process: value),
      hint: PlatformUtils.isAndroid ? 'com.android.chrome' : 'chrome.exe',
      suffix: hasApps
          ? IconButton(tooltip: r.chooseApp, icon: const Icon(Icons.apps_rounded), onPressed: pickApp)
          : null,
    );
    final portAndNetwork = Row(
      children: [
        Expanded(
          child: field(
            port,
            r.port,
            (value) => query.copyWith(port: int.tryParse(value) ?? 0),
            hint: '443',
            keyboard: TextInputType.number,
            formatters: [
              TextInputFormatter.withFunction(
                (before, after) => after.text.isEmpty || _isPort(after.text) ? after : before,
              ),
            ],
          ),
        ),
        const Gap(12),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'tcp', label: Text('TCP')),
            ButtonSegment(value: 'udp', label: Text('UDP')),
          ],
          selected: {query.network},
          onSelectionChanged: (value) => notifier.edit(query.copyWith(network: value.first)),
        ),
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    result == null ? r.title : c.routeOf(query: query.target.isEmpty ? query.address : query.target),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: notifier.close,
                ),
              ],
            ),
            const Gap(8),
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < 560
                  ? Column(
                      children: [
                        siteField,
                        const Gap(12),
                        addressField,
                        const Gap(12),
                        appField,
                        const Gap(12),
                        portAndNetwork,
                      ],
                    )
                  : Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: siteField),
                            const Gap(12),
                            Expanded(child: addressField),
                          ],
                        ),
                        const Gap(12),
                        Row(
                          children: [
                            Expanded(child: appField),
                            const Gap(12),
                            Expanded(child: portAndNetwork),
                          ],
                        ),
                      ],
                    ),
            ),
            const Gap(12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.alt_route_rounded),
                label: Text(r.test),
                onPressed: canTest ? run : null,
              ),
            ),
            switch (result) {
              null => const SizedBox.shrink(),
              AsyncLoading() => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
              AsyncError(:final error) => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  r.error(message: error is NoProfileToTest ? t.dialogs.noActiveProfile.title : error),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              AsyncData(:final value) => _RouteTestResult(response: value),
            },
          ],
        ),
      ),
    );
  }

  static bool _isPort(String text) {
    final port = RegExp(r'^\d{1,5}$').hasMatch(text) ? int.parse(text) : 0;
    return port > 0 && port <= 65535;
  }
}

/// A field's controller that follows [value] when it changes elsewhere: the page's search box, the app
/// picker, the same card on another page. What the user types here is [value] already, but for its spaces.
TextEditingController _useField(String value) {
  final controller = useTextEditingController(text: value);
  useEffect(() {
    if (controller.text.trim() != value) controller.text = value;
    return null;
  }, [value]);
  return controller;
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
          if (response.missingRuleSets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                r.missingRuleSets(names: response.missingRuleSets.join(', ')),
                style: theme.textTheme.bodySmall?.copyWith(color: error),
              ),
            ),
          // a site with no address, as DNS is not asked before connecting
          if (response.offline && response.domain.isNotEmpty && response.destination.startsWith(response.domain))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(r.offlineNote, style: theme.textTheme.bodySmall),
            ),
          const Gap(8),
          Text(r.note, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
        ],
      ),
    );
  }
}
