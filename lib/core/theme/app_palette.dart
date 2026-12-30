import 'package:hiddify/core/localization/translations.dart';
import 'package:material_ui/material_ui.dart';

/// A named color palette. [system] follows the device colors (Material You /
/// desktop accent) when the platform offers them; the rest seed a full
/// Material 3 scheme from one hue, so every palette works in light, dark and
/// black mode alike.
enum AppPalette {
  system(null, Color(0xFF5B8DEF)),
  hiddify(Color(0xFF293CA0), Color(0xFF293CA0)),
  ocean(Color(0xFF0277BD), Color(0xFF29B6F6)),
  aurora(Color(0xFF00897B), Color(0xFF26C6DA)),
  sunset(Color(0xFFE65100), Color(0xFFFF8A65)),
  rose(Color(0xFFC2185B), Color(0xFFF48FB1)),
  forest(Color(0xFF2E7D32), Color(0xFF81C784)),
  lavender(Color(0xFF6A5ACD), Color(0xFFB39DDB)),
  sand(Color(0xFF8D6E63), Color(0xFFD7CCC8));

  const AppPalette(this.seed, this.swatch);

  /// Seed for [ColorScheme.fromSeed]; null for [system].
  final Color? seed;

  /// The dot shown in the picker.
  final Color swatch;

  String present(TranslationsEn t) => switch (this) {
    system => t.pages.settings.general.palettes.system,
    hiddify => t.pages.settings.general.palettes.hiddify,
    ocean => t.pages.settings.general.palettes.ocean,
    aurora => t.pages.settings.general.palettes.aurora,
    sunset => t.pages.settings.general.palettes.sunset,
    rose => t.pages.settings.general.palettes.rose,
    forest => t.pages.settings.general.palettes.forest,
    lavender => t.pages.settings.general.palettes.lavender,
    sand => t.pages.settings.general.palettes.sand,
  };

  /// The scheme for [brightness]; [systemScheme] is used only by [system],
  /// falling back to the app blue where the platform has no colors.
  ColorScheme scheme(Brightness brightness, ColorScheme? systemScheme) {
    if (this == system && systemScheme != null) return systemScheme;
    return ColorScheme.fromSeed(seedColor: seed ?? hiddify.seed!, brightness: brightness);
  }
}
