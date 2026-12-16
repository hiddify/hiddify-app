import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hiddify/core/haptic/haptic_service.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/utils/ip_utils.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart' show ProxyFlagCountries, ProxyFlagLook;
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:world_flags/world_flags.dart';

class IPText extends HookConsumerWidget {
  const IPText({required this.ip, required this.onLongPress, this.constrained = false, super.key});

  final String ip;
  final VoidCallback onLongPress;
  final bool constrained;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final isVisible = useState(false);
    final textTheme = Theme.of(context).textTheme;
    final ipStyle = constrained ? textTheme.labelMedium : textTheme.labelLarge;

    return Semantics(
      label: t.pages.proxies.ipInfo.address,
      child: InkWell(
        onTap: () {
          isVisible.value = !isVisible.value;
          if (isVisible.value) {
            ref.read(hapticServiceProvider.notifier).mediumImpact();
          }
        },
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: AnimatedCrossFade(
            // an address keeps Latin digits in Persian too (the app's font turns them Persian there)
            firstChild: Text(
              ip,
              style: ipStyle,
              locale: const Locale('en'),
              textDirection: TextDirection.ltr,
              overflow: TextOverflow.ellipsis,
            ),
            secondChild: Padding(
              padding: constrained ? EdgeInsets.zero : const EdgeInsetsDirectional.only(end: 48),
              child: Text(
                obscureIp(ip),
                semanticsLabel: t.common.hidden,
                style: ipStyle,
                locale: const Locale('en'),
                textDirection: TextDirection.ltr,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            crossFadeState: isVisible.value ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 200),
          ),
        ),
      ),
    );
  }
}

class UnknownIPText extends HookConsumerWidget {
  const UnknownIPText({required this.text, required this.onTap, this.constrained = false, super.key});

  final String text;
  final VoidCallback onTap;
  final bool constrained;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final textTheme = Theme.of(context).textTheme;
    final style = constrained ? textTheme.bodySmall : textTheme.labelMedium;

    return Semantics(
      label: t.pages.proxies.ipInfo.address,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(text, style: style, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

class IPCountryFlag extends HookConsumerWidget {
  const IPCountryFlag({
    required this.countryCode,
    this.organization,
    this.size = 16,
    this.radius = 8,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final String? countryCode;
  final double size;

  /// The flag's corner radius.
  final double radius;

  final EdgeInsetsGeometry padding;

  final String? organization;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return Semantics(
      label: t.pages.proxies.ipInfo.country,
      child: Padding(
        padding: padding,
        child: (countryCode?.isEmpty ?? true)
            ? Icon(Icons.help_outline_rounded, size: size)
            : SizedBox(
                width: size,
                height: size,
                child: Stack(
                  textDirection: Directionality.of(context),
                  alignment: Alignment.center,
                  children: [
                    // a rounded-rect clip, not the package's path clip: the flag's raster is
                    // shared by every tile, so the clip was what each one paid for
                    ClipRRect(
                      borderRadius: BorderRadius.circular(radius),
                      child: countryFlag(countryCode!, size: size - 8, shape: null),
                    ),
                    if (organization != null)
                      Positioned.directional(
                        textDirection: Directionality.of(context),
                        bottom: 0,
                        end: 0,
                        child: OrganisationFlag(organization: organization!, size: size / 2.5),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// The flag of a proxy as its `flagCountries` chose it: one country, with its network's logo, or
/// the exit's with the server's in a bubble over it ([BubbleCountryFlag]), or the two split along
/// the diagonal ([SplitCountryFlag]).
Widget proxyCountryFlag(ProxyFlagCountries shown, {required double size, double radius = 8}) {
  final server = shown.server;
  if (server != null && shown.look == ProxyFlagLook.bubble) {
    return BubbleCountryFlag(
      serverCountryCode: server.countryCode,
      exitCountryCode: shown.main.countryCode,
      exitOrganization: shown.main.org,
      size: size,
      radius: radius,
    );
  }
  if (server != null) {
    return SplitCountryFlag(
      serverCountryCode: server.countryCode,
      exitCountryCode: shown.main.countryCode,
      serverOrganization: server.org,
      exitOrganization: shown.main.org,
      size: size,
      radius: radius,
    );
  }
  return IPCountryFlag(countryCode: shown.main.countryCode, organization: shown.main.org, size: size, radius: radius);
}

/// The exit's flag, as [IPCountryFlag] draws it, with the server's flag in a speech bubble on its
/// top-start corner, its tail pointing into the exit's: "out in [exitCountryCode], in through
/// [serverCountryCode]". The bubble wears a gradient rim of the theme's colors, a halo of the
/// surface that parts it from the flag beneath, and a soft shadow.
class BubbleCountryFlag extends HookConsumerWidget {
  const BubbleCountryFlag({
    required this.serverCountryCode,
    required this.exitCountryCode,
    this.exitOrganization,
    this.size = 16,
    this.radius = 8,
    super.key,
  });

  final String serverCountryCode;
  final String exitCountryCode;
  final String? exitOrganization;
  final double size;

  /// The exit flag's corner radius.
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final direction = Directionality.of(context);
    final s = Theme.of(context).colorScheme;
    final inner = size - 8; // as IPCountryFlag: the flag 8 px smaller than its box
    final bubbleRadius = size * .24;
    final rim = math.max(1.5, size * .04);
    final serverSize = 2 * (bubbleRadius - rim);
    return Semantics(
      label:
          '${t.pages.proxies.ipInfo.exitCountry}: ${exitCountryCode.toUpperCase()}, ${t.pages.proxies.ipInfo.serverCountry}: ${serverCountryCode.toUpperCase()}',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          textDirection: direction,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: countryFlag(exitCountryCode, size: inner, shape: null),
              ),
            ),
            if (exitOrganization != null)
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: OrganisationFlag(organization: exitOrganization!, size: size / 2.5),
              ),
            PositionedDirectional(
              top: 0,
              start: 0,
              child: CustomPaint(
                painter: _SpeechBubble(
                  radius: bubbleRadius,
                  direction: direction,
                  halo: s.surface,
                  rim: [s.primary, s.tertiary],
                  shadow: s.shadow,
                ),
                child: SizedBox.square(
                  dimension: _SpeechBubble.extent(bubbleRadius),
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Padding(
                      padding: EdgeInsets.all(rim),
                      child: ClipOval(child: countryFlag(serverCountryCode, size: serverSize, shape: null)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round speech bubble of [radius] at the top-start of its box, its tail pointing to the
/// bottom-end corner. Drawn as: a soft shadow, a halo of [halo], then a fill of the [rim] gradient
/// that the flag on it leaves as a ring.
class _SpeechBubble extends CustomPainter {
  const _SpeechBubble({
    required this.radius,
    required this.direction,
    required this.halo,
    required this.rim,
    required this.shadow,
  });

  final double radius;
  final TextDirection direction;
  final Color halo;
  final List<Color> rim;
  final Color shadow;

  /// How far the tail's tip reaches from the bubble's center, in radii, along the diagonal.
  static const _tail = 1.5;

  /// The side of the square box the bubble and its tail fill.
  static double extent(double radius) => radius * (1 + _tail * math.sqrt1_2) + 1;

  Path _shape(Size size) {
    final ltr = direction == TextDirection.ltr;
    // laid out left to right, then mirrored for a right-to-left text
    double x(double v) => ltr ? v : size.width - v;
    final center = Offset(radius, radius);
    Offset onCircle(double degrees, double distance) {
      final a = degrees * math.pi / 180;
      final p = center + Offset(math.cos(a), math.sin(a)) * distance;
      return Offset(x(p.dx), p.dy);
    }

    final circle = Path()..addOval(Rect.fromCircle(center: Offset(x(radius), radius), radius: radius));
    final tail = Path()
      ..addPolygon([onCircle(18, radius * .9), onCircle(45, radius * _tail), onCircle(72, radius * .9)], true);
    return Path.combine(PathOperation.union, circle, tail);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _shape(size);
    canvas.drawShadow(path, shadow.withValues(alpha: .6), 2, false);
    canvas.drawPath(
      path,
      Paint()
        ..color = halo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: AlignmentDirectional.topStart.resolve(direction),
          end: AlignmentDirectional.bottomEnd.resolve(direction),
          colors: rim,
        ).createShader(Offset.zero & size)
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_SpeechBubble old) =>
      old.radius != radius ||
      old.direction != direction ||
      old.halo != halo ||
      old.shadow != shadow ||
      old.rim.length != rim.length ||
      [for (var i = 0; i < rim.length; i++) old.rim[i] != rim[i]].any((changed) => changed);
}

/// Two countries in one flag, as [IPCountryFlag] draws one: [serverCountryCode], where the proxy's
/// server is, in the top-start triangle, and [exitCountryCode], where it exits, in the bottom-end
/// one, parted along the diagonal by a thin line of the surface. Each half wears its network's
/// logo in its own corner: the server's at the top, the exit's at the bottom, as the single flag
/// wears the exit's (#2837).
class SplitCountryFlag extends HookConsumerWidget {
  const SplitCountryFlag({
    required this.serverCountryCode,
    required this.exitCountryCode,
    this.serverOrganization,
    this.exitOrganization,
    this.size = 16,
    this.radius = 8,
    super.key,
  });

  final String serverCountryCode;
  final String exitCountryCode;
  final String? serverOrganization;
  final String? exitOrganization;
  final double size;

  /// The flag's corner radius.
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final direction = Directionality.of(context);
    final inner = size - 8;
    final badge = size / 2.5;
    return Semantics(
      label:
          '${t.pages.proxies.ipInfo.serverCountry}: ${serverCountryCode.toUpperCase()}, ${t.pages.proxies.ipInfo.exitCountry}: ${exitCountryCode.toUpperCase()}',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          textDirection: direction,
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: SizedBox.square(
                dimension: inner,
                child: Stack(
                  children: [
                    // the exit's whole, the server's half over it: one path clip a row, not two
                    // (the rounded-rect clip above keeps the corners, as IPCountryFlag's does)
                    countryFlag(exitCountryCode, size: inner, shape: null),
                    ClipPath(
                      clipper: _ServerHalf(direction: direction),
                      child: countryFlag(serverCountryCode, size: inner, shape: null),
                    ),
                    CustomPaint(
                      size: Size.square(inner),
                      painter: _FlagDiagonal(color: Theme.of(context).colorScheme.surface, direction: direction),
                    ),
                  ],
                ),
              ),
            ),
            if (serverOrganization != null)
              PositionedDirectional(
                top: 0,
                start: 0,
                child: OrganisationFlag(organization: serverOrganization!, size: badge),
              ),
            if (exitOrganization != null)
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: OrganisationFlag(organization: exitOrganization!, size: badge),
              ),
          ],
        ),
      ),
    );
  }
}

/// The server's half of a square flag: the top-start triangle the diagonal from its top-end to
/// its bottom-start corner leaves. The exit's flag is drawn whole beneath it.
class _ServerHalf extends CustomClipper<Path> {
  const _ServerHalf({required this.direction});

  final TextDirection direction;

  @override
  Path getClip(Size size) {
    final ltr = direction == TextDirection.ltr;
    return Path()..addPolygon([
      Offset(ltr ? 0 : size.width, 0), // top-start
      Offset(ltr ? size.width : 0, 0), // top-end
      Offset(ltr ? 0 : size.width, size.height), // bottom-start
    ], true);
  }

  @override
  bool shouldReclip(_ServerHalf oldClipper) => oldClipper.direction != direction;
}

class _FlagDiagonal extends CustomPainter {
  const _FlagDiagonal({required this.color, required this.direction});

  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final ltr = direction == TextDirection.ltr;
    canvas.drawLine(
      Offset(ltr ? size.width : 0, 0),
      Offset(ltr ? 0 : size.width, size.height),
      Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_FlagDiagonal oldDelegate) => oldDelegate.color != color || oldDelegate.direction != direction;
}

/// The flag of [countryCode] as a [size] square, clipped to [shape] (square when null). Iran shows
/// the lion and sun, which world_flags doesn't have; every other country comes from world_flags,
/// drawn square with its proportions kept; an unknown code shows an empty square.
Widget countryFlag(String countryCode, {double size = 48, ShapeBorder? shape = const CircleBorder()}) {
  final country = WorldCountry.maybeFromCodeShort(countryCode);
  final Widget flag = countryCode.toLowerCase() == "ir"
      ? Assets.images.irShir.svg(width: size, height: size, fit: BoxFit.cover)
      : country == null
      ? SizedBox.square(dimension: size)
      : CountryFlag.simplified(country, height: size, width: size, aspectRatio: 1);
  if (shape == null) return flag;
  // the text direction resolves directional shapes, such as the routing page's BorderRadiusDirectional
  return Builder(
    builder: (context) => ClipPath(
      clipper: ShapeBorderClipper(shape: shape, textDirection: Directionality.maybeOf(context)),
      child: flag,
    ),
  );
}

class OrgIconData {
  /// The provider's logo, a one-color SVG from Simple Icons in the app's assets.
  final String asset;
  final Color color;

  const OrgIconData(this.asset, this.color);
}

// Map of organization keywords to icon and color
const Map<String, OrgIconData> organizationData = {
  "cloudflare": OrgIconData("assets/images/orgs/cloudflare.svg", Color(0xFFF38020)),
  "azure": OrgIconData("assets/images/orgs/microsoftazure.svg", Color(0xFF0078D4)),
  "amazon": OrgIconData("assets/images/orgs/amazonaws.svg", Color(0xFF232F3E)),
  "oracle": OrgIconData("assets/images/orgs/oracle.svg", Color(0xFFF80000)),
  "hetzner": OrgIconData("assets/images/orgs/hetzner.svg", Color(0xFFD50C2D)),
  "ovh": OrgIconData("assets/images/orgs/ovh.svg", Color(0xFF123F6D)),
  "fastly": OrgIconData("assets/images/orgs/fastly.svg", Color(0xFFFF282D)),
  "digitalocean": OrgIconData("assets/images/orgs/digitalocean.svg", Color(0xFF0080FF)),
  "alibaba": OrgIconData("assets/images/orgs/alibabacloud.svg", Color(0xFFFF6A00)),
  "google": OrgIconData("assets/images/orgs/googlecloud.svg", Color(0xFF4285F4)),
  "starlink": OrgIconData("assets/images/orgs/satellite.svg", Color(0xFF000000)),
};

class OrganisationFlag extends HookConsumerWidget {
  const OrganisationFlag({required this.organization, this.size = 24, super.key});

  final String organization;
  final double size;

  // Function to create flag widget with icon and color
  Widget getFlagWidget({
    required Widget widget,
    required String organization,
    required double size,
    required String label,
    required Color color,
  }) {
    return Semantics(
      label: "$label $organization",
      child: Container(
        width: size,
        height: size,

        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(100)),
        // padding: const ,
        child: widget,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    for (final entry in organizationData.entries) {
      if (organization.toLowerCase().contains(entry.key)) {
        return getFlagWidget(
          widget: SvgPicture.asset(
            entry.value.asset,
            width: size - 6,
            height: size - 6,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          color: entry.value.color,
          organization: organization,
          size: size,
          label: t.pages.proxies.ipInfo.organization,
        );
      }
    }

    // Return empty widget if no match is found
    return const SizedBox.shrink();
  }
}
