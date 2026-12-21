import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The name patterns of a filter field: one a line, without blank lines.
List<String> filterPatterns(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
];

/// The filter of a profile in its settings: which of its proxies run, by name, protocol and
/// country, each to include ("only these") or exclude ("remove these"), and without insecure ones
/// or duplicates. The core applies it each time it builds the config (hiddify-core
/// config.FilteredProxies), so it holds after every update of the subscription. [onChanged] gets
/// the profile's override with the filter changed.
class ProfileFilterSection extends HookConsumerWidget {
  const ProfileFilterSection({super.key, required this.profileId, required this.userOverride, required this.onChanged});

  final String profileId;
  final UserOverride userOverride;
  final ValueChanged<UserOverride> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.profileDetails.filter;
    final theme = Theme.of(context);
    final proxies = ref.watch(profileProxyListProvider(profileId)).value ?? const <ProfileProxy>[];
    final o = userOverride;
    // include or exclude, for a kind whose list is still empty: what the user picked last
    final onlyProtocols = useState((o.keepProtocols ?? const []).isNotEmpty);
    final onlyCountries = useState((o.keepCountries ?? const []).isNotEmpty);
    final label = theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurface);
    final hint = theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurfaceVariant);

    Widget names(String title, List<String>? values, UserOverride Function(List<String>) changed) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      // one pattern a line: the field takes new lines, and a pattern may hold a comma
      child: TextFormField(
        initialValue: (values ?? const []).join('\n'),
        minLines: 1,
        maxLines: 4,
        keyboardType: TextInputType.multiline,
        autocorrect: false,
        decoration: InputDecoration(
          isDense: true,
          label: Text(title),
          hintText: text.namesHint,
          hintStyle: theme.textTheme.bodySmall,
        ),
        onChanged: (value) => onChanged(changed(filterPatterns(value))),
      ),
    );

    // a kind with its include or exclude choice and its values; the ticked ones are kept or
    // dropped, and switching moves them from one list to the other
    Widget kind({
      required String title,
      required ValueNotifier<bool> only,
      required Iterable<String> values,
      required List<String> kept,
      required List<String> dropped,
      required String Function(String) name,
      required UserOverride Function(List<String> keep, List<String> drop) changed,
    }) {
      final ticked = only.value ? kept : dropped;
      UserOverride withTicked(List<String> list) => only.value ? changed(list, const []) : changed(const [], list);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(title, style: label),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    ButtonSegment(value: true, label: Text(text.onlyThese)),
                    ButtonSegment(value: false, label: Text(text.removeThese)),
                  ],
                  selected: {only.value},
                  onSelectionChanged: (selected) {
                    only.value = selected.first;
                    if (ticked.isNotEmpty) onChanged(withTicked(ticked));
                  },
                ),
              ],
            ),
            const Gap(6),
            // says what the chosen mode does to the unticked ones
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  only.value ? Icons.check_circle_outline : Icons.remove_circle_outline,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const Gap(6),
                Expanded(child: Text(only.value ? text.onlyTheseHint : text.removeTheseHint, style: hint)),
              ],
            ),
            const Gap(8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final value in {...values, ...ticked})
                  FilterChip(
                    label: Text(name(value)),
                    selected: ticked.contains(value),
                    onSelected: (selected) => onChanged(
                      withTicked(selected ? [...ticked, value] : ticked.where((e) => e != value).toList()),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    final protocols = kindsOf(proxies).protocols.map((e) => e.$1);
    final countries = {
      for (final proxy in proxies)
        if (countryOf(proxy.tag) case final code?) code,
    }.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.filter_alt_outlined),
          title: Text(text.title, style: label),
          subtitle: Text(text.subtitle, style: hint),
          dense: true,
        ),
        names(text.keepNames, o.keepNames, (v) => o.copyWith(keepNames: v)),
        names(text.dropNames, o.dropNames, (v) => o.copyWith(dropNames: v)),
        if (protocols.isNotEmpty || [...?o.keepProtocols, ...?o.dropProtocols].isNotEmpty)
          kind(
            title: text.protocols,
            only: onlyProtocols,
            values: protocols,
            kept: o.keepProtocols ?? const [],
            dropped: o.dropProtocols ?? const [],
            name: protocolName,
            changed: (keep, drop) => o.copyWith(keepProtocols: keep, dropProtocols: drop),
          ),
        if (countries.isNotEmpty || [...?o.keepCountries, ...?o.dropCountries].isNotEmpty)
          kind(
            title: text.countries,
            only: onlyCountries,
            values: countries,
            kept: o.keepCountries ?? const [],
            dropped: o.dropCountries ?? const [],
            name: (code) => '${flagOf(code)} $code',
            changed: (keep, drop) => o.copyWith(keepCountries: keep, dropCountries: drop),
          ),
        SwitchListTile.adaptive(
          title: Text(text.dropInsecure, style: label),
          value: o.dropInsecure ?? false,
          onChanged: (value) => onChanged(o.copyWith(dropInsecure: value)),
        ),
        SwitchListTile.adaptive(
          title: Text(text.dropDuplicates, style: label),
          subtitle: Text(text.dropDuplicatesHint, style: hint),
          value: o.dropDuplicates ?? false,
          onChanged: (value) => onChanged(o.copyWith(dropDuplicates: value)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(text.noneLeft, style: hint),
        ),
      ],
    );
  }
}
