import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

/// The system's light and dark color schemes: Android's dynamic colors (Material You), or on desktop the
/// accent color. Null where the system has none (Android before 12, iOS, web).
typedef SystemColorSchemes = ({ColorScheme light, ColorScheme dark});

/// The system's color schemes, asked once.
///
/// Bootstrap waits for it before `runApp`, so the app's first frame already has the system's colors.
/// `DynamicColorBuilder` asked only after the first build, and the app showed the default blue theme until
/// the answer came, now that the native splash goes right after the first frame (#2862). If the answer is
/// late, the app starts with the default colors and takes the system's when it comes, as before.
final systemColorSchemesProvider = FutureProvider<SystemColorSchemes?>((ref) => readSystemColorSchemes());

/// Reads the schemes as `DynamicColorBuilder` does: the core palette first, then the accent color.
Future<SystemColorSchemes?> readSystemColorSchemes() async {
  try {
    final palette = await _androidCorePalette();
    if (palette != null) {
      return (light: palette.toColorScheme(), dark: palette.toColorScheme(brightness: Brightness.dark));
    }
  } on PlatformException {
    // no core palette on this system; the accent color may still be there
  }
  try {
    final accent = await DynamicColorPlugin.getAccentColor();
    if (accent != null) {
      return (
        light: ColorScheme.fromSeed(seedColor: accent),
        dark: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
      );
    }
  } on PlatformException {
    // no accent color either: the app's own colors
  }
  return null;
}

/// Android's core palette, as [DynamicColorPlugin.getCorePalette] reads it.
///
/// The channel decodes the palette as `List<Object?>`. dynamic_color 2.1.0 passes that list to
/// [CorePalette.fromList], which takes `List<int>`, so the cast throws and the app never gets the
/// system colors.
Future<CorePalette?> _androidCorePalette() async {
  final result = await DynamicColorPlugin.channel.invokeMethod(DynamicColorPlugin.methodName);
  if (result is! List) return null;
  return CorePalette.fromList(List<int>.from(result));
}
