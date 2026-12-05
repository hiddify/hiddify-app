import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The kinds of network an address can belong to, as the core's lookup tells them.
enum AddressKind { datacenter, vpn, proxy, tor, mobile }

extension ServiceCheckAddressKinds on ServiceCheckAddress {
  bool has(AddressKind kind) => switch (kind) {
    AddressKind.datacenter => datacenter,
    AddressKind.vpn => vpn,
    AddressKind.proxy => proxy,
    AddressKind.tor => tor,
    AddressKind.mobile => mobile,
  };

  /// Whether the lookup told more than the country: the kind of network and its risk.
  bool get detailed => source != 'cloudflare.com';

  /// What sites that turn proxies away hold against it.
  bool get flagged => datacenter || vpn || proxy || tor;

  /// The city, region and country, as far as they are known.
  String get place => [
    city,
    region,
    if (country.isNotEmpty) country else countryCode,
  ].where((part) => part.isNotEmpty).toSet().join(', ');

  /// The network: `AS12876 · Scaleway SAS`.
  String get network => [asn, org].where((part) => part.isNotEmpty).join(' · ');
}

String _kindName(Translations t, AddressKind kind) {
  final kinds = t.dialogs.serviceCheck.address.kinds;
  return switch (kind) {
    AddressKind.datacenter => kinds.datacenter,
    AddressKind.vpn => kinds.vpn,
    AddressKind.proxy => kinds.proxy,
    AddressKind.tor => kinds.tor,
    AddressKind.mobile => kinds.mobile,
  };
}

/// The kind an address is known as at a glance: the first network kind it has, or residential.
String addressKindLabel(Translations t, ServiceCheckAddress address) {
  for (final kind in AddressKind.values) {
    if (address.has(kind)) return _kindName(t, kind);
  }
  return t.dialogs.serviceCheck.address.kinds.residential;
}

Color _riskColor(BuildContext context, int score) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (score < 34) return dark ? Colors.lightGreen : Colors.green.shade700;
  if (score < 67) return dark ? Colors.orange : Colors.deepOrange;
  return Theme.of(context).colorScheme.error;
}

/// The color of the address's kind: amber for what sites turn away, green for a home or a phone.
Color _kindColor(BuildContext context, ServiceCheckAddress address) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (!address.detailed) return Theme.of(context).colorScheme.primary;
  if (address.flagged) return dark ? Colors.orange : Colors.deepOrange;
  return dark ? Colors.lightGreen : Colors.green.shade700;
}

/// The address the services see, the way a person reads it: its flag and place, its network, and
/// what sites can hold against it.
class ServiceAddressCard extends ConsumerWidget {
  const ServiceAddressCard(this.address, {super.key, this.compact = false, this.onTap});

  final ServiceCheckAddress address;

  /// One line under the address, for the head of a list.
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final a = t.dialogs.serviceCheck.address;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final accent = _kindColor(context, address);

    void copy() {
      Clipboard.setData(ClipboardData(text: address.ip));
      ref.read(hapticServiceProvider.notifier).lightImpact();
      ref.read(inAppNotificationControllerProvider).showSuccessToast(a.copied);
    }

    final head = Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 8 : 10),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: IPCountryFlag(countryCode: address.countryCode, size: compact ? 30 : 42, radius: compact ? 8 : 10),
        ),
        Gap(compact ? 12 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                address.ip,
                textDirection: TextDirection.ltr,
                style: (compact ? theme.textTheme.titleMedium : theme.textTheme.headlineSmall)?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: .2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (address.place.isNotEmpty || (compact && address.network.isNotEmpty))
                Text(
                  compact ? [address.place, address.org].where((p) => p.isNotEmpty).join(' · ') : address.place,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                ),
            ],
          ),
        ),
        if (compact && address.detailed)
          _Pill(text: addressKindLabel(t, address), color: accent)
        else if (!compact)
          IconButton(
            tooltip: a.copy,
            onPressed: copy,
            icon: Icon(Icons.copy_rounded, size: 20, color: s.onSurfaceVariant),
          ),
      ],
    );

    Widget fact(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const Gap(10),
          SizedBox(
            width: 96,
            child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
          ),
          Expanded(child: SelectableText(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );

    final body = compact
        ? head
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head,
              const Gap(6),
              if (address.network.isNotEmpty) fact(Icons.hub_outlined, a.network, address.network),
              if (address.isp.isNotEmpty && address.isp != address.org)
                fact(Icons.business_outlined, a.isp, address.isp),
              if (address.timezone.isNotEmpty) fact(Icons.schedule_rounded, a.timeZone, address.timezone),
              if (address.latitude != 0 || address.longitude != 0)
                fact(
                  Icons.place_outlined,
                  a.coordinates,
                  '${address.latitude.toStringAsFixed(4)}, ${address.longitude.toStringAsFixed(4)}',
                ),
              if (address.detailed) ...[
                const Gap(16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (!address.flagged && !address.mobile)
                      _Pill(text: a.kinds.residential, color: accent, icon: Icons.home_outlined),
                    for (final kind in AddressKind.values)
                      _Pill(
                        text: _kindName(t, kind),
                        color: kind == AddressKind.mobile ? s.primary : _kindColor(context, address),
                        icon: address.has(kind) ? Icons.check_rounded : Icons.close_rounded,
                        on: address.has(kind),
                      ),
                  ],
                ),
                const Gap(16),
                _RiskMeter(score: address.riskScore),
              ],
              const Gap(12),
              Text(
                a.source(source: address.source),
                style: theme.textTheme.labelSmall?.copyWith(color: s.onSurfaceVariant.withValues(alpha: .8)),
              ),
            ],
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        onTap: onTap,
        child: Ink(
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 16 : 20),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [accent.withValues(alpha: .14), s.surfaceContainerHigh.withValues(alpha: .4)],
            ),
            border: Border.all(color: accent.withValues(alpha: .28)),
          ),
          child: body,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, this.icon, this.on = true});

  final String text;
  final Color color;
  final IconData? icon;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = on ? color : theme.colorScheme.onSurfaceVariant.withValues(alpha: .55);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: on ? color.withValues(alpha: .16) : Colors.transparent,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: shown.withValues(alpha: on ? .45 : .35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: shown), const Gap(4)],
          Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(
              color: shown,
              fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

/// The risk score as a bar from green to red, with its number and level.
class _RiskMeter extends ConsumerWidget {
  const _RiskMeter({required this.score});
  final int score;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(translationsProvider).requireValue.dialogs.serviceCheck.address;
    final theme = Theme.of(context);
    final color = _riskColor(context, score);
    final level = score < 34 ? a.riskLow : (score < 67 ? a.riskMedium : a.riskHigh);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.shield_outlined, size: 18, color: color),
            const Gap(10),
            Text(a.risk, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const Spacer(),
            Text(
              '$score / 100 · $level',
              style: theme.textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const Gap(8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (score.clamp(0, 100) / 100).clamp(.03, 1.0)),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: .15),
            ),
          ),
        ),
      ],
    );
  }
}
