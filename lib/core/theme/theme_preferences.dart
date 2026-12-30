import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/app_palette.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/glass.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_preferences.g.dart';

@Riverpod(keepAlive: true)
class ThemePreferences extends _$ThemePreferences {
  @override
  AppThemeMode build() {
    final persisted = ref.watch(sharedPreferencesProvider).requireValue.getString("theme_mode");
    if (persisted == null) return AppThemeMode.system;
    return AppThemeMode.values.byName(persisted);
  }

  Future<void> changeThemeMode(AppThemeMode value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).requireValue.setString("theme_mode", value.name);
  }
}

@Riverpod(keepAlive: true)
class PalettePreferences extends _$PalettePreferences {
  @override
  AppPalette build() {
    final persisted = ref.watch(sharedPreferencesProvider).requireValue.getString("theme_palette");
    if (persisted == null) return AppPalette.system;
    return AppPalette.values.asNameMap()[persisted] ?? AppPalette.system;
  }

  Future<void> change(AppPalette value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).requireValue.setString("theme_palette", value.name);
  }
}

@Riverpod(keepAlive: true)
class GlassPreferences extends _$GlassPreferences {
  @override
  GlassIntensity build() {
    final persisted = ref.watch(sharedPreferencesProvider).requireValue.getString("glass_intensity");
    if (persisted == null) return GlassIntensity.subtle;
    return GlassIntensity.values.asNameMap()[persisted] ?? GlassIntensity.subtle;
  }

  Future<void> change(GlassIntensity value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).requireValue.setString("glass_intensity", value.name);
  }
}

/// The hours bounding the auto-by-time mode: light from [lightFromHour],
/// dark from [darkFromHour] (local clock, whole hours).
typedef AutoTimeHours = ({int lightFromHour, int darkFromHour});

@Riverpod(keepAlive: true)
class AutoTimePreferences extends _$AutoTimePreferences {
  @override
  AutoTimeHours build() {
    final prefs = ref.watch(sharedPreferencesProvider).requireValue;
    return (
      lightFromHour: prefs.getInt("auto_light_from_hour") ?? 7,
      darkFromHour: prefs.getInt("auto_dark_from_hour") ?? 19,
    );
  }

  Future<void> change({int? lightFromHour, int? darkFromHour}) async {
    state = (lightFromHour: lightFromHour ?? state.lightFromHour, darkFromHour: darkFromHour ?? state.darkFromHour);
    final prefs = ref.read(sharedPreferencesProvider).requireValue;
    await prefs.setInt("auto_light_from_hour", state.lightFromHour);
    await prefs.setInt("auto_dark_from_hour", state.darkFromHour);
  }
}
