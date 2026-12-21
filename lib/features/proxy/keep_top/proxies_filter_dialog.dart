import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// The proxies page has one filter: the profile's keep top filter, which the core applies, so the
// proxies left out do not run (L43). Before, a second filter icon only hid rows of the list, while
// keep top went on running the slow and the other proxies. The ping limit is keep-top-max-ping
// (sing-box keep_top.max_delay), the protocols keep-top-protocols, REALITY keep-top-security, the
// insecure ones the profile filter's drop-insecure; only "invalid" is the list's own
// (ProxiesFilter): those configs never answer, and keep top rests them already.

/// The ping limits offered, in milliseconds.
const proxiesFilterPings = [100, 200, 300, 500, 1000];

/// The security keep top keeps for "REALITY only" (hiddify-core config.ProxySecurity).
const realitySecurity = 'reality';

/// In the proxy list's action bar: the one filter icon, lit while the profile runs only some of its
/// proxies, by the filter or by keep top, or the list hides some.
class ProxiesFilterAction extends ConsumerWidget {
  const ProxiesFilterAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final profile = ref.watch(activeProfileProvider).value;
    if (profile == null) return const SizedBox.shrink();
    final all = ref.watch(profileProxyListProvider(profile.id)).value ?? const <ProfileProxy>[];
    final keepTop = profile.keepTop;
    final total = countOfKinds(all, profile.keepTopProtocols, profile.keepTopTransports, profile.keepTopSecurity);
    final filtered =
        profile.keepTags.isNotEmpty ||
        profile.keepsKinds ||
        profile.keepTopMaxPing > 0 ||
        (profile.userOverride?.dropInsecure ?? false) ||
        keepTop == keepTopAnswering ||
        (keepTop > 0 && total > keepTop) ||
        ref.watch(proxiesFilterNotifierProvider).active;
    return IconButton(
      tooltip: t.pages.proxies.filter.title,
      isSelected: filtered,
      icon: const Icon(Icons.filter_alt_outlined),
      selectedIcon: const Icon(Icons.filter_alt_rounded),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => ProxiesFilterDialog(profile: profile, proxies: all),
      ),
    );
  }
}

/// The filter of [profile]'s [proxies]: the ping limit, the protocols, REALITY only, and hiding the
/// insecure and the invalid ones, with the way to "how many run" (keep top). Nothing changes until
/// it is applied, in one change: the core then runs only the proxies that fit it.
class ProxiesFilterDialog extends HookConsumerWidget {
  const ProxiesFilterDialog({super.key, required this.profile, required this.proxies});

  final ProfileEntity profile;
  final List<ProfileProxy> proxies;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final listFilter = ref.watch(proxiesFilterNotifierProvider);
    final maxPing = useState(profile.keepTopMaxPing);
    final protocols = useState({for (final p in profile.keepTopProtocols) p.toLowerCase()});
    final reality = useState(profile.keepTopSecurity.contains(realitySecurity));
    final dropInsecure = useState(profile.userOverride?.dropInsecure ?? false);
    final hideInvalid = useState(listFilter.hideInvalid);

    final kinds = useMemoized(() => kindsOf(proxies), [proxies]);
    // a protocol chosen stays offered even when the profile has none of it now
    final offered = [
      for (final (protocol, _) in kinds.protocols) protocol,
      for (final protocol in protocols.value)
        if (!kinds.protocols.any((e) => e.$1 == protocol)) protocol,
    ];
    final hasReality = reality.value || proxies.any((p) => p.security == realitySecurity);
    // how many would run, as the core keeps them (none left: they all run)
    final running = countOfKinds(proxies, protocols.value, profile.keepTopTransports, [
      if (reality.value) realitySecurity,
    ]);
    final empty =
        maxPing.value == 0 && protocols.value.isEmpty && !reality.value && !dropInsecure.value && !hideInvalid.value;

    Future<void> apply() async {
      // read before the dialog closes: its ref can not be used once the dialog is gone, which may
      // come before the first write below ends
      final listNotifier = ref.read(proxiesFilterNotifierProvider.notifier);
      final keepTop = ref.read(keepTopNotifierProvider.notifier);
      Navigator.of(context).pop();
      final security = [if (reality.value) realitySecurity];
      final changed =
          maxPing.value != profile.keepTopMaxPing ||
          !_sameSet(protocols.value, profile.keepTopProtocols.map((e) => e.toLowerCase())) ||
          !_sameSet(security, profile.keepTopSecurity) ||
          dropInsecure.value != (profile.userOverride?.dropInsecure ?? false);
      if (hideInvalid.value != listFilter.hideInvalid) {
        await listNotifier.update(ProxiesFilter(hideInvalid: hideInvalid.value));
      }
      if (changed) {
        await keepTop.setFilter(
          profile,
          maxPing: maxPing.value,
          protocols: protocols.value.toList(),
          security: security,
          dropInsecure: dropInsecure.value,
        );
      }
    }

    final theme = Theme.of(context);
    final title = theme.textTheme.titleSmall;
    Widget section(String label, List<Widget> chips) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Gap(16),
        Text(label, style: title),
        const Gap(8),
        Wrap(spacing: 8, runSpacing: 4, children: chips),
      ],
    );

    return AlertDialog(
      title: Text(t.pages.proxies.filter.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.pages.proxies.filter.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (profile.offersKeepTop(proxies.length) || proxies.length > 1) ...[
              const Gap(8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.format_list_numbered_rounded),
                title: Text(t.dialogs.keepTop.howMany),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(keepTopNotifierProvider.notifier).choose(profile, running);
                },
              ),
            ],
            section(t.pages.proxies.filter.maxPing, [
              ChoiceChip(
                label: Text(t.pages.proxies.filter.any),
                selected: maxPing.value == 0,
                onSelected: (_) => maxPing.value = 0,
              ),
              for (final ping in proxiesFilterPings)
                ChoiceChip(
                  label: Text('≤ $ping'),
                  selected: maxPing.value == ping,
                  onSelected: (_) => maxPing.value = ping,
                ),
            ]),
            section(t.pages.proxies.filter.protocol, [
              ChoiceChip(
                label: Text(t.pages.proxies.filter.any),
                selected: protocols.value.isEmpty,
                onSelected: (_) => protocols.value = {},
              ),
              for (final protocol in offered)
                FilterChip(
                  label: Text(protocolName(protocol), locale: latinName),
                  selected: protocols.value.contains(protocol),
                  onSelected: (on) => protocols.value = on
                      ? {...protocols.value, protocol}
                      : ({...protocols.value}..remove(protocol)),
                ),
              if (hasReality)
                FilterChip(
                  label: const Text('REALITY'),
                  selected: reality.value,
                  onSelected: (on) => reality.value = on,
                ),
            ]),
            section(t.pages.proxies.filter.hide, [
              FilterChip(
                avatar: const Icon(Icons.lock_open_rounded, size: 18),
                // the checkmark drew over the icon; the selected colour already shows the state
                showCheckmark: false,
                label: Text(t.pages.proxies.filter.insecure),
                selected: dropInsecure.value,
                onSelected: (on) => dropInsecure.value = on,
              ),
              FilterChip(
                avatar: const Icon(Icons.error_outline_rounded, size: 18),
                showCheckmark: false,
                label: Text(t.pages.proxies.filter.invalid),
                selected: hideInvalid.value,
                onSelected: (on) => hideInvalid.value = on,
              ),
            ]),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: empty
              ? null
              : () {
                  maxPing.value = 0;
                  protocols.value = {};
                  reality.value = false;
                  dropInsecure.value = false;
                  hideInvalid.value = false;
                },
          child: Text(t.pages.proxies.filter.clear),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: apply, child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}

bool _sameSet(Iterable<String> a, Iterable<String> b) {
  final x = a.toSet();
  final y = b.toSet();
  return x.length == y.length && x.containsAll(y);
}
