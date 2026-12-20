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

    String label(ProxyFilterMode option) => switch (option) {
      ProxyFilterMode.all => strings.proxyFilterModes.all,
      ProxyFilterMode.contains => strings.proxyFilterModes.contains,
      ProxyFilterMode.exact => strings.proxyFilterModes.exact,
      ProxyFilterMode.regex => strings.proxyFilterModes.regex,
    };
    IconData iconOf(ProxyFilterMode option) => switch (option) {
      ProxyFilterMode.all => Icons.all_inclusive_rounded,
      ProxyFilterMode.contains => Icons.search_rounded,
      ProxyFilterMode.exact => Icons.label_rounded,
      ProxyFilterMode.regex => Icons.code_rounded,
    };
    void pick(ProxyFilterMode option) {
      mode.value = option;
      save();
    }

    // a part of the outbound above it: a soft card, inset from the list edge
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
      child: Material(
        color: colors.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.filter_alt_rounded, size: 20, color: colors.primary),
                  const Gap(8),
                  Expanded(child: Text(strings.proxyFilterTitle, style: theme.textTheme.titleSmall)),
                ],
              ),
              const Gap(12),
              LayoutBuilder(
                builder: (context, box) {
                  // four labels do not fit one line on a phone: two by two there, one segmented bar elsewhere
                  if (box.maxWidth >= 480) {
                    // the segments share the width equally: icons only when there is room for them, and a
                    // label stays on one line, shrunk a little if a translation is still too long
                    final withIcons = box.maxWidth >= 640;
                    return SegmentedButton<ProxyFilterMode>(
                      showSelectedIcon: false,
                      segments: [
                        for (final option in ProxyFilterMode.values)
                          ButtonSegment(
                            value: option,
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(label(option), maxLines: 1, softWrap: false),
                            ),
                            icon: withIcons ? Icon(iconOf(option), size: 18) : null,
                          ),
                      ],
                      selected: {mode.value},
                      onSelectionChanged: (selection) => pick(selection.first),
                    );
                  }
                  Widget chip(ProxyFilterMode option) => Expanded(
                    child: ChoiceChip(
                      showCheckmark: false,
                      avatar: Icon(iconOf(option), size: 18),
                      label: SizedBox(width: double.infinity, child: Text(label(option), maxLines: 2, textAlign: TextAlign.center)),
                      selected: mode.value == option,
                      onSelected: (_) => pick(option),
                    ),
                  );
                  const modes = ProxyFilterMode.values;
                  return Column(
                    children: [
                      for (var i = 0; i < modes.length; i += 2) ...[
                        if (i > 0) const Gap(8),
                        Row(
                          children: [
                            chip(modes[i]),
                            const Gap(8),
                            if (i + 1 < modes.length) chip(modes[i + 1]) else const Spacer(),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.topCenter,
                child: mode.value == ProxyFilterMode.all
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: TextField(
                          controller: controller,
                          textDirection: TextDirection.ltr,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: colors.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixIcon: Icon(iconOf(mode.value), size: 20),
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
              const Gap(12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    filtered ? Icons.alt_route_rounded : Icons.all_inclusive_rounded,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const Gap(8),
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
