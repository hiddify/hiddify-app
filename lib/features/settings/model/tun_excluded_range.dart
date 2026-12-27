import 'package:hiddify/utils/validators.dart';

/// A range the TUN leaves out of its routes (hiddify-core `route-exclude-address`): an IP or a CIDR
/// range, and whether it is turned on. Stored as its text, with [offMark] before it while off, so
/// the user keeps a range without using it.
class TunExcludedRange {
  const TunExcludedRange(this.range, {this.enabled = true});

  final String range;
  final bool enabled;

  /// Before a stored range that is turned off.
  static const offMark = '!';

  /// Tailscale's ranges, offered from the start, off: its CGNAT range (also MagicDNS
  /// 100.100.100.100) and its IPv6 ULA (hiddify-core VirtualNetworkPrefixes).
  static const tailscale = ['100.64.0.0/10', 'fd7a:115c:a1e0::/48'];

  String get stored => enabled ? range : '$offMark$range';

  TunExcludedRange copyWith({bool? enabled}) => TunExcludedRange(range, enabled: enabled ?? this.enabled);

  /// Whether [input] can be excluded: an IP or a CIDR range, not all addresses (a /0), which would
  /// take everything out of the VPN; the core refuses it too.
  static bool isRange(String input) {
    final text = input.trim();
    return isIpOrCidr(text) && !text.endsWith('/0');
  }

  /// The range [stored] holds, or null when it holds none.
  static TunExcludedRange? parse(String stored) {
    final enabled = !stored.startsWith(offMark);
    final range = (enabled ? stored : stored.substring(offMark.length)).trim();
    return isRange(range) ? TunExcludedRange(range, enabled: enabled) : null;
  }

  /// The ranges of [stored] that are turned on, for the core; ones that do not read are left out.
  static List<String> enabledOf(List<String> stored) => [
    for (final entry in stored)
      if (parse(entry) case TunExcludedRange(:final range, enabled: true)) range,
  ];

  /// [stored] with exactly [enabled] turned on: its other ranges stay, turned off, and the ones of
  /// [enabled] it does not have are added.
  static List<String> withEnabled(List<String> stored, List<String> enabled) {
    final known = [for (final entry in stored) ?parse(entry)];
    return [
      for (final range in known) range.copyWith(enabled: enabled.contains(range.range)).stored,
      for (final range in enabled)
        if (!known.any((e) => e.range == range)) range,
    ];
  }

  @override
  bool operator ==(Object other) => other is TunExcludedRange && other.range == range && other.enabled == enabled;

  @override
  int get hashCode => Object.hash(range, enabled);
}
