import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart' show latinName;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The DNS server that alone looks up the domains of a rule, through the proxies the rule chose; empty for the app's
/// remote DNS. [problem] is why the core could not use it as the rule is now.
class RuleDnsField extends HookConsumerWidget {
  const RuleDnsField({super.key, required this.value, required this.problem, required this.onChanged});

  final String value;
  final String? problem;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(translationsProvider).requireValue.pages.settings.routing.routeRule.rule;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = useTextEditingController(text: value);
    // a part of the outbound, as the card of its proxies above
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
                  Icon(Icons.dns_rounded, size: 20, color: colors.primary),
                  const Gap(8),
                  Expanded(child: Text(strings.proxyDnsTitle, style: theme.textTheme.titleSmall)),
                ],
              ),
              const Gap(12),
              TextField(
                controller: text,
                textDirection: TextDirection.ltr,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.url,
                // the digits of an address stay Latin in Persian
                style: theme.textTheme.bodyLarge?.copyWith(locale: latinName),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  hintText: 'https://1.1.1.1/dns-query',
                  hintTextDirection: TextDirection.ltr,
                  hintStyle: theme.textTheme.bodyLarge?.copyWith(locale: latinName, color: colors.onSurfaceVariant),
                  errorText: problem,
                  errorMaxLines: 6,
                ),
                onChanged: (text) => onChanged(text.trim()),
              ),
              const Gap(12),
              Text(strings.proxyDnsHint, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
