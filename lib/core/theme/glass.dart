import 'dart:ui' as ui;

import 'package:hiddify/core/localization/translations.dart';
import 'package:material_ui/material_ui.dart';

/// How translucent the surfaces are. [off] is the classic opaque look;
/// [subtle] frosts cards and bars lightly; [full] leans in with more see-
/// through surfaces and blur on the floating chrome.
enum GlassIntensity {
  off,
  subtle,
  full;

  String present(TranslationsEn t) => switch (this) {
    off => t.pages.settings.general.glassLevels.off,
    subtle => t.pages.settings.general.glassLevels.subtle,
    full => t.pages.settings.general.glassLevels.full,
  };

  bool get enabled => this != off;

  /// Opacity of card-like surfaces.
  double get surfaceAlpha => switch (this) {
    off => 1,
    subtle => 0.82,
    full => 0.66,
  };

  /// Opacity of bars and sheets (they sit over scrolling content).
  double get chromeAlpha => switch (this) {
    off => 1,
    subtle => 0.88,
    full => 0.74,
  };

  /// Backdrop blur sigma for floating chrome; list items never blur.
  double get blur => switch (this) {
    off => 0,
    subtle => 10,
    full => 18,
  };

  double get radius => switch (this) {
    off => 16,
    subtle => 20,
    full => 24,
  };
}

/// The resolved glass values for the current theme, carried as an extension
/// so widgets can ask instead of recomputing alphas.
class GlassTheme extends ThemeExtension<GlassTheme> {
  const GlassTheme({required this.intensity, required this.surface, required this.chrome, required this.edge});

  factory GlassTheme.of(ColorScheme scheme, GlassIntensity intensity) {
    final dark = scheme.brightness == Brightness.dark;
    // A hairline of light along the edge: white in dark mode, the outline
    // color in light mode, both faint.
    final edge = dark
        ? Colors.white.withValues(alpha: intensity.enabled ? 0.14 : 0.06)
        : scheme.outlineVariant.withValues(alpha: intensity.enabled ? 0.7 : 0.4);
    return GlassTheme(
      intensity: intensity,
      surface: scheme.surfaceContainerLow.withValues(alpha: intensity.surfaceAlpha),
      chrome: scheme.surface.withValues(alpha: intensity.chromeAlpha),
      edge: edge,
    );
  }

  final GlassIntensity intensity;
  final Color surface;
  final Color chrome;
  final Color edge;

  BorderSide get borderSide => BorderSide(color: edge);
  BorderRadius get borderRadius => BorderRadius.circular(intensity.radius);

  static GlassTheme ofContext(BuildContext context) =>
      Theme.of(context).extension<GlassTheme>() ?? GlassTheme.of(Theme.of(context).colorScheme, GlassIntensity.off);

  @override
  GlassTheme copyWith({GlassIntensity? intensity, Color? surface, Color? chrome, Color? edge}) => GlassTheme(
    intensity: intensity ?? this.intensity,
    surface: surface ?? this.surface,
    chrome: chrome ?? this.chrome,
    edge: edge ?? this.edge,
  );

  @override
  GlassTheme lerp(covariant GlassTheme? other, double t) {
    if (other is! GlassTheme) return this;
    return GlassTheme(
      intensity: t < 0.5 ? intensity : other.intensity,
      surface: Color.lerp(surface, other.surface, t)!,
      chrome: Color.lerp(chrome, other.chrome, t)!,
      edge: Color.lerp(edge, other.edge, t)!,
    );
  }
}

/// A frosted panel: blurred backdrop, translucent fill, hairline edge.
/// For floating chrome (bars, sheets, dialogs) — not list items, where a
/// blur per row would cost real frames. Honors the platform's reduce-
/// transparency / disable-animations accessibility flags by going opaque.
class GlassSurface extends StatelessWidget {
  const GlassSurface({super.key, required this.child, this.radius, this.color});

  final Widget child;
  final BorderRadius? radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final glass = GlassTheme.ofContext(context);
    final media = MediaQuery.of(context);
    final reduce = media.disableAnimations || media.highContrast;
    final r = radius ?? glass.borderRadius;
    final fill = color ?? glass.chrome;
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: reduce || !glass.intensity.enabled ? fill.withValues(alpha: 1) : fill,
        borderRadius: r,
        border: Border.all(color: glass.edge),
      ),
      child: child,
    );
    if (reduce || !glass.intensity.enabled) return panel;
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: glass.intensity.blur, sigmaY: glass.intensity.blur),
        child: panel,
      ),
    );
  }
}

/// The soft color wash behind every screen: two palette-tinted glows over
/// the surface color, so translucent surfaces have something to refract.
/// Static (no animation) and cheap: one gradient, two radial washes.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final glass = GlassTheme.ofContext(context);
    if (!glass.intensity.enabled) return ColoredBox(color: theme.scaffoldBackgroundColor, child: child);
    final dark = scheme.brightness == Brightness.dark;
    final strength = glass.intensity == GlassIntensity.full ? 0.32 : 0.2;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(scheme.primary.withValues(alpha: strength * (dark ? 0.7 : 0.45)), scheme.surface),
            scheme.surface,
            Color.alphaBlend(scheme.tertiary.withValues(alpha: strength * (dark ? 0.6 : 0.4)), scheme.surface),
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: child,
    );
  }
}
