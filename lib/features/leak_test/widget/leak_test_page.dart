import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/leak_test/data/leak_test_service.dart';
import 'package:hiddify/features/leak_test/data/region_hints.dart';
import 'package:hiddify/features/leak_test/model/leak_test_result.dart';
import 'package:hiddify/features/leak_test/notifier/leak_test_notifier.dart';
import 'package:hiddify/features/leak_test/widget/leak_shield.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/features/proxy/keep_top/country_names.dart';
import 'package:hiddify/features/proxy/service_check/service_check_dialog.dart';
import 'package:hiddify/features/proxy/service_check/service_check_view.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A browser fingerprint and tracker test by the EFF, for what a proxy cannot test.
final _browserTestUrl = Uri.parse('https://coveryourtracks.eff.org/');

/// The color of a verdict, with the connect button's green for safe.
Color leakColor(BuildContext context, LeakVerdict verdict) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  return switch (verdict) {
    LeakVerdict.safe => theme.extension<ConnectionButtonTheme>()!.connectedColor!,
    LeakVerdict.leak => theme.colorScheme.error,
    LeakVerdict.unsure => dark ? const Color(0xFFFFB74D) : const Color(0xFFB26A00),
    LeakVerdict.unknown => theme.colorScheme.outline,
    LeakVerdict.pending => theme.colorScheme.primary,
  };
}

/// Runs the leak test again, and the service check with it.
void _runAgain(WidgetRef ref) {
  ref.read(leakTestNotifierProvider.notifier).run();
  ref.invalidate(serviceCheckProvider(''));
}

/// Checks what sites can learn about the user through the connection: the DNS servers that see
/// the names of the sites, the address WebRTC hands out, and what the browser itself gives away.
class LeakTestPage extends HookConsumerWidget {
  const LeakTestPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final lt = t.pages.leakTest;
    final status = ref.watch(connectionNotifierProvider).value;
    final connected = status?.isConnected ?? false;
    final state = ref.watch(leakTestNotifierProvider);
    final notifier = ref.read(leakTestNotifierProvider.notifier);

    // runs as the page opens connected, and again each time the connection comes up; a result of an
    // earlier connection says nothing of this one
    useEffect(() {
      Future.microtask(connected ? notifier.run : notifier.reset);
      return null;
    }, [connected]);

    final report = connected ? state.report : null;
    final animate = !ref.watch(Preferences.reduceAnimations);

    return Scaffold(
      appBar: AppBar(
        title: Text(lt.title),
        actions: [
          if (connected)
            IconButton(
              tooltip: lt.again,
              onPressed: state.running ? null : () => _runAgain(ref),
              icon: const Icon(Icons.refresh_rounded),
            ),
          const Gap(8),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
            children: [
              _Hero(state: state, status: status, animate: animate),
              if (report != null) ...[
                const Gap(16),
                ..._staggered([
                  _IdentityCard(report: report, verdict: state.verdict),
                  _DnsCard(report: report),
                  _WebRtcCard(report: report),
                  const _ServicesCard(),
                  const _BrowserCard(),
                ], animate: animate),
                const Gap(20),
                _PrivacyNote(text: lt.privacy),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// The cards one after another, each a moment after the one before, with gaps between.
  static List<Widget> _staggered(List<Widget> cards, {required bool animate}) => [
    for (final (i, card) in cards.indexed) ...[
      if (i > 0) const Gap(12),
      if (animate)
        card
            .animate(delay: (70 * i).ms)
            .fadeIn(duration: 260.ms)
            .slideY(begin: .08, end: 0, duration: 260.ms, curve: Curves.easeOutCubic)
      else
        card,
    ],
  ];
}

/// The page's head: the shield, the verdict in one line and one sentence, and what to do next.
class _Hero extends ConsumerWidget {
  const _Hero({required this.state, required this.status, required this.animate});
  final LeakTestState state;
  final ConnectionStatus? status;
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final h = t.pages.leakTest.hero;
    final theme = Theme.of(context);
    final connected = status?.isConnected ?? false;
    final waiting = !connected && (status?.isRunning ?? false) || (status?.isSwitching ?? false);

    final verdict = connected ? state.verdict : (waiting ? LeakVerdict.pending : LeakVerdict.unknown);
    final color = connected || waiting ? leakColor(context, verdict) : theme.colorScheme.outline;
    final needsLocalProxy = connected && state.needsLocalProxy;
    final (title, message) = switch (verdict) {
      _ when waiting => (h.waiting, h.disconnectedMsg),
      _ when needsLocalProxy => (h.localProxy, h.localProxyMsg),
      _ when !connected => (h.disconnected, h.disconnectedMsg),
      LeakVerdict.pending => (h.running, h.progress(done: state.done, total: 3)),
      LeakVerdict.safe => (h.safe, h.safeMsg),
      LeakVerdict.unsure => (h.unsure, h.unsureMsg),
      LeakVerdict.leak => (h.leak, h.leakMsg),
      LeakVerdict.unknown => (h.unknown, h.unknownMsg),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .14), color.withValues(alpha: .03)],
        ),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          children: [
            LeakShield(verdict: connected || waiting ? verdict : LeakVerdict.unknown, color: color, animate: animate),
            const Gap(12),
            _Fade(
              child: Text(
                title,
                key: ValueKey(title),
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            ),
            const Gap(6),
            _Fade(
              child: Text(
                message,
                key: ValueKey(message),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            const Gap(16),
            if (connected && state.running)
              _Progress(done: state.done, total: 3, color: color)
            else if (needsLocalProxy)
              FilledButton.icon(
                onPressed: ref.read(leakTestNotifierProvider.notifier).openLocalProxy,
                icon: const Icon(Icons.lock_open_rounded, size: 18),
                label: Text(h.allowLocalProxy),
              )
            else if (connected)
              FilledButton.tonalIcon(
                onPressed: () => _runAgain(ref),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(t.pages.leakTest.again),
              )
            else if (!waiting)
              FilledButton.icon(
                onPressed: ref.read(connectionNotifierProvider.notifier).toggleConnection,
                icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                label: Text(t.connection.connect),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cross-fades a text that changes, keeping its place.
class _Fade extends StatelessWidget {
  const _Fade({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 250),
    layoutBuilder: (current, previous) => Stack(alignment: Alignment.center, children: [...previous, ?current]),
    child: child,
  );
}

/// One segment per check, filled as each finishes.
class _Progress extends StatelessWidget {
  const _Progress({required this.done, required this.total, required this.color});
  final int done;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const Gap(6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: i < done ? color : color.withValues(alpha: .18),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A card of the page: the same surface and corners for each.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: .5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Who sites talk to: the path from the device through the proxy, and the address at its end.
class _IdentityCard extends ConsumerWidget {
  const _IdentityCard({required this.report, required this.verdict});
  final LeakTestReport report;
  final LeakVerdict verdict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final lt = t.pages.leakTest;
    final theme = Theme.of(context);
    final exit = report.exit.firstOrNull;
    final color = leakColor(context, verdict);
    final mobile = Platform.isAndroid || Platform.isIOS;

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(lt.identity.title, style: theme.textTheme.titleMedium),
          const Gap(16),
          Row(
            children: [
              _RouteNode(
                label: lt.route.you,
                child: Icon(mobile ? Icons.smartphone_rounded : Icons.laptop_rounded, size: 20),
              ),
              Expanded(child: _RouteLink(color: color)),
              _RouteNode(
                label: lt.route.proxy,
                highlight: color,
                child: Icon(Icons.shield_rounded, size: 20, color: color),
              ),
              Expanded(child: _RouteLink(color: color)),
              _RouteNode(
                label: lt.route.sites,
                child: exit == null || exit.countryCode.isEmpty
                    ? const Icon(Icons.public_rounded, size: 20)
                    : _Flag(exit.countryCode, size: 26),
              ),
            ],
          ),
          const Gap(16),
          const Divider(height: 1),
          const Gap(4),
          if (report.exit.isEmpty)
            _AddressTile(label: lt.identity.throughProxy, geo: null)
          else
            for (final e in report.exit) _AddressTile(label: lt.identity.throughProxy, geo: e),
          if (report.real case final real?) _AddressTile(label: lt.identity.withoutProxy, geo: real),
          if (report.region.primary != null) _RegionTile(report.region),
          const Gap(4),
          Text(lt.identity.hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _RouteNode extends StatelessWidget {
  const _RouteNode({required this.label, required this.child, this.highlight});
  final String label;
  final Widget child;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = highlight ?? theme.colorScheme.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tint.withValues(alpha: .12),
            border: Border.all(color: tint.withValues(alpha: .35), width: 1.5),
          ),
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(color: theme.colorScheme.onSurfaceVariant),
              child: child,
            ),
          ),
        ),
        const Gap(6),
        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

/// The line between two stops of the path, dotted towards its end as traffic going out.
class _RouteLink extends StatelessWidget {
  const _RouteLink({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    // level with the middle of the nodes, above their labels
    padding: const EdgeInsets.only(bottom: 22, left: 6, right: 6),
    child: Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const Gap(4),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 3,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: color.withValues(alpha: .25 + .5 * (i / 6)),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// A circle flag, or a globe where the country is not known; Iran's with the lion and sun, as
/// elsewhere in the app.
class _Flag extends StatelessWidget {
  const _Flag(this.countryCode, {this.size = 24});
  final String countryCode;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (countryCode.isEmpty) {
      return Icon(Icons.public_rounded, size: size, color: Theme.of(context).colorScheme.onSurfaceVariant);
    }
    return Tooltip(
      message: countryNames[countryCode.toUpperCase()] ?? countryCode.toUpperCase(),
      child: countryFlag(countryCode, size: size),
    );
  }
}

/// An address with its flag, network and, for the checks, what it means.
class _AddressTile extends ConsumerWidget {
  const _AddressTile({required this.label, required this.geo, this.kind, this.missing, this.showOrg = true});
  final String label;

  /// The network's name under the address; off where the label is that name.
  final bool showOrg;

  /// Null when it could not be found.
  final IpGeo? geo;
  final AddressKind? kind;

  /// What shows in place of a missing address.
  final String? missing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final lt = t.pages.leakTest;
    final theme = Theme.of(context);
    final geo = this.geo;
    void copy() {
      if (geo == null) return;
      Clipboard.setData(ClipboardData(text: geo.ip));
      ref.read(hapticServiceProvider.notifier).lightImpact();
      ref.read(inAppNotificationControllerProvider).showSuccessToast(lt.copied);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox.square(dimension: 32, child: Center(child: _Flag(geo?.countryCode ?? '', size: 28))),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (geo == null)
                  Text(missing ?? lt.identity.notFound, style: theme.textTheme.bodyMedium)
                else ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IPText(ip: geo.ip, onLongPress: copy, constrained: true),
                  ),
                  if (showOrg && geo.org.isNotEmpty)
                    Text(
                      geo.org,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                ],
              ],
            ),
          ),
          if (kind case final kind?) ...[const Gap(8), _KindChip(kind)],
        ],
      ),
    );
  }
}

/// The countries the user is likely in, and what on the device says so: the leak test calls a
/// server there the user's own.
class _RegionTile extends ConsumerWidget {
  const _RegionTile(this.region);
  final RegionHints region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final lt = t.pages.leakTest;
    final theme = Theme.of(context);
    final primary = region.primary!;
    final others = region.countries.where((c) => c != primary).toList();
    String source(RegionSource s) => switch (s) {
      RegionSource.network => lt.source.network,
      RegionSource.sim => lt.source.sim,
      RegionSource.timeZone => lt.source.timeZone,
      RegionSource.setting => lt.source.setting,
      RegionSource.language => lt.source.language,
    };
    final name = _countryName(primary, t);
    return Semantics(
      container: true,
      label: '${lt.identity.region}, $name',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox.square(dimension: 32, child: Center(child: _Flag(primary, size: 28))),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lt.identity.region,
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  Text(name, style: theme.textTheme.bodyMedium),
                  Text(
                    lt.identity.regionFrom(sources: region.sourcesOf(primary).map(source).join(' · ')),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            // the other countries a hint names, such as the SIM's while abroad
            for (final other in others.take(3)) ...[const Gap(4), _Flag(other, size: 20)],
          ],
        ),
      ),
    );
  }
}

/// A country's name: in the app's language for the regions it knows, in English otherwise.
String _countryName(String code, TranslationsEn t) {
  final region = Region.values.where((r) => r.name == code && r != Region.other).firstOrNull;
  return region?.presentName(t) ?? countryNames[code.toUpperCase()] ?? code.toUpperCase();
}

/// What an address is, in the color of what it means.
class _KindChip extends ConsumerWidget {
  const _KindChip(this.kind);
  final AddressKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.leakTest.kind;
    final color = leakColor(context, kind.verdict);
    final (label, icon) = switch (kind) {
      AddressKind.proxy => (k.proxy, Icons.shield_rounded),
      AddressKind.publicDns => (k.publicDns, Icons.public_rounded),
      AddressKind.configuredDns => (k.configuredDns, Icons.dns_rounded),
      AddressKind.yours => (k.yours, Icons.home_rounded),
      AddressKind.yourCountry => (k.yourCountry, Icons.place_rounded),
      AddressKind.other => (k.other, Icons.help_outline_rounded),
    };
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
      decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const Gap(4),
          Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// One check: its icon and verdict at the head, and what it found and how to fix it below, open by
/// itself when something is wrong.
class _CheckCard extends HookWidget {
  const _CheckCard({
    required this.icon,
    required this.title,
    required this.verdict,
    required this.summary,
    required this.about,
    this.children = const [],
    this.neutral = false,
  });

  final IconData icon;
  final String title;
  final LeakVerdict verdict;
  final String summary;
  final String about;
  final List<Widget> children;

  /// Not a pass or a fail, only advice: drawn in the theme's own color.
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = neutral ? theme.colorScheme.primary : leakColor(context, verdict);
    final wrong = verdict == LeakVerdict.leak || verdict == LeakVerdict.unsure;
    final expanded = useState(wrong);
    useEffect(() {
      if (wrong) expanded.value = true;
      return null;
    }, [wrong]);
    final canOpen = verdict != LeakVerdict.pending;

    return _Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: canOpen,
            expanded: canOpen ? expanded.value : null,
            label: '$title, $summary',
            excludeSemantics: true,
            child: InkWell(
              onTap: canOpen ? () => expanded.value = !expanded.value : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _Badge(icon: icon, color: color, verdict: neutral ? null : verdict),
                    const Gap(14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleMedium),
                          const Gap(2),
                          _Fade(
                            child: Align(
                              key: ValueKey(summary),
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                summary,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: wrong ? color : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (canOpen)
                      AnimatedRotation(
                        turns: expanded.value ? .5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.expand_more_rounded, color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded.value && canOpen
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          about,
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                        ...children,
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// A check's icon in a tinted circle, with its state in a small glyph at the corner.
class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color, required this.verdict});
  final IconData icon;
  final Color color;

  /// Null for advice, which has no state.
  final LeakVerdict? verdict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verdict = this.verdict;
    return SizedBox.square(
      dimension: 44,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: .5), width: 1.5),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          if (verdict != null)
            PositionedDirectional(
              end: -3,
              bottom: -3,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerLow, shape: BoxShape.circle),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: switch (verdict) {
                    LeakVerdict.pending => Padding(
                      key: const ValueKey('pending'),
                      padding: const EdgeInsets.all(4),
                      child: CircularProgressIndicator(strokeWidth: 2, color: color),
                    ),
                    _ => Icon(
                      switch (verdict) {
                        LeakVerdict.safe => Icons.check_circle_rounded,
                        LeakVerdict.leak => Icons.error_rounded,
                        LeakVerdict.unsure => Icons.help_rounded,
                        _ => Icons.remove_circle_rounded,
                      },
                      key: ValueKey(verdict),
                      size: 18,
                      color: color,
                    ),
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A heading inside a card's details.
class _SubHeading extends StatelessWidget {
  const _SubHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 2),
      child: Text(text, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
  }
}

/// What to do about what a check found, in the verdict's color, with the buttons that do it.
class _Fix extends StatelessWidget {
  const _Fix({
    required this.text,
    required this.color,
    this.actions = const [],
    this.icon = Icons.lightbulb_outline_rounded,
  });
  final String text;
  final Color color;
  final List<Widget> actions;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color),
              const Gap(10),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const Gap(10),
            Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

/// The buttons a fix offers.
class _Actions {
  static Widget useVpn(WidgetRef ref, TranslationsEn t) => FilledButton.tonalIcon(
    onPressed: () => ref.read(ConfigOptions.serviceMode.notifier).update(ServiceMode.tun),
    icon: const Icon(Icons.vpn_lock_rounded, size: 18),
    label: Text(t.pages.leakTest.action.useVpn),
  );

  static Widget open(BuildContext context, {required String route, required String label, required IconData icon}) =>
      OutlinedButton.icon(onPressed: () => context.goNamed(route), icon: Icon(icon, size: 18), label: Text(label));
}

class _DnsCard extends ConsumerWidget {
  const _DnsCard({required this.report});
  final LeakTestReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final d = t.pages.leakTest.dns;
    final verdict = report.dnsVerdict;
    final color = leakColor(context, verdict);
    final servers = report.dns?.servers ?? const [];
    final unsure = servers.where((s) => s.kind == AddressKind.other).firstOrNull;
    // the DNS server of the settings, and whether it is the one answering
    final configuredAddress = report.dns?.configuredAddress;
    final configured = report.dns?.configured;
    final answered = report.dns?.configuredAnswered;
    final configuredName = LeakTestService.dnsHost(configuredAddress ?? '') ?? configuredAddress ?? '';
    final dnsSettings = _Actions.open(
      context,
      route: 'dnsOptions',
      label: t.pages.leakTest.action.dnsSettings,
      icon: Icons.dns_rounded,
    );

    return _CheckCard(
      icon: Icons.dns_rounded,
      title: d.title,
      verdict: verdict,
      summary: switch (verdict) {
        LeakVerdict.pending => d.checking,
        LeakVerdict.safe => d.safe,
        LeakVerdict.unsure when unsure == null && answered == false => d.notAnswered,
        LeakVerdict.unsure => d.unsure,
        LeakVerdict.leak when !servers.any((s) => s.kind == AddressKind.yours) => d.leakCountry,
        LeakVerdict.leak => d.leak,
        LeakVerdict.unknown => d.unknown,
      },
      about: d.about,
      children: [
        if (verdict == LeakVerdict.leak)
          _Fix(
            text: report.proxyMode ? d.leakTipProxy : d.leakTipVpn,
            color: color,
            actions: [if (report.proxyMode) _Actions.useVpn(ref, t) else dnsSettings],
          )
        else if (unsure != null)
          _Fix(
            text: d.unsureTip(org: unsure.geo.org.isEmpty ? unsure.geo.ip : unsure.geo.org),
            color: color,
            actions: [dnsSettings],
          )
        else if (answered == false)
          _Fix(
            text: d.notAnsweredTip(server: configuredName),
            color: color,
            actions: [dnsSettings],
          ),
        if (configuredAddress != null) ...[
          _SubHeading(d.yourServer),
          _AddressTile(
            label: configuredAddress,
            geo: configured,
            kind: answered == true ? AddressKind.configuredDns : null,
            missing: d.notFound,
          ),
          if (answered != null)
            Text(
              answered ? d.answered : d.notAnsweredShort,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: answered ? null : color),
            ),
        ],
        if (servers.isNotEmpty) ...[
          _SubHeading(d.servers),
          for (final (server, count) in _grouped(servers))
            _AddressTile(
              label: count > 1 ? '${_name(server.geo)}  ×$count' : _name(server.geo),
              geo: server.geo,
              kind: server.kind,
              showOrg: false,
            ),
        ],
      ],
    );
  }
}

class _WebRtcCard extends ConsumerWidget {
  const _WebRtcCard({required this.report});
  final LeakTestReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final w = t.pages.leakTest.webrtc;
    final verdict = report.webRtcVerdict;
    final color = leakColor(context, verdict);
    final result = report.webRtc;
    final blocked = result?.udpBlocked ?? false;
    bool bad(ClassifiedAddress? a) => a != null && a.kind.verdict != LeakVerdict.safe;
    // the IPv6 alone goes around a VPN that carries IPv4
    final v6Only = result != null && bad(result.v6) && !bad(result.v4) && !report.proxyMode;
    final unsure = [result?.v4, result?.v6].where((a) => a?.kind == AddressKind.other).firstOrNull;

    return _CheckCard(
      icon: Icons.videocam_rounded,
      title: w.title,
      verdict: verdict,
      summary: switch (verdict) {
        LeakVerdict.pending => w.checking,
        LeakVerdict.safe when blocked => w.blocked,
        LeakVerdict.safe => w.safe,
        LeakVerdict.unsure => w.unsure,
        LeakVerdict.leak when result?.v4?.kind != AddressKind.yours && result?.v6?.kind != AddressKind.yours =>
          w.leakCountry,
        LeakVerdict.leak => w.leak,
        LeakVerdict.unknown => w.unsure,
      },
      about: w.about,
      children: [
        if (verdict == LeakVerdict.leak || verdict == LeakVerdict.unsure)
          _Fix(
            text: switch (report) {
              _ when report.proxyMode => w.leakTipProxy,
              _ when v6Only => w.leakTipV6,
              _ when verdict == LeakVerdict.unsure && unsure != null => w.unsureTip(
                org: unsure.geo.org.isEmpty ? unsure.geo.ip : unsure.geo.org,
              ),
              _ => w.leakTipVpn,
            },
            color: color,
            actions: [
              if (report.proxyMode) _Actions.useVpn(ref, t),
              if (v6Only)
                _Actions.open(
                  context,
                  route: 'routingOptions',
                  label: t.pages.leakTest.action.routingSettings,
                  icon: Icons.route_rounded,
                ),
            ],
          )
        else if (blocked)
          _Fix(text: w.blockedTip, color: color),
        if (result != null) ...[
          const Gap(6),
          _AddressTile(label: 'IPv4', geo: result.v4?.geo, kind: result.v4?.kind, missing: w.noAnswer),
          _AddressTile(label: 'IPv6', geo: result.v6?.geo, kind: result.v6?.kind, missing: w.noAnswer),
        ],
      ],
    );
  }
}

/// Whether ChatGPT, Netflix and the like work through the proxy in use, and where they place it,
/// as the core asks every service through that proxy. It runs with the leak test: while the page
/// shows a connected run, and again with it.
class _ServicesCard extends ConsumerWidget {
  const _ServicesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final sv = t.pages.leakTest.services;
    // the proxy in use
    final check = ref.watch(serviceCheckProvider(''));
    final report = check.value;
    final running = check.isLoading || (report != null && !report.done);
    final results = report?.results ?? <ServiceCheckResult>[];
    final answered = results.where((r) => r.status != ServiceStatus.SERVICE_STATUS_CHECKING).length;
    final available = results.where((r) => r.status == ServiceStatus.SERVICE_STATUS_AVAILABLE).length;
    final summary = switch (report) {
      null when check.hasError => t.dialogs.serviceCheck.failed(error: '${check.error}'),
      null => t.dialogs.serviceCheck.status.checking,
      _ when running => sv.running(done: answered, total: results.length),
      _ => [
        sv.summary(available: available, total: results.length),
        if (report.ip.isNotEmpty) t.dialogs.serviceCheck.seenAs(ip: report.ip),
      ].join(' · '),
    };
    return _CheckCard(
      icon: Icons.fact_check_outlined,
      title: sv.title,
      // advice, not a pass or a fail: the rows show their own progress, and the card stays open
      verdict: LeakVerdict.safe,
      neutral: true,
      summary: summary,
      about: sv.about,
      children: [
        const Gap(8),
        ServiceCheckBody(check: check, scrolls: false),
        const Gap(8),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            const ServiceRequestButton(),
            OutlinedButton.icon(
              onPressed: running ? null : () => ref.invalidate(serviceCheckProvider('')),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(t.dialogs.serviceCheck.checkAgain),
            ),
          ],
        ),
      ],
    );
  }
}

class _BrowserCard extends HookConsumerWidget {
  const _BrowserCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(translationsProvider).requireValue.pages.leakTest.browser;
    final theme = Theme.of(context);
    final browsers = [
      (b.mullvad, b.uniform, _mullvadBrowserUrl, Icons.shield_outlined),
      (b.tor, b.uniform, _torBrowserUrl, Icons.hub_outlined),
      (b.librewolf, b.uniform, _libreWolfUrl, Icons.pets_outlined),
      (b.brave, b.randomized, _braveUrl, Icons.shuffle_rounded),
    ];
    // a new order each time the page opens, so none comes first as if it were the pick
    final order = useMemoized(() => List.generate(browsers.length, (i) => i)..shuffle());
    Widget tip(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const Gap(10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
    return _CheckCard(
      icon: Icons.fingerprint_rounded,
      title: b.title,
      verdict: LeakVerdict.safe,
      neutral: true,
      summary: b.verdict,
      about: b.about,
      children: [
        tip(Icons.privacy_tip_outlined, b.tipPrivate),
        tip(Icons.cookie_outlined, b.tipCookies),
        _SubHeading(b.browsers),
        Text(b.browsersAbout, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const Gap(4),
        Row(
          children: [
            Icon(Icons.shuffle_rounded, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const Gap(6),
            Expanded(
              child: Text(
                b.randomOrder,
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
        for (final browser in [for (final i in order) browsers[i]])
          _BrowserTile(text: browser.$1, approach: browser.$2, url: browser.$3, icon: browser.$4),
        _Fix(text: b.extensions, color: theme.colorScheme.error, icon: Icons.extension_outlined),
        tip(Icons.travel_explore_rounded, b.tipTest),
        const Gap(10),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: OutlinedButton.icon(
            onPressed: () => UriUtils.tryLaunch(_browserTestUrl),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: Text(b.test),
          ),
        ),
      ],
    );
  }
}

final _mullvadBrowserUrl = Uri.parse('https://mullvad.net/browser');
final _torBrowserUrl = Uri.parse('https://www.torproject.org/download/');
final _libreWolfUrl = Uri.parse('https://librewolf.net/');
final _braveUrl = Uri.parse('https://brave.com/download/');

/// A browser that resists fingerprinting: its name and how, in [text] as "Name: how", and how it
/// goes about it ([approach]); a tap opens its site.
class _BrowserTile extends StatelessWidget {
  const _BrowserTile({required this.text, required this.approach, required this.url, required this.icon});

  final String text;
  final String approach;
  final Uri url;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final at = text.indexOf(':');
    final name = at < 0 ? text : text.substring(0, at);
    final how = at < 0 ? '' : text.substring(at + 1).trim();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: s.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => UriUtils.tryLaunch(url),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: s.primary.withValues(alpha: .14),
                  child: Icon(icon, size: 18, color: s.primary),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(name, style: theme.textTheme.titleSmall),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                            decoration: BoxDecoration(
                              color: s.primary.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(approach, style: theme.textTheme.labelSmall?.copyWith(color: s.primary)),
                          ),
                        ],
                      ),
                      if (how.isNotEmpty) ...[
                        const Gap(2),
                        Text(how, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.open_in_new_rounded, size: 18, color: s.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lock_outline_rounded, size: 16, color: color),
        const Gap(8),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// One row per network and country, with how many of its servers answered: a public resolver
/// answers from dozens of addresses. The worst first: the user's own network, then the unknown,
/// then the safe.
List<(ClassifiedAddress, int)> _grouped(List<ClassifiedAddress> servers) {
  final groups = <String, (ClassifiedAddress, int)>{};
  for (final server in servers) {
    final key = server.geo.asn == 0 ? server.geo.ip : '${server.geo.asn}/${server.geo.countryCode}/${server.kind.name}';
    final (first, count) = groups[key] ?? (server, 0);
    groups[key] = (first, count + 1);
  }
  return groups.values.toList()..sort((a, b) => _rank(a.$1.kind).compareTo(_rank(b.$1.kind)));
}

int _rank(AddressKind kind) => switch (kind) {
  AddressKind.yours => 0,
  AddressKind.yourCountry => 1,
  AddressKind.other => 2,
  AddressKind.proxy => 3,
  AddressKind.publicDns => 4,
  AddressKind.configuredDns => 5,
};

/// A server by its network's name, or its country where the network is not known.
String _name(IpGeo geo) =>
    geo.org.isNotEmpty ? geo.org : countryNames[geo.countryCode.toUpperCase()] ?? geo.countryCode.toUpperCase();
