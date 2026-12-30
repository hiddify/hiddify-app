# Appearance: palettes, translucent surfaces, auto by time

Settings → General holds four appearance choices, all persisted in
shared preferences and applied without a restart:

- **Theme mode** (`AppThemeMode` in `lib/core/theme/app_theme_mode.dart`):
  system, light, dark, black (true-black surfaces), and **auto by time of
  day**. Auto resolves against the local clock in `App`
  (`lib/features/app/widget/app.dart`): light from a chosen hour (default
  07:00) to a chosen hour (default 19:00), dark otherwise. The decision is
  the pure `isDarkByTime` in `lib/core/theme/auto_time.dart`; a timer sleeps
  until `nextTimeBoundary` and an `AppLifecycleListener` re-checks on
  resume, so a phone left overnight wakes in the right theme. The boundary
  hours are editable in Settings while auto mode is on
  (`AutoTimeHoursTiles`); a window wrapping past midnight works, and equal
  hours mean always light.
- **Color palette** (`AppPalette` in `lib/core/theme/app_palette.dart`):
  system colors (Material You / desktop accent, via
  `system_color_schemes.dart`), Hiddify blue, Ocean, Aurora, Sunset, Rose,
  Forest, Lavender and Sand. Each non-system palette seeds a full Material 3
  scheme, so it composes with every theme mode including black. The picker
  shows a swatch per palette (`PalettePrefTile`).
- **Translucent surfaces** (`GlassIntensity` in `lib/core/theme/glass.dart`):
  off / subtle (default) / full. `AppTheme._theme` builds both brightnesses
  from one place: translucent card, dialog, sheet, menu and bar colors,
  hairline edges, larger radii, quiet (zero) elevation. `AppBackground`
  paints a static palette-tinted wash behind the screens for the surfaces
  to sit on; scaffolds are transparent while it is on. `GlassSurface`
  adds real backdrop blur, and is used only on floating chrome (the
  navigation bar and rail) — never on list items, where a blur per row
  would cost frames. It goes opaque when the platform asks for reduced
  transparency effects (`disableAnimations` / `highContrast`).

## Rules and pitfalls

- Preference keys (`theme_mode`, `theme_palette`, `glass_intensity`,
  `auto_light_from_hour`, `auto_dark_from_hour`) live in
  `lib/core/theme/theme_preferences.dart`; unknown persisted values fall
  back to defaults instead of throwing.
- `AppThemeMode.autoTime.flutterThemeMode` is only a placeholder; `App`
  computes the effective `ThemeMode` from the clock. Cupertino brightness
  falls back to the system value for auto mode.
- Text contrast comes from the generated schemes; the palette tests assert
  a minimum contrast ratio for every palette in both brightnesses
  (`test/core/theme/appearance_test.dart`).
- New user-facing strings are translation keys under
  `pages.settings.general` (`palettes`, `glass`, `glassLevels`,
  `themeModes.autoTime`, `autoLightFrom`, `autoDarkFrom`) in all locales.
