import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/route_rules/model/proxy_filter.dart';
import 'package:hiddify/features/route_rules/notifier/rule_proxies_provider.dart';
import 'package:hiddify/utils/validators.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Which proxies a rule that goes through the proxy may use, as a part of its outbound: all of
/// them, or only those whose name contains a text or is a name (any number of them, typed or picked
/// from the active profile's proxies), or matches an expression. The choice is written as the core's
/// expression ([ProxyFilter.toRegex]); a sentence under it says what the rule then does.
class ProxyFilterEditor extends HookConsumerWidget {
  const ProxyFilterEditor({super.key, required this.value, required this.onChanged, this.blocksWithoutProxy = false});

  /// The saved expression.
  final String value;
  final ValueChanged<String> onChanged;

  /// What the core does when none matches: blocks the rule (`strict-proxy-filter`, or a DNS server of its own), or
  /// uses the main proxy.
  final bool blocksWithoutProxy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.pages.settings.routing.routeRule.rule;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final initial = useMemoized(() => ProxyFilter.parse(value));
    final byText = initial.mode == ProxyFilterMode.contains || initial.mode == ProxyFilterMode.exact;
    final mode = useState(initial.mode);
    // contains and exact take any number of texts: each is a chip, and the one being typed is in the
    // field; it counts too, so a rule saved before it is added has it
    final texts = useState(byText ? initial.texts : const <String>[]);
    final draft = useTextEditingController();
    final draftFocus = useFocusNode();
    // where the text in the field goes among the chips: the place of the chip being edited, else last
    final draftAt = useState<int?>(null);
    final regexText = useTextEditingController(text: byText ? '' : initial.texts.firstOrNull ?? '');
    useListenable(draft);
    useListenable(regexText);

    ProxyFilter current() => switch (mode.value) {
      ProxyFilterMode.all => const ProxyFilter(ProxyFilterMode.all, []),
      ProxyFilterMode.regex => ProxyFilter(ProxyFilterMode.regex, [regexText.text.trim()]),
      final mode => ProxyFilter(
        mode,
        draft.text.trim().isEmpty
            ? texts.value
            : ([...texts.value]..insert(draftAt.value ?? texts.value.length, draft.text.trim())),
      ),
    };

    void save() {
      final next = current().toRegex();
      if (isProxyFilter(next) && next != value) onChanged(next);
    }

    /// Makes the text in the field a chip.
    void addDraft() {
      final seen = <String>{};
      texts.value = [
        for (final text in current().texts)
          if (seen.add(text.toLowerCase())) text,
      ];
      draft.clear();
      draftAt.value = null;
      save();
    }

    void edit(String text) {
      addDraft();
      final index = texts.value.indexOf(text);
      if (index < 0) return;
      texts.value = [...texts.value]..removeAt(index);
      draftAt.value = index;
      draft.text = text;
      draftFocus.requestFocus();
    }

    void remove(int index) {
      texts.value = [...texts.value]..removeAt(index);
      if (draftAt.value case final at? when index < at) draftAt.value = at - 1;
      save();
    }

    final filter = current();
    final regex = filter.toRegex();
    final valid = isProxyFilter(regex);
    final takesTexts = mode.value == ProxyFilterMode.contains || mode.value == ProxyFilterMode.exact;
    final filtered = regex.isNotEmpty;
    final many = filter.texts.length > 1;
    final summary = switch (mode.value) {
      _ when !filtered => strings.proxyFilterAll,
      ProxyFilterMode.contains when many => strings.proxyFilterContainsAny,
      ProxyFilterMode.contains => strings.proxyFilterContains(text: filter.texts.single),
      ProxyFilterMode.exact when many => strings.proxyFilterExactAny,
      ProxyFilterMode.exact => strings.proxyFilterExact(text: filter.texts.single),
      _ => strings.proxyFilterRegex(text: regex),
    };
    // the rules serve every profile, so a saved name may be of another one; when no text matches,
    // the core uses the main proxy
    final proxies = takesTexts ? ref.watch(ruleProxiesProvider).value ?? const <RuleProxy>[] : const <RuleProxy>[];
    bool isMissing(String text) =>
        proxies.isNotEmpty && !proxies.any((proxy) => ProxyFilter.matches(mode.value, text, proxy.name));
    final missing = takesTexts ? filter.texts.where(isMissing).toList() : const <String>[];

    Future<void> choose() async {
      addDraft();
      final before = {for (final text in texts.value) text.toLowerCase()};
      final chosen = await ref
          .read(dialogNotifierProvider.notifier)
          .showRuleProxies(proxies: proxies, selected: texts.value);
      if (chosen == null || !context.mounted) return;
      final names = {for (final name in chosen) name.toLowerCase()};
      final listed = {for (final proxy in proxies) proxy.name.toLowerCase()};
      texts.value = [
        // a text that is no proxy's whole name was not in the list to be unticked
        for (final text in texts.value)
          if (names.contains(text.toLowerCase()) || !listed.contains(text.toLowerCase())) text,
        for (final name in chosen)
          if (!before.contains(name.toLowerCase())) name,
      ];
      save();
    }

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
      if (option == mode.value) return;
      if (option == ProxyFilterMode.regex && takesTexts && filtered) {
        // the same proxies, as an expression to go on from
        regexText.text = regex;
      } else if (mode.value == ProxyFilterMode.regex && option != ProxyFilterMode.all) {
        final parsed = ProxyFilter.parse(regexText.text);
        texts.value = parsed.mode == ProxyFilterMode.regex ? const [] : parsed.texts;
        draft.clear();
        draftAt.value = null;
      }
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
                      // a chip keeps its label on one line and fades what does not fit: shrunk a little instead
                      label: SizedBox(
                        width: double.infinity,
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label(option), maxLines: 1, softWrap: false)),
                      ),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (takesTexts && texts.value.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (final (index, text) in texts.value.indexed)
                                      InputChip(
                                        avatar: isMissing(text)
                                            ? Icon(Icons.warning_amber_rounded, size: 18, color: colors.error)
                                            : null,
                                        label: Text(text, overflow: TextOverflow.ellipsis),
                                        tooltip: t.common.edit,
                                        onPressed: () => edit(text),
                                        deleteButtonTooltipMessage: t.common.delete,
                                        onDeleted: () => remove(index),
                                      ),
                                  ],
                                ),
                              ),
                            TextField(
                              // the expression and the texts have a field each
                              key: ValueKey(takesTexts),
                              controller: takesTexts ? draft : regexText,
                              focusNode: takesTexts ? draftFocus : null,
                              textDirection: TextDirection.ltr,
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: colors.surface,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                prefixIcon: Icon(iconOf(mode.value), size: 20),
                                suffixIcon: takesTexts && draft.text.trim().isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.add_rounded),
                                        tooltip: t.common.add,
                                        onPressed: addDraft,
                                      )
                                    : null,
                                hintText: switch (mode.value) {
                                  // beside chips an example reads like one more text
                                  _ when takesTexts && texts.value.isNotEmpty => t.common.add,
                                  ProxyFilterMode.exact => strings.proxyFilterExample.exact,
                                  ProxyFilterMode.regex => strings.proxyFilterExample.regex,
                                  _ => strings.proxyFilterExample.contains,
                                },
                                errorText: valid ? null : strings.validProxyFilter,
                              ),
                              onChanged: (_) => save(),
                              // Enter adds the text and stays in the field for the next one
                              onEditingComplete: takesTexts ? addDraft : null,
                            ),
                          ],
                        ),
                      ),
              ),
              if (proxies.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    onPressed: choose,
                    icon: const Icon(Icons.checklist_rounded, size: 18),
                    label: Text(strings.proxyFilterChoose),
                  ),
                ),
              if (missing.isNotEmpty) ...[
                const Gap(12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: colors.error),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        missing.length == filter.texts.length
                            ? (blocksWithoutProxy ? strings.proxyFilterMissingAllBlocked : strings.proxyFilterMissingAll)
                            : strings.proxyFilterMissing(names: missing.join(', ')),
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
                      ),
                    ),
                  ],
                ),
              ],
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
                      filtered
                          ? '$summary ${blocksWithoutProxy ? strings.proxyFilterGroupBlocked : strings.proxyFilterGroup}'
                          : summary,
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
