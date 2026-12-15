import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/route_rules/model/proxy_filter.dart';
import 'package:hiddify/utils/validators.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Which proxies a rule that goes through the proxy may use, as a part of its outbound: all of
/// them, or only those whose name contains a text, is a name, or matches an expression. The
/// choice is written as the core's expression ([ProxyFilter.toRegex]); a sentence under it says
/// what the rule then does.
class ProxyFilterEditor extends HookConsumerWidget {
  const ProxyFilterEditor({super.key, required this.value, required this.onChanged});

  /// The saved expression.
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.pages.settings.routing.routeRule.rule;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final initial = useMemoized(() => ProxyFilter.parse(value));
    final mode = useState(initial.mode);
    final controller = useTextEditingController(text: initial.text);
    useListenable(controller);

    final filter = ProxyFilter(mode.value, controller.text);
    final regex = filter.toRegex();
    final valid = isProxyFilter(regex);

    void save() {
      final next = ProxyFilter(mode.value, controller.text).toRegex();
      if (isProxyFilter(next) && next != value) onChanged(next);
    }

    final text = controller.text.trim();
    final summary = switch (mode.value) {
      _ when text.isEmpty || mode.value == ProxyFilterMode.all => strings.proxyFilterAll,
      ProxyFilterMode.contains => strings.proxyFilterContains(text: text),
      ProxyFilterMode.exact => strings.proxyFilterExact(text: text),
      _ => strings.proxyFilterRegex(text: text),
    };
    final filtered = mode.value != ProxyFilterMode.all && text.isNotEmpty;

    return Padding(
      // a part of the outbound above it: indented, and joined to it by a line on the start side
      padding: const EdgeInsetsDirectional.fromSTEB(28, 0, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: colors.primary.withValues(alpha: .5), width: 2)),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 14, top: 4, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.filter_alt_rounded, size: 18, color: colors.primary),
                  const Gap(6),
                  Text(strings.proxyFilterTitle, style: theme.textTheme.titleSmall),
                ],
              ),
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final option in ProxyFilterMode.values)
                    ChoiceChip(
                      label: Text(switch (option) {
                        ProxyFilterMode.all => strings.proxyFilterModes.all,
                        ProxyFilterMode.contains => strings.proxyFilterModes.contains,
                        ProxyFilterMode.exact => strings.proxyFilterModes.exact,
                        ProxyFilterMode.regex => strings.proxyFilterModes.regex,
                      }),
                      selected: mode.value == option,
                      onSelected: (_) {
                        mode.value = option;
                        save();
                      },
                    ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                child: mode.value == ProxyFilterMode.all
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: TextField(
                          controller: controller,
                          textDirection: TextDirection.ltr,
                          autocorrect: false,
                          decoration: InputDecoration(
                            isDense: true,
                            border: const OutlineInputBorder(),
                            prefixIcon: Icon(
                              mode.value == ProxyFilterMode.regex ? Icons.code_rounded : Icons.search_rounded,
                              size: 20,
                            ),
                            hintText: switch (mode.value) {
                              ProxyFilterMode.exact => strings.proxyFilterExample.exact,
                              ProxyFilterMode.regex => strings.proxyFilterExample.regex,
                              _ => strings.proxyFilterExample.contains,
                            },
                            errorText: valid ? null : strings.validProxyFilter,
                          ),
                          onChanged: (_) => save(),
                        ),
                      ),
              ),
              const Gap(10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    filtered ? Icons.alt_route_rounded : Icons.all_inclusive_rounded,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const Gap(6),
                  Expanded(
                    child: Text(
                      filtered ? '$summary ${strings.proxyFilterGroup}' : summary,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
