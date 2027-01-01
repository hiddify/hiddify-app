import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_widgets.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// Which proxies of a profile run is set in one place, KeepTopDialog: how many, the ping limit, the
// protocols, the regions, the names, and which kinds are left out. The proxies page, the profile
// page and the profile's menu all open it (KeepTopNotifier.choose and edit). Only "invalid" is the
// list's own (ProxiesFilter): those configs never answer, and keep top rests them already.

/// The ping limits there are to offer, in milliseconds.
const _pingSteps = [50, 75, 100, 150, 200, 300, 500, 750, 1000, 1500, 2000, 3000, 5000];

/// The ping limits offered when the ping of the proxy in use is [current] milliseconds: the first
/// step it fits in, with two tighter and two looser ones. Without a ping, a spread of them. [chosen],
/// the limit set now (0 for none), is always among them.
List<int> pingLimits(int? current, {int chosen = 0}) {
  final Iterable<int> offered;
  if (current == null) {
    offered = const [100, 200, 300, 500, 1000];
  } else {
    final fits = _pingSteps.indexWhere((step) => step >= current);
    final start = ((fits < 0 ? _pingSteps.length : fits) - 2).clamp(0, _pingSteps.length - 5);
    offered = _pingSteps.skip(start).take(5);
  }
  return {...offered, if (chosen > 0) chosen}.toList()..sort();
}

/// The ping limit [ping] in a line of text, read left to right in a right-to-left one too.
String pingLimitText(int ping) => '\u2066≤ $ping ms\u2069';

/// How many ports the dialog shows at first, and how many each "Show more" adds: a big subscription has
/// servers on hundreds.
const _portsShown = 6;
const _portsMore = 24;

/// The ports kept, in a line of text: "Port 443, 8443".
String portsText(Translations t, List<int> ports) => '${t.dialogs.proxyInfo.port} \u2066${ports.join(', ')}\u2069';

/// The name patterns of a filter field: one a line, without blank lines.
List<String> filterPatterns(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
];

/// In the proxy list's action bar: the one filter icon, lit while the profile runs only some of its
/// proxies, by the filter or by keep top, or the list hides some.
class ProxiesFilterAction extends ConsumerWidget {
  const ProxiesFilterAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final shownFilter = ref.watch(shownFilterProvider);
    if (shownFilter == null) return const SizedBox.shrink();
    final (:profile, :hop) = shownFilter;
    final all = ref.watch(profileProxyListProvider(profile.id)).value ?? const <ProfileProxy>[];
    final keepTop = profile.keepTop;
    final total = countOfKinds(
      all,
      profile.keepTopProtocols,
      profile.keepTopTransports,
      profile.keepTopSecurity,
      profile.keepTopPorts,
    );
    final filtered =
        profile.filters ||
        keepTop == keepTopAnswering ||
        (keepTop > 0 && total > keepTop) ||
        ref.watch(proxiesFilterNotifierProvider).active;
    return IconButton(
      tooltip: t.pages.proxies.filter.title,
      isSelected: filtered,
      icon: const Icon(Icons.filter_alt_outlined),
      selectedIcon: const Icon(Icons.filter_alt_rounded),
      onPressed: () => ref.read(keepTopNotifierProvider.notifier).choose(profile, hop: hop),
    );
  }
}

/// Values to run only, or to leave out, of one kind (protocols, regions).
typedef _Rule = ({bool only, Set<String> values});

/// The rule of a kind the profile keeps in up to three lists: [top] and [kept] both say "only
/// these", and [dropped] leaves some out.
_Rule _ruleOf(List<String>? top, List<String>? kept, List<String>? dropped, String Function(String) normal) {
  Set<String> set(List<String>? values) => {for (final v in values ?? const <String>[]) normal(v)};
  final (a, b, out) = (set(top), set(kept), set(dropped));
  final both = a.isEmpty || b.isEmpty ? {...a, ...b} : a.intersection(b);
  final only = both.isEmpty ? a : both;
  return only.isEmpty && out.isNotEmpty ? (only: false, values: out) : (only: true, values: only.difference(out));
}

bool _sameRule(_Rule a, _Rule b) => setEquals(a.values, b.values) && (a.values.isEmpty || a.only == b.only);

/// Null for an empty list, as an override says "any".
List<T>? _orNull<T>(Iterable<T> values) => values.isEmpty ? null : values.toList();

/// Which of [profile]'s [proxies] run, all of it in one dialog: how many, the ping limit (offered
/// around [currentPing], the ping of the proxy in use), the protocols, transports, security and ports, the regions
/// ([regions]: the profile's, with how many proxies each has), the names, and leaving out insecure,
/// duplicate and invalid ones. Pops the profile's override with the choices, for the caller to
/// save in one change; null when dismissed. What the user did not touch stays as it was: a count
/// from the subscription is not made the user's own. With [hop], it is the filter for the proxies the
/// hop takes from [profile] (ProfileEntity.asHop), and says so.
class KeepTopDialog extends HookConsumerWidget {
  const KeepTopDialog({
    super.key,
    required this.profile,
    required this.proxies,
    this.regions = const [],
    this.currentPing,
    this.hop,
  });

  final ProfileEntity profile;
  final List<ProfileProxy> proxies;
  final List<(String, int)> regions;
  final int? currentPing;
  final ChainType? hop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.proxies.filter;
    final keepText = t.dialogs.keepTop;
    final names = t.pages.profileDetails.filter;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final o = profile.userOverride ?? const UserOverride();
    final total = proxies.length;

    final savedProtocols = _ruleOf(o.keepTopProtocols, o.keepProtocols, o.dropProtocols, (v) => v.toLowerCase());
    final savedRegions = _ruleOf(o.keepTopCountries, o.keepCountries, o.dropCountries, (v) => v.toUpperCase());
    final listFilter = ref.watch(proxiesFilterNotifierProvider);

    final keep = useState(profile.keepTop);
    final most = useState(profile.keepTopMax);
    final tags = useState(profile.keepTags);
    final maxPing = useState(profile.keepTopMaxPing);
    final protocols = useState(savedProtocols);
    final transports = useState({...profile.keepTopTransports});
    final securities = useState({...profile.keepTopSecurity});
    final ports = useState({...profile.keepTopPorts});
    final portsShown = useState(_portsShown);
    final region = useState(savedRegions);
    final sameCountry = useState(profile.keepTopSameCountry);
    final dropInsecure = useState(o.dropInsecure ?? false);
    final dropDuplicates = useState(o.dropDuplicates ?? false);
    final hideInvalid = useState(listFilter.hideInvalid);
    final quick = useState(o.keepTopQuick ?? true);
    final firstFound = useState(o.keepTopFirstFound ?? false);
    final keepNames = useTextEditingController(text: (o.keepNames ?? const []).join('\n'));
    final dropNames = useTextEditingController(text: (o.dropNames ?? const []).join('\n'));
    useListenable(Listenable.merge([keepNames, dropNames]));

    // the limits stay in place while the dialog is open, whatever the ping does meanwhile
    final limits = useMemoized(() => pingLimits(currentPing, chosen: profile.keepTopMaxPing));
    final kinds = useMemoized(() => kindsOf(proxies), [proxies]);
    final offered = {
      for (final security in offeredSecurities)
        if (kinds.securities.any((e) => e.$1 == security)) security,
      ...profile.keepTopSecurity,
      ...securities.value,
    };
    // the ports of the most proxies first; the ones chosen stay in sight, even when the profile has none on them now
    final shownPorts = {
      for (final (port, _) in kinds.ports.take(portsShown.value)) port,
      ...profile.keepTopPorts,
      ...ports.value,
    };
    final morePorts = kinds.ports.where((e) => !shownPorts.contains(e.$1)).length;

    // a big profile has thousands: counted again only when a kind is ticked
    final kindCounts = useMemoized(
      () => countKinds(
        proxies,
        protocols: protocols.value.values,
        only: protocols.value.only,
        transports: transports.value,
        securities: securities.value,
        ports: ports.value,
      ),
      [proxies, protocols.value, transports.value, securities.value, ports.value],
    );

    // a count of as many proxies as there are, or more, runs them all
    final n = keep.value > 0 && total > 0 && keep.value >= total ? -1 : keep.value;
    final byHand = tags.value.isNotEmpty;
    // "Working" goes with a number, or alone: the first so many that work, or all that do
    final working = !byHand && n == keepTopAnswering;
    final limited = working && most.value > 0;
    // no more than this many run; 0 or less for no such number
    final cap = limited ? most.value : n;
    // as many as there are is a number only beside "Working": without it, that is all of them
    final counts = {
      ...keepCounts.where((c) => total == 0 || c < total || (working && c == total)),
      if (cap > 0) cap,
    }.toList()..sort();

    // what the choice does, in a line; with no more proxies than the limit, every working one runs
    final keepHint = byHand || n == -1
        ? null
        : !working
        ? keepText.keeping(keep: n)
        : limited && most.value < kindCounts.kept
        ? keepText.keepingFirst(n: most.value)
        : keepText.keepingAnswering;

    final clear =
        maxPing.value == 0 &&
        protocols.value.values.isEmpty &&
        transports.value.isEmpty &&
        securities.value.isEmpty &&
        ports.value.isEmpty &&
        region.value.values.isEmpty &&
        !sameCountry.value &&
        !dropInsecure.value &&
        !dropDuplicates.value &&
        !hideInvalid.value &&
        keepNames.text.trim().isEmpty &&
        dropNames.text.trim().isEmpty;

    void setKeep(int value, {int limit = 0}) {
      keep.value = value;
      most.value = limit;
      tags.value = const [];
    }

    // beside "Working" a number is its limit, and a second tap takes it away
    void tapCount(int count) =>
        working ? setKeep(keepTopAnswering, limit: count == most.value ? 0 : count) : setKeep(count);

    void tapWorking() => working
        ? setKeep(limited ? most.value : -1)
        : setKeep(keepTopAnswering, limit: byHand ? 0 : max(n, 0));

    Future<void> pickByHand() async {
      final chosen = await ref
          .read(dialogNotifierProvider.notifier)
          .showKeepTags(
            profile: profile.copyWith(userOverride: o.copyWith(keepTags: tags.value)),
            proxies: proxies,
            hop: hop,
          );
      if (chosen != null && chosen.isNotEmpty && context.mounted) tags.value = chosen;
    }

    void apply() {
      var edited = o;
      if (keep.value != profile.keepTop) edited = edited.copyWith(keepTop: keep.value);
      if (!listEquals(tags.value, profile.keepTags)) {
        // chosen by count again: that count is the user's own now, even the one it was before
        edited = edited.copyWith(
          keepTags: _orNull(tags.value),
          keepTop: tags.value.isEmpty ? keep.value : edited.keepTop,
        );
      }
      final limit = keep.value == keepTopAnswering ? most.value : 0;
      if (limit != profile.keepTopMax) edited = edited.copyWith(keepTopMax: limit > 0 ? limit : null);
      if (maxPing.value != profile.keepTopMaxPing) {
        edited = edited.copyWith(keepTopMaxPing: maxPing.value > 0 ? maxPing.value : null);
      }
      if (protocols.value case (:final only, :final values) when !_sameRule(protocols.value, savedProtocols)) {
        edited = edited.copyWith(
          keepTopProtocols: only ? _orNull(values) : null,
          keepProtocols: null,
          dropProtocols: only ? null : _orNull(values),
        );
      }
      if (!setEquals(transports.value, profile.keepTopTransports.toSet())) {
        edited = edited.copyWith(keepTopTransports: _orNull(transports.value));
      }
      if (!setEquals(securities.value, profile.keepTopSecurity.toSet())) {
        edited = edited.copyWith(keepTopSecurity: _orNull(securities.value));
      }
      if (!setEquals(ports.value, profile.keepTopPorts.toSet())) {
        edited = edited.copyWith(keepTopPorts: _orNull(ports.value.toList()..sort()));
      }
      if (region.value case (:final only, :final values) when !_sameRule(region.value, savedRegions)) {
        edited = edited.copyWith(
          keepTopCountries: only ? _orNull(values) : null,
          keepCountries: null,
          dropCountries: only ? null : _orNull(values),
        );
      }
      if (sameCountry.value != profile.keepTopSameCountry) {
        edited = edited.copyWith(keepTopSameCountry: sameCountry.value ? true : null);
      }
      if (dropInsecure.value != (o.dropInsecure ?? false)) {
        edited = edited.copyWith(dropInsecure: dropInsecure.value ? true : null);
      }
      if (dropDuplicates.value != (o.dropDuplicates ?? false)) {
        edited = edited.copyWith(dropDuplicates: dropDuplicates.value ? true : null);
      }
      if (quick.value != (o.keepTopQuick ?? true)) edited = edited.copyWith(keepTopQuick: quick.value);
      if (firstFound.value != (o.keepTopFirstFound ?? false)) {
        edited = edited.copyWith(keepTopFirstFound: firstFound.value);
      }
      final keepPatterns = filterPatterns(keepNames.text);
      if (!listEquals(keepPatterns, o.keepNames ?? const [])) {
        edited = edited.copyWith(keepNames: _orNull(keepPatterns));
      }
      final dropPatterns = filterPatterns(dropNames.text);
      if (!listEquals(dropPatterns, o.dropNames ?? const [])) {
        edited = edited.copyWith(dropNames: _orNull(dropPatterns));
      }
      if (hideInvalid.value != listFilter.hideInvalid) {
        ref.read(proxiesFilterNotifierProvider.notifier).update(ProxiesFilter(hideInvalid: hideInvalid.value));
      }
      Navigator.of(context).pop(edited);
    }

    // a card for each kind of choice; its icon lights up once something is chosen in it
    Widget section(
      IconData icon,
      String label,
      List<Widget> chips, {
      bool active = false,
      double spacing = 8,
      Widget? trailing,
      String? hint,
    }) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(color: s.surface.withValues(alpha: .6), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: active ? s.primary : s.onSurfaceVariant),
                    duration: const Duration(milliseconds: 200),
                    builder: (context, color, _) => Icon(icon, size: 18, color: color),
                  ),
                  const Gap(8),
                  Flexible(child: Text(label, style: theme.textTheme.titleSmall)),
                ],
              ),
              ?trailing,
            ],
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
            ),
          const Gap(10),
          // more ports, or a mode that comes with a choice, unfold instead of jumping
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: Wrap(
              spacing: spacing,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: chips,
            ),
          ),
        ],
      ),
    );
    // nothing chosen is the quiet state: only a real choice takes the accent
    Widget any(bool selected, VoidCallback onSelected) => ChoiceChip(
      label: Text(text.any),
      selected: selected,
      showCheckmark: false,
      selectedColor: s.secondaryContainer,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: selected ? s.onSecondaryContainer : s.onSurface,
      ),
      onSelected: (_) => onSelected(),
    );
    // a kind, with how many proxies it brings beside what the other sections keep
    Widget kindLabel(String name, int? count) => Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        Text(name, locale: latinName),
        const Gap(6),
        Builder(
          // quieter than the name, on the accent of a chosen chip too
          builder: (context) => Text(
            '${count ?? 0}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: DefaultTextStyle.of(context).style.color?.withValues(alpha: .7),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
    // whether the ticked ones run alone or are left out: asked once some are ticked
    Widget? mode(ValueNotifier<_Rule> rule) => rule.value.values.isEmpty
        ? null
        : SegmentedButton<bool>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity(horizontal: -3, vertical: -3),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            segments: [
              ButtonSegment(value: true, label: Text(names.onlyThese)),
              ButtonSegment(value: false, label: Text(names.removeThese)),
            ],
            selected: {rule.value.only},
            onSelectionChanged: (only) => rule.value = (only: only.first, values: rule.value.values),
          );
    // what the chosen mode does to the ones that are not ticked
    String? modeHint(ValueNotifier<_Rule> rule) => rule.value.values.isEmpty
        ? null
        : rule.value.only
        ? names.onlyTheseHint
        : names.removeTheseHint;
    Widget leaveOut(IconData icon, String label, ValueNotifier<bool> value) => FilterChip(
      avatar: Icon(icon, size: 18, color: value.value ? s.onPrimary : s.onSurfaceVariant),
      // the checkmark drew over the icon; the selected colour already shows the state
      showCheckmark: false,
      label: Text(label),
      selected: value.value,
      onSelected: (on) => value.value = on,
    );
    Widget namesField(String label, TextEditingController controller) => Padding(
      padding: const EdgeInsets.only(top: 12),
      // one pattern a line: the field takes new lines, and a pattern may hold a comma
      child: TextField(
        controller: controller,
        minLines: 1,
        maxLines: 4,
        keyboardType: TextInputType.multiline,
        autocorrect: false,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          hintText: names.namesHint,
          hintStyle: theme.textTheme.bodySmall,
        ),
      ),
    );

    final dialog = AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      title: Row(
        children: [
          Expanded(child: Text(text.title)),
          if (total > 0) KeepTopCountPill(
              running: byHand ? tags.value.length : (cap > 0 ? min(cap, kindCounts.kept) : kindCounts.kept),
              total: total,
            ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hop case final hop?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    text.hopNote(hop: hop.present(t), profile: profile.name),
                    style: theme.textTheme.bodyMedium?.copyWith(color: s.primary),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(text.subtitle, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
              ),
              section(Icons.bolt_rounded, keepText.howMany, [
                for (final c in counts)
                  KeepTopCountBubble(n: c, chosen: !byHand && c == cap, onTap: () => tapCount(c)),
                // the checkmark tells it goes with a number, unlike "All"
                FilterChip(label: Text(keepText.answering), selected: working, onSelected: (_) => tapWorking()),
                ChoiceChip(
                  label: Text(keepText.everyOne),
                  selected: !byHand && n == -1,
                  showCheckmark: false,
                  onSelected: (_) => setKeep(-1),
                ),
                if (proxies.isNotEmpty)
                  FilterChip(
                    avatar: Icon(Icons.checklist_rounded, size: 18, color: byHand ? s.onPrimary : s.onSurfaceVariant),
                    showCheckmark: false,
                    label: Text(
                      byHand ? '${t.pages.proxies.keepTop.modeChosen} (${tags.value.length})' : keepText.pickByHand,
                    ),
                    selected: byHand,
                    onSelected: (_) => pickByHand(),
                  ),
              ], active: byHand || n != -1, spacing: 6, hint: keepHint),
              // the ones picked by hand run whatever their ping and kind: the core does not look at these
              if (!byHand) ...[
                section(
                  Icons.speed_rounded,
                  text.maxPing,
                  [
                    any(maxPing.value == 0, () => maxPing.value = 0),
                    for (final ping in limits)
                      ChoiceChip(
                        // the sign and the number in this order in every language
                        label: Text('≤ $ping', textDirection: TextDirection.ltr),
                        selected: maxPing.value == ping,
                        showCheckmark: false,
                        onSelected: (_) => maxPing.value = ping,
                      ),
                  ],
                  active: maxPing.value != 0,
                  trailing: currentPing == null
                      ? null
                      : Text(
                          text.currentPing(ping: currentPing!),
                          style: theme.textTheme.bodySmall?.copyWith(color: s.primary),
                        ),
                ),
                section(Icons.lan_outlined, text.protocol, [
                  any(protocols.value.values.isEmpty, () => protocols.value = (only: true, values: const {})),
                  // a protocol chosen stays offered even when the profile has none of it now
                  for (final protocol in {for (final (p, _) in kinds.protocols) p, ...protocols.value.values})
                    FilterChip(
                      label: kindLabel(protocolName(protocol), kindCounts.protocols[protocol.toLowerCase()]),
                      selected: protocols.value.values.contains(protocol),
                      showCheckmark: false,
                      onSelected: (on) =>
                          protocols.value = (only: protocols.value.only, values: _flip(protocols.value.values, protocol)),
                    ),
                ], active: protocols.value.values.isNotEmpty, trailing: mode(protocols), hint: modeHint(protocols)),
                if (kinds.transports.length > 1 || transports.value.isNotEmpty)
                  section(Icons.swap_horiz_rounded, keepText.transports, [
                    any(transports.value.isEmpty, () => transports.value = const {}),
                    for (final transport in {for (final (v, _) in kinds.transports) v, ...transports.value})
                      FilterChip(
                        label: kindLabel(transportName(transport), kindCounts.transports[transport]),
                        selected: transports.value.contains(transport),
                        showCheckmark: false,
                        onSelected: (_) => transports.value = _flip(transports.value, transport),
                      ),
                  ], active: transports.value.isNotEmpty),
                if (offered.isNotEmpty)
                  section(Icons.shield_outlined, t.pages.configEditor.security, [
                    any(securities.value.isEmpty, () => securities.value = const {}),
                    for (final security in offered)
                      FilterChip(
                        label: kindLabel(security.toUpperCase(), kindCounts.securities[security]),
                        selected: securities.value.contains(security),
                        showCheckmark: false,
                        onSelected: (_) => securities.value = _flip(securities.value, security),
                      ),
                  ], active: securities.value.isNotEmpty),
                if (shownPorts.length > 1 || ports.value.isNotEmpty)
                  section(Icons.settings_ethernet_rounded, t.dialogs.proxyInfo.port, [
                    any(ports.value.isEmpty, () => ports.value = const {}),
                    for (final port in shownPorts)
                      FilterChip(
                        label: kindLabel('$port', kindCounts.ports[port]),
                        selected: ports.value.contains(port),
                        showCheckmark: false,
                        onSelected: (_) => ports.value = _flip(ports.value, port),
                      ),
                    if (morePorts > 0)
                      ActionChip(
                        tooltip: t.common.showMore,
                        label: Text('+$morePorts', textDirection: TextDirection.ltr),
                        labelStyle: theme.textTheme.labelLarge?.copyWith(color: s.primary),
                        backgroundColor: Colors.transparent,
                        side: BorderSide(color: s.outlineVariant),
                        onPressed: () => portsShown.value += _portsMore,
                      )
                    else if (portsShown.value > _portsShown)
                      ActionChip(
                        tooltip: t.common.showLess,
                        label: Icon(Icons.expand_less_rounded, size: 18, color: s.primary),
                        backgroundColor: Colors.transparent,
                        side: BorderSide(color: s.outlineVariant),
                        onPressed: () => portsShown.value = _portsShown,
                      ),
                  ], active: ports.value.isNotEmpty),
                section(Icons.public_rounded, keepText.region, [
                  any(region.value.values.isEmpty, () => region.value = (only: true, values: const {})),
                  KeepTopCountryPill(
                    available: regions,
                    chosen: region.value.values,
                    onChanged: (values) => region.value = (only: region.value.only, values: values),
                  ),
                  FilterChip(
                    avatar: Icon(
                      Icons.where_to_vote_rounded,
                      size: 18,
                      color: sameCountry.value ? s.onPrimary : s.onSurfaceVariant,
                    ),
                    showCheckmark: false,
                    label: Text(keepText.sameCountry),
                    selected: sameCountry.value,
                    onSelected: (on) => sameCountry.value = on,
                  ),
                ], active: region.value.values.isNotEmpty || sameCountry.value, trailing: mode(region), hint: modeHint(region)),
                if (sameCountry.value)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: Text(
                      keepText.sameCountryHint,
                      style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
                    ),
                  ),
              ],
              section(Icons.visibility_off_outlined, text.hide, [
                leaveOut(Icons.lock_open_rounded, text.insecure, dropInsecure),
                leaveOut(Icons.copy_all_rounded, t.pages.configEditor.cleanUp.duplicates, dropDuplicates),
                leaveOut(Icons.error_outline_rounded, text.invalid, hideInvalid),
              ], active: dropInsecure.value || dropDuplicates.value || hideInvalid.value),
              const Gap(12),
              Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  title: Text(text.more, style: theme.textTheme.titleSmall),
                  // names already set are not to be missed
                  initiallyExpanded: (o.keepNames ?? const []).isNotEmpty || (o.dropNames ?? const []).isNotEmpty,
                  children: [
                    namesField(names.keepNames, keepNames),
                    namesField(names.dropNames, dropNames),
                    // how the fastest are picked; nothing is picked when all of them run
                    if (!byHand && n != -1) ...[
                      const Gap(12),
                      KeepTopPickSwitch(
                        icon: Icons.speed_rounded,
                        title: keepText.quick,
                        hint: keepText.quickHint,
                        points: [
                          (Icons.history_rounded, keepText.quickFirst),
                          (Icons.flag_rounded, keepText.quickStop),
                          (Icons.fiber_new_rounded, keepText.quickNew),
                        ],
                        value: quick.value,
                        onChanged: (value) => quick.value = value,
                      ),
                    ],
                    // ending at the first ones that answer needs a number of them
                    if (!byHand && n > 0) ...[
                      const Gap(8),
                      KeepTopPickSwitch(
                        icon: Icons.bolt_rounded,
                        title: keepText.firstFound,
                        hint: keepText.firstFoundHint(keep: n, found: _found(n, total)),
                        points: [
                          (Icons.check_circle_rounded, keepText.firstFoundStop(keep: n, found: _found(n, total))),
                          (Icons.savings_rounded, keepText.firstFoundSaves),
                          (Icons.update_rounded, keepText.firstFoundLater),
                        ],
                        value: firstFound.value,
                        onChanged: (value) => firstFound.value = value,
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(names.noneLeft, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: clear
              ? null
              : () {
                  maxPing.value = 0;
                  protocols.value = (only: true, values: const {});
                  transports.value = const {};
                  securities.value = const {};
                  ports.value = const {};
                  region.value = (only: true, values: const {});
                  sameCountry.value = false;
                  dropInsecure.value = false;
                  dropDuplicates.value = false;
                  hideInvalid.value = false;
                  keepNames.clear();
                  dropNames.clear();
                },
          child: Text(text.clear),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: apply, child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
    // soft pills; a chosen one is filled with the accent, as the count bubbles are
    return ChipTheme(
      data: theme.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: s.surfaceContainerHighest,
        selectedColor: s.primary,
        secondarySelectedColor: s.primary,
        labelStyle: theme.textTheme.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected) ? s.onPrimary : s.onSurface,
          ),
        ),
        checkmarkColor: s.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
      child: dialog,
    );
  }
}

Set<T> _flip<T>(Set<T> set, T value) =>
    set.contains(value) ? ({...set}..remove(value)) : {...set, value};

int _found(int keep, int total) {
  final found = firstFoundCount(keep);
  return total > 0 && found > total ? total : found;
}

/// That only the working proxies of [profile] run, and how many at most.
String workingModeText(Translations t, ProfileEntity profile) {
  final text = t.pages.proxies.keepTop;
  return profile.keepTop == keepTopAnswering && profile.keepTopMax > 0
      ? text.modeWorkingMax(n: profile.keepTopMax)
      : text.modeWorking;
}

/// What a profile's keep top and filter say, in a line: "Top 5 · ≤ 300 ms · VLESS · 🇩🇪".
String keepTopSummary(Translations t, ProfileEntity profile) {
  final o = profile.userOverride ?? const UserOverride();
  final text = t.pages.proxies.keepTop;
  final protocols = _ruleOf(o.keepTopProtocols, o.keepProtocols, o.dropProtocols, (v) => v.toLowerCase());
  final regions = _ruleOf(o.keepTopCountries, o.keepCountries, o.dropCountries, (v) => v.toUpperCase());
  String rule(_Rule rule, String Function(String) name, String separator) =>
      '${rule.only ? '' : '− '}${rule.values.map(name).join(separator)}';
  final byHand = profile.keepTags.isNotEmpty;
  return [
    if (byHand)
      '${text.modeChosen} (${profile.keepTags.length})'
    else
      switch (profile.keepTop) {
        keepTopAnswering => workingModeText(t, profile),
        < 0 => t.dialogs.keepTop.everyOne,
        final n => text.modeTop(keep: n),
      },
    if (!byHand) ...[
      if (profile.keepTopMaxPing > 0) pingLimitText(profile.keepTopMaxPing),
      if (protocols.values.isNotEmpty) rule(protocols, protocolName, ', '),
      if (profile.keepTopTransports.isNotEmpty) profile.keepTopTransports.map(transportName).join(', '),
      if (profile.keepTopSecurity.isNotEmpty) profile.keepTopSecurity.map((e) => e.toUpperCase()).join(', '),
      if (profile.keepTopPorts.isNotEmpty) portsText(t, profile.keepTopPorts),
      if (regions.values.isNotEmpty) rule(regions, flagOf, ' '),
      if (profile.keepTopSameCountry) t.dialogs.keepTop.sameCountry,
    ],
    if (o.dropInsecure ?? false) '− ${t.pages.proxies.filter.insecure}',
    if (o.dropDuplicates ?? false) '− ${t.pages.configEditor.cleanUp.duplicates}',
    for (final name in o.keepNames ?? const <String>[]) '“$name”',
    for (final name in o.dropNames ?? const <String>[]) '− “$name”',
  ].join(' · ');
}
