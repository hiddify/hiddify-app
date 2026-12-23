import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/route_rules/notifier/rule_proxies_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Picks the one proxy a rule names, from the active profile's, with a search over their names and
/// protocols. Pops the name; null when dismissed.
class RuleProxiesDialog extends HookConsumerWidget {
  const RuleProxiesDialog({super.key, required this.proxies, required this.selected});

  final List<RuleProxy> proxies;

  /// The texts the rule has now: a proxy whose name is one of them starts ticked.
  final Iterable<String> selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final query = useState('');
    final ticked = useState({for (final text in selected) text.trim().toLowerCase()});
    final needle = query.value.trim().toLowerCase();
    String protocols(RuleProxy proxy) => proxy.types.map(protocolName).join(', ');
    final shown = [
      for (final proxy in proxies)
        if (proxy.name.toLowerCase().contains(needle) || protocols(proxy).toLowerCase().contains(needle)) proxy,
    ];

    return AlertDialog(
      title: Text(t.pages.settings.routing.routeRule.rule.proxyFilterChoose),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      content: SizedBox(
        width: 420,
        height: 480,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: t.pages.configEditor.search,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (value) => query.value = value,
              ),
            ),
            const Gap(8),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          t.pages.configEditor.noMatch(query: query.value.trim()),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  // the tiles paint their ink on it, inside the list
                  : Material(
                      type: MaterialType.transparency,
                      child: ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, index) {
                          final proxy = shown[index];
                          final key = proxy.name.toLowerCase();
                          return CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                            title: Text(proxy.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text(protocols(proxy), maxLines: 1, overflow: TextOverflow.ellipsis),
                            value: ticked.value.contains(key),
                            onChanged: (on) =>
                                ticked.value = on! ? {...ticked.value, key} : ({...ticked.value}..remove(key)),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
        TextButton(
          onPressed: () => Navigator.of(context).pop([
            for (final proxy in proxies)
              if (ticked.value.contains(proxy.name.toLowerCase())) proxy.name,
          ]),
          child: Text(t.common.ok),
        ),
      ],
    );
  }
}
