import 'dart:async';
import 'dart:math';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/keep_top/country_names.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_dialog.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Under the proxies in use: the fold that shows, or hides, the [count] proxies keep top left at
/// rest. They stay in the profile; a tap on one selects it, which loads it and tests it.
class RestingProxiesHeader extends ConsumerWidget {
  const RestingProxiesHeader({super.key, required this.count, required this.shown, required this.onToggle});

  final int count;
  final bool shown;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final text = t.pages.proxies.keepTop;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: onToggle,
            icon: Icon(shown ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20),
            label: Text(shown ? text.restingHide : text.restingShow(n: count)),
          ),
          if (shown)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, bottom: 4),
              child: Text(
                text.restingHint,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

/// At the end of the proxies in use, of a big profile: how many of its proxies run, as one big
/// figure over a bar, the facts about them as chips, and the button that changes how many run.
/// The button and the chips all open [KeepTopDialog], where all of it is set together.
/// [listed] is how many proxies are in use now (the ones keep top left at rest are not),
/// [picking] whether the core still looks for the fastest. With regions chosen, a line says when
/// proxies of other regions answered faster, and offers to keep any region.
class KeepTopFooter extends HookConsumerWidget {
  const KeepTopFooter({super.key, required this.listed, required this.picking, this.proxies = const []});

  final int listed;
  final bool picking;

  /// The profile's proxies as the core lists them, the paused ones too: they tell when proxies of
  /// other regions are faster.
  final List<OutboundInfo> proxies;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final busy = useState(false);
    // "test again": each proxy asked for, with the time of its test then; it is done once that
    // time changed. One that never answers stops being waited for after _retestWait
    final retest = useState(const <String, int>{});
    useEffect(() {
      if (retest.value.isEmpty) return null;
      final timer = Timer(_retestWait, () => retest.value = const {});
      return timer.cancel;
    }, [retest.value]);
    final shownFilter = ref.watch(shownFilterProvider);
    if (shownFilter == null) return const SizedBox.shrink();
    final (:profile, :hop) = shownFilter;
    final all = ref.watch(profileProxyListProvider(profile.id)).value ?? const <ProfileProxy>[];
    final protocols = profile.keepTopProtocols;
    final transports = profile.keepTopTransports;
    // the proxies the user chose run, and only them; the core runs them all when none is left
    final chosen = profile.keepTags.isNotEmpty && listed < all.length;
    // of the kinds kept, only those are the profile's to run: the core drops
    // the others from the config (none of them left, it keeps them all)
    final total = chosen ? all.length : countOfKinds(all, protocols, transports, profile.keepTopSecurity, profile.keepTopPorts);
    final keepTop = profile.keepTop;
    final regions = profile.userOverride?.keepTopCountries ?? const <String>[];
    // every one that answers, of the regions when there are: the count is known after the test
    final answering =
        keepTop == keepTopAnswering ||
        (keepTop <= 0 && (regions.isNotEmpty || profile.keepTopSameCountry || profile.keepTopMaxPing > 0));
    final keeping =
        chosen ||
        answering ||
        profile.keepsKinds ||
        profile.keepTopSameCountry ||
        profile.keepTopMaxPing > 0 ||
        (keepTop > 0 && total > keepTop);
    if (!keeping && !profile.offersKeepTop(total)) return const SizedBox.shrink();

    Future<void> apply(Future<void> Function(KeepTopNotifier notifier) change) async {
      busy.value = true;
      try {
        await change(ref.read(keepTopNotifierProvider.notifier));
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    void choose() => apply((notifier) => notifier.choose(profile, hop: hop));

    // the core goes through them a few at a time, and says while it does
    final picking = keeping && !chosen && this.picking;
    final running = keeping && !picking ? listed : total;
    final paused = max(0, total - running);
    // a count was asked for: the bar shows it behind the ones that run
    final wanted = !chosen && keepTop > 0 ? min(keepTop, total) : 0;
    // fewer than asked for: no more of them answer, of the regions when there are
    final fewer = !picking && wanted > listed;
    final text = t.pages.proxies.keepTop;
    final warn = theme.brightness == Brightness.dark ? const Color(0xFFFFB74D) : const Color(0xFFB45309);

    final enabled = !busy.value;
    final onTap = enabled ? choose : null;
    // which ones run
    final mode = chosen
        ? _Fact(icon: Icons.checklist_rounded, label: text.modeChosen, onTap: onTap)
        : fewer
        ? _Fact(
            icon: Icons.error_outline_rounded,
            label: text.onlyAnswer(keep: wanted, n: listed),
            color: warn,
            onTap: onTap,
          )
        : wanted > 0 && keeping
        ? _Fact(icon: Icons.bolt_rounded, label: text.modeTop(keep: wanted), onTap: onTap)
        : answering
        ? _Fact(icon: Icons.check_circle_outline_rounded, label: workingModeText(t, profile), onTap: onTap)
        : _Fact(icon: Icons.all_inclusive_rounded, label: t.dialogs.keepTop.everyOne, onTap: onTap);
    // the regions keep the slower ones: proxies elsewhere answered faster
    final faster = chosen || picking ? 0 : fasterOutsideRegions(proxies, regions);
    // what the test found so far: how many answer, how many do not
    final tested = testedCounts(proxies);
    // the big figure: while testing, how many are left to test; then how many run
    final shown = picking ? max(0, total - tested.working - tested.failing) : running;
    final good = theme.brightness == Brightness.dark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
    // a full test of every proxy, the ones at rest too, which the core loads a few at a time for
    // it: not the quick one of the pick, which stops at the ones slower the last time. One at rest
    // that answers faster than the slowest one running, or while there is room, takes its place
    final times = {for (final p in proxies) p.tag: p.urlTestTime.seconds.toInt()};
    final retesting = retest.value.entries.where((e) => times[e.key] == e.value).length;
    Future<void> testAgain() async {
      final tags = [
        for (final p in proxies)
          if (!p.isGroup) p.tag,
      ];
      if (tags.isEmpty) return;
      retest.value = {for (final tag in tags) tag: times[tag]!};
      // a test the core did not take has no result to wait for; the notifier told the user why
      final started = await ref.read(proxiesOverviewNotifierProvider.notifier).urlTestProxies(tags);
      if (!started && context.mounted) retest.value = const {};
    }

    // each fact on a chip of its own: which ones run, where they are, how fast and of which kinds. Any
    // of them opens the one dialog that sets them all
    final facts = [
      mode,
      if (!chosen) ...[
        if (regions.isNotEmpty)
          _Fact(icon: Icons.public_rounded, label: _firstOf(regions.map(flagOf).toList(), 4, ' '), onTap: onTap),
        if (profile.keepTopSameCountry)
          _Fact(icon: Icons.where_to_vote_rounded, label: t.dialogs.keepTop.sameCountry, onTap: onTap),
        if (profile.keepTopMaxPing > 0)
          _Fact(icon: Icons.speed_rounded, label: pingLimitText(profile.keepTopMaxPing), onTap: onTap),
        if (profile.keepsKinds)
          _Fact(
            icon: Icons.lan_outlined,
            label: _firstOf([
              ...protocols.map(protocolName),
              ...transports.map(transportName),
              ...profile.keepTopSecurity.map((e) => e.toUpperCase()),
              if (profile.keepTopPorts.isNotEmpty) portsText(t, profile.keepTopPorts),
            ], 2, ' · '),
            onTap: onTap,
          ),
      ],
    ];

    const figures = [FontFeature.tabularFigures()];
    final figure = Directionality(
      // the count reads the same way in every language
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: shown.toDouble()),
            // while the test runs the count changes every second: it snaps, since a tween would
            // keep the page drawing frames half of the time
            duration: picking ? Duration.zero : const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              '${value.round()}',
              style: theme.textTheme.displaySmall?.copyWith(
                color: s.primary,
                fontWeight: FontWeight.w800,
                height: 1,
                letterSpacing: -1,
                fontFeatures: figures,
              ),
            ),
          ),
          if (shown < total) ...[
            const Gap(6),
            Text(
              '/ $total',
              style: theme.textTheme.titleMedium?.copyWith(color: s.onSurfaceVariant, fontFeatures: figures),
            ),
          ],
          const Gap(8),
          Flexible(
            child: Text(
              picking ? text.untested : text.running,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: Directionality.of(context),
              style: theme.textTheme.titleMedium?.copyWith(color: s.onSurface, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 640),
        margin: const EdgeInsets.fromLTRB(12, 16, 12, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [Color.alphaBlend(s.primary.withValues(alpha: .12), s.surfaceContainerLow), s.surfaceContainerLow],
          ),
          border: Border.all(color: s.primary.withValues(alpha: .16)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  // the tally has its line under the figure at every width: beside it, it crowded the button
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      figure,
                      if (picking || tested.working + tested.failing > 0) ...[
                        const Gap(8),
                        _TestTally(working: tested.working, failing: tested.failing, good: good),
                      ],
                    ],
                  ),
                ),
                const Gap(12),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(visualDensity: VisualDensity.comfortable),
                  onPressed: busy.value ? null : choose,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(keeping ? text.change : t.dialogs.keepTop.howMany),
                ),
              ],
            ),
            const Gap(14),
            _RunBar(
              running: running,
              wanted: picking ? 0 : wanted,
              total: total,
              // a pick shows how far it got, from nothing: the bar that slides to and fro is for a
              // change the user just asked for, which is over in a moment
              busy: busy.value,
              tested: picking ? (working: tested.working, failing: tested.failing, good: good) : null,
            ),
            const Gap(12),
            Wrap(spacing: 8, runSpacing: 8, children: facts),
            if (faster > 0) ...[
              const Gap(12),
              _FasterElsewhere(n: faster, onAnyRegion: enabled ? () => apply((notifier) => notifier.anyRegion(profile, hop: hop)) : null),
            ],
            if (paused > 0 && !picking) ...[
              const Gap(12),
              _RestingNote(paused: paused, testing: retesting, onRetest: enabled ? testAgain : null),
            ],
            if (!keeping) ...[
              const Gap(10),
              Text(
                text.bigBody(keep: keepTopDefault),
                style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ).animate().fadeIn(duration: 350.ms).slideY(begin: .06, duration: 350.ms, curve: Curves.easeOutCubic),
    );
  }
}

/// In the keep top card, with regions chosen: [n] proxies of other regions answered faster than
/// the ones running, and a button that keeps the fastest of any region ([onAnyRegion]).
class _FasterElsewhere extends ConsumerWidget {
  const _FasterElsewhere({required this.n, required this.onAnyRegion});

  final int n;
  final VoidCallback? onAnyRegion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.proxies.keepTop;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: s.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: s.primary.withValues(alpha: .2)),
      ),
      child: Row(
        children: [
          Icon(Icons.bolt_rounded, size: 20, color: s.primary),
          const Gap(8),
          Expanded(
            child: Text(text.fasterElsewhere(n: n), style: theme.textTheme.bodyMedium),
          ),
          const Gap(8),
          TextButton(onPressed: onAnyRegion, child: Text(text.anyRegion)),
        ],
      ),
    );
  }
}

/// How long "test again" waits for the proxies' results before it is offered again.
const _retestWait = Duration(minutes: 2);

/// Under the keep top card's chips: why [paused] proxies rest, in plain words, and that any of them
/// wakes with a tap. Its button tests every proxy again, a full test ([onRetest]); [testing] of
/// them are still being tested.
class _RestingNote extends ConsumerWidget {
  const _RestingNote({required this.paused, required this.testing, required this.onRetest});

  final int paused;
  final int testing;
  final VoidCallback? onRetest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.proxies.keepTop;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        color: s.tertiary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: s.tertiary.withValues(alpha: .18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: s.tertiary.withValues(alpha: .16), shape: BoxShape.circle),
            child: Icon(Icons.bedtime_rounded, size: 18, color: s.tertiary),
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.restingTitle(n: paused),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Gap(2),
                Text(
                  text.restingWhy,
                  style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant, height: 1.35),
                ),
                const Gap(6),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: s.tertiary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: testing > 0 ? null : onRetest,
                  icon: testing > 0
                      ? SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: s.onSurfaceVariant),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(testing > 0 ? text.retesting(n: testing) : text.retest),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The share of the proxies that run, as a bar: the ones asked for faint behind the ones that run.
/// It moves on its own while they are being tested.
/// In the keep top card, under the big figure: what the test found, as two quiet figures, each after
/// a glowing dot: how many proxies answer, in [good], and how many do not. Not a button.
class _TestTally extends ConsumerWidget {
  const _TestTally({required this.working, required this.failing, required this.good});

  final int working;
  final int failing;
  final Color good;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(translationsProvider).requireValue.pages.proxies.keepTop;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    Widget one(int n, String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color.withValues(alpha: .6), blurRadius: 6, spreadRadius: .5)],
          ),
        ),
        const Gap(7),
        Text(
          '$n',
          style: theme.textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const Gap(4),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
      ],
    );
    return Semantics(
      container: true,
      child: Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [one(working, text.working, good), if (failing > 0) one(failing, text.failing, s.error)],
      ),
    );
  }
}

class _RunBar extends StatelessWidget {
  const _RunBar({required this.running, required this.wanted, required this.total, required this.busy, this.tested});

  final int running;
  final int wanted;
  final int total;
  final bool busy;

  /// While the test runs: how far it got, the working ones in [good] then the failing ones.
  final ({int working, int failing, Color good})? tested;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final track = s.onSurface.withValues(alpha: .08);
    // a few of many still show
    double share(int n) => n <= 0 || total <= 0 ? 0 : max(n / total, .025).clamp(0, 1).toDouble();
    Widget part(int n, Color color) => TweenAnimationBuilder<double>(
      tween: Tween(end: share(n)),
      // the test's progress snaps: it moves every second
      duration: tested != null ? Duration.zero : const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: value,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: busy
            ? LinearProgressIndicator(backgroundColor: track, color: s.primary)
            : Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: track),
                  if (tested case final tested?) ...[
                    // the failing ones after the working ones: one bar of how far the test got
                    part(tested.working + tested.failing, s.error.withValues(alpha: .55)),
                    part(tested.working, tested.good),
                  ] else ...[
                    part(wanted, s.primary.withValues(alpha: .28)),
                    part(running, s.primary),
                  ],
                ],
              ),
      ),
    );
  }
}

/// The first [most] of [names], and how many more there are ("VLESS · XHTTP +3"): a chip stays short
/// however many were chosen; the dialog it opens shows them all.
String _firstOf(List<String> names, int most, String separator) {
  final first = names.take(most).join(separator);
  final more = names.length - most;
  // isolated left to right, or a right-to-left language puts the count before the names
  return more > 0 ? '\u2066$first +$more\u2069' : first;
}

/// One fact about the proxies that run, as a small chip: an icon and a word or two. With [onTap]
/// it is a button, and says so with an arrow at its end.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, this.color, this.onTap});

  final IconData icon;
  final String label;

  /// Its tint, when it says something is off.
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final on = color ?? s.onSurfaceVariant;
    final radius = BorderRadius.circular(10);
    final chip = Material(
      color: (color ?? s.onSurface).withValues(alpha: color == null ? .06 : .14),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(8, 5, onTap == null ? 10 : 4, 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: on),
              const Gap(6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color ?? s.onSurface,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (onTap != null) Icon(Icons.arrow_drop_down_rounded, size: 18, color: on),
            ],
          ),
        ),
      ),
    );
    return chip;
  }
}

/// The counts the keep top dialog offers, those below the profile's proxy count.
const keepCounts = [3, 5, 8, 10, 20, 50, 100];

/// One count of "keep the fastest": a circle, filled in the accent when chosen.
class KeepTopCountBubble extends StatelessWidget {
  const KeepTopCountBubble({super.key, required this.n, required this.chosen, required this.onTap});

  final int n;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return AnimatedScale(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      scale: chosen ? 1.08 : 1,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: chosen ? s.primary : s.surfaceContainerHighest,
              border: Border.all(color: chosen ? s.primary : s.outlineVariant.withValues(alpha: .6)),
              boxShadow: chosen
                  ? [BoxShadow(color: s.primary.withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 2))]
                  : null,
            ),
            child: Text(
              '$n',
              style: theme.textTheme.labelLarge?.copyWith(
                color: chosen ? s.onPrimary : s.onSurface,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How many run of how many, as the app's chips show a count.
class KeepTopCountPill extends StatelessWidget {
  const KeepTopCountPill({super.key, required this.running, required this.total});

  final int running;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    const figures = [FontFeature.tabularFigures()];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: s.primary.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$running',
              style: theme.textTheme.labelLarge?.copyWith(
                color: s.primary,
                fontWeight: FontWeight.w700,
                fontFeatures: figures,
              ),
            ),
            TextSpan(
              text: ' / $total',
              style: theme.textTheme.labelMedium?.copyWith(
                color: s.onSurfaceVariant,
                letterSpacing: .3,
                fontFeatures: figures,
              ),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      ),
    );
  }
}

/// A way the pick runs, on or off: a row of the choice card. Its help button unfolds what it does,
/// under it.
class KeepTopPickSwitch extends HookConsumerWidget {
  const KeepTopPickSwitch({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.points,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String hint;

  /// What it does, a line each, unfolded by the help button.
  final List<(IconData, String)> points;

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final help = useState(false);
    const duration = Duration(milliseconds: 200);
    // a plain row: a small icon, the name with its help, the line under it, and the switch
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 0, 2),
            child: Row(
              children: [
                Icon(icon, size: 18, color: value ? s.primary : s.onSurfaceVariant),
                const Gap(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(title, style: theme.textTheme.labelLarge)),
                          IconButton(
                            tooltip: t.dialogs.keepTop.quickHelp,
                            onPressed: () => help.value = !help.value,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(width: 24, height: 24),
                            iconSize: 15,
                            color: help.value ? s.primary : s.onSurfaceVariant,
                            icon: Icon(help.value ? Icons.help_rounded : Icons.help_outline_rounded),
                          ),
                        ],
                      ),
                      Text(
                        hint,
                        style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: .75,
                  child: Switch(value: value, onChanged: onChanged),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topStart,
          child: help.value
              ? Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: s.primary.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      for (final (i, (pointIcon, point)) in points.indexed) ...[
                        if (i > 0) const Gap(8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(pointIcon, size: 16, color: s.primary),
                            const Gap(10),
                            Expanded(child: Text(point, style: theme.textTheme.bodySmall)),
                          ],
                        ),
                      ],
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// The countries keep top keeps proxies of, as a pill among the choices of its menu: "Country",
/// or the chosen flags. It opens the countries to tick, under a field that finds one by its name
/// or code. With the field empty, the chosen and the profile's own countries are listed, with how
/// many proxies each has; any other can be found by typing, as the profile's are not all known
/// before the proxies are tested.
class KeepTopCountryPill extends HookConsumerWidget {
  const KeepTopCountryPill({
    super.key,
    required this.available,
    required this.chosen,
    required this.onChanged,
    this.controller,
    this.onClose,
    this.builder,
  });

  final List<(String, int)> available;
  final Set<String> chosen;
  final ValueChanged<Set<String>> onChanged;
  final MenuController? controller;
  final VoidCallback? onClose;

  /// What opens the menu, in place of the pill.
  final Widget Function(BuildContext context, MenuController menu)? builder;

  /// The most countries listed for what is typed.
  static const _found = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final s = Theme.of(context).colorScheme;
    final query = useTextEditingController();
    useListenable(query);
    final counts = {for (final (code, n) in available) code: n};
    String nameOf(String code) => countryNames[code] ?? code;
    final q = query.text.trim().toLowerCase();
    // the profile's countries by how many proxies (as given), then the preferred ones, then every
    // other by name
    final preferred = preferredCountries.where((code) => !counts.containsKey(code));
    final order = [
      ...available.map((e) => e.$1),
      ...preferred,
      ...countryNames.keys.where((code) => !counts.containsKey(code) && !preferredCountries.contains(code)),
    ];
    // with the field empty: the chosen ones not otherwise listed, the profile's, and the preferred
    final listed = q.isEmpty
        ? {
            ...chosen.where((code) => !counts.containsKey(code) && !preferredCountries.contains(code)),
            ...available.map((e) => e.$1),
            ...preferred,
          }.toList()
        : order
              .where(
                (code) =>
                    code.toLowerCase() == q || nameOf(code).toLowerCase().contains(q) || (q == 'uk' && code == 'GB'),
              )
              .take(_found)
              .toList();

    return MenuAnchor(
      controller: controller,
      onClose: onClose,
      alignmentOffset: const Offset(0, 4),
      // a short list, scrolled for the rest
      style: const MenuStyle(maximumSize: WidgetStatePropertyAll(Size(300, 380))),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: SizedBox(
            width: 240,
            child: TextField(
              controller: query,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                hintText: t.dialogs.keepTop.region,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
        MenuItemButton(
          leadingIcon: Icon(Icons.public_rounded, size: 20, color: chosen.isEmpty ? s.primary : null),
          onPressed: () => onChanged({}),
          child: Text(t.dialogs.keepTop.anyRegion),
        ),
        const Divider(height: 1),
        for (final code in listed)
          CheckboxMenuButton(
            value: chosen.contains(code),
            closeOnActivate: false,
            onChanged: (checked) => onChanged(checked ?? false ? {...chosen, code} : ({...chosen}..remove(code))),
            trailingIcon: counts.containsKey(code)
                ? Text(
                    '${counts[code]}',
                    style: TextStyle(color: s.onSurfaceVariant, fontFeatures: const [FontFeature.tabularFigures()]),
                  )
                : null,
            child: Text('${flagOf(code)}  ${nameOf(code)}'),
          ),
      ],
      builder: (context, controller, _) => builder != null
          ? builder!(context, controller)
          : FilterChip(
              avatar: chosen.isEmpty ? const Icon(Icons.public_rounded, size: 16) : null,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(chosen.isEmpty ? t.dialogs.keepTop.region : chosen.map(flagOf).join(' ')),
                  const Gap(2),
                  // on the colour of the text, chosen or not
                  Builder(
                    builder: (context) => Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 18,
                      color: DefaultTextStyle.of(context).style.color,
                    ),
                  ),
                ],
              ),
              selected: chosen.isNotEmpty,
              showCheckmark: false,
              shape: const StadiumBorder(),
              onSelected: (_) => controller.isOpen ? controller.close() : controller.open(),
            ),
    );
  }
}
