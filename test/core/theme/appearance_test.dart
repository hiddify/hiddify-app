import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/theme/app_palette.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/auto_time.dart';
import 'package:hiddify/core/theme/glass.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('isDarkByTime', () {
    DateTime at(int h, [int m = 0]) => DateTime(2026, 12, 31, h, m);
    test('day is light, night is dark with the defaults', () {
      expect(isDarkByTime(at(6, 59)), isTrue);
      expect(isDarkByTime(at(7)), isFalse);
      expect(isDarkByTime(at(12)), isFalse);
      expect(isDarkByTime(at(18, 59)), isFalse);
      expect(isDarkByTime(at(19)), isTrue);
      expect(isDarkByTime(at(0)), isTrue);
      expect(isDarkByTime(at(23, 59)), isTrue);
    });
    test('a window wrapping past midnight works', () {
      bool dark(int h) => isDarkByTime(at(h), lightFromHour: 20, darkFromHour: 4);
      expect(dark(20), isFalse);
      expect(dark(23), isFalse);
      expect(dark(3), isFalse);
      expect(dark(4), isTrue);
      expect(dark(12), isTrue);
      expect(dark(19), isTrue);
    });
    test('equal hours are always light', () {
      for (var h = 0; h < 24; h++) {
        expect(isDarkByTime(at(h), lightFromHour: 9, darkFromHour: 9), isFalse);
      }
    });
    test('next boundary is strictly after now and flips the answer', () {
      for (final now in [at(6), at(7), at(12), at(19), at(23, 30), at(0)]) {
        final next = nextTimeBoundary(now);
        expect(next.isAfter(now), isTrue, reason: '$now -> $next');
        expect(isDarkByTime(next.add(const Duration(minutes: 1))), isNot(isDarkByTime(now)));
      }
    });
  });

  group('palettes', () {
    test('every palette builds light and dark schemes with readable text', () {
      for (final palette in AppPalette.values) {
        for (final brightness in Brightness.values) {
          final scheme = palette.scheme(brightness, null);
          expect(scheme.brightness, brightness);
          // onSurface must contrast with surface (WCAG-ish, generous bound)
          final ratio = _contrast(scheme.onSurface, scheme.surface);
          expect(ratio, greaterThan(4.5), reason: '$palette $brightness ratio $ratio');
          final primaryRatio = _contrast(scheme.onPrimary, scheme.primary);
          expect(primaryRatio, greaterThan(3), reason: '$palette $brightness primary $primaryRatio');
        }
      }
    });
    test('system palette uses the system scheme when offered', () {
      const sys = ColorScheme.light(primary: Color(0xFF123456));
      expect(AppPalette.system.scheme(Brightness.light, sys).primary, const Color(0xFF123456));
      // others ignore it
      expect(AppPalette.ocean.scheme(Brightness.light, sys).primary, isNot(const Color(0xFF123456)));
    });
  });

  group('glass theme', () {
    test('intensity orders translucency, blur and radius', () {
      expect(GlassIntensity.off.surfaceAlpha, 1);
      expect(GlassIntensity.subtle.surfaceAlpha, lessThan(1));
      expect(GlassIntensity.full.surfaceAlpha, lessThan(GlassIntensity.subtle.surfaceAlpha));
      expect(GlassIntensity.full.blur, greaterThan(GlassIntensity.subtle.blur));
      expect(GlassIntensity.full.radius, greaterThan(GlassIntensity.off.radius));
    });
    test('app theme carries the glass extension and translucent cards', () {
      final theme = AppTheme(AppThemeMode.light, null, palette: AppPalette.aurora, glass: GlassIntensity.full);
      final light = theme.lightTheme(null);
      expect(light.extension<GlassTheme>()?.intensity, GlassIntensity.full);
      expect(light.cardTheme.color!.a, lessThan(1));
      expect(light.scaffoldBackgroundColor, Colors.transparent);
      final off = AppTheme(AppThemeMode.light, null, glass: GlassIntensity.off).lightTheme(null);
      expect(off.cardTheme.color!.a, 1);
      expect(off.scaffoldBackgroundColor, isNot(Colors.transparent));
    });
    test('black mode keeps a black surface under every palette', () {
      for (final palette in AppPalette.values) {
        final dark = AppTheme(AppThemeMode.black, null, palette: palette).darkTheme(null);
        expect(dark.colorScheme.surface, Colors.black, reason: '$palette');
      }
    });
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
