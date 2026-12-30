import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:hiddify/core/theme/app_palette.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/glass.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme(this.mode, this.fontFamily, {this.palette = AppPalette.system, this.glass = GlassIntensity.subtle});
  final AppThemeMode mode;
  final String? fontFamily;
  final AppPalette palette;
  final GlassIntensity glass;

  /// Fonts tried, before the system's, for what a style's own font has no glyph for: the app's font,
  /// so Persian in a text with another font (monospace) is still Shabnam, then the flag font, so a
  /// flag emoji is the same on every platform and Iran's is the lion and sun. Its line box fits in
  /// the app font's: a flag does not make a line taller.
  static final List<String> fontFamilyFallback = fontFamilyFallbackFor(
    apple: PlatformUtils.isIOS || PlatformUtils.isMacOS,
  );

  /// [fontFamilyFallback] with the flag font the platform draws: iOS and macOS need the flags in
  /// another table, which puts them too high on Windows (tool/emoji_sbix). A browser on an Apple
  /// device draws as the other platforms do.
  @visibleForTesting
  static List<String> fontFamilyFallbackFor({required bool apple}) => [
    FontFamily.hiddify,
    if (apple) FontFamily.emojiApple else FontFamily.emoji,
  ];

  ThemeData lightTheme(ColorScheme? lightColorScheme) => _theme(palette.scheme(Brightness.light, lightColorScheme));

  ThemeData darkTheme(ColorScheme? darkColorScheme) {
    var scheme = palette.scheme(Brightness.dark, darkColorScheme);
    if (mode.trueBlack) {
      scheme = scheme.copyWith(surface: Colors.black, surfaceContainerLow: const Color(0xFF0A0A0A));
    }
    return _theme(scheme);
  }

  /// One builder for both brightnesses: soft translucent surfaces, hairline
  /// edges, generous radii, quiet shadows. Blur itself lives in the chrome
  /// widgets (GlassSurface); here surfaces only carry the translucency.
  ThemeData _theme(ColorScheme scheme) {
    final g = GlassTheme.of(scheme, glass);
    final radius = BorderRadius.circular(glass.radius);
    final shape = RoundedRectangleBorder(borderRadius: radius, side: g.borderSide);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // the wash behind the screens is painted by AppBackground
      scaffoldBackgroundColor: glass.enabled ? Colors.transparent : scheme.surface,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      extensions: <ThemeExtension<dynamic>>{ConnectionButtonTheme.light, g},
      cardTheme: CardThemeData(
        color: g.surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: shape,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: glass.enabled ? Colors.transparent : scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: g.chrome,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: scheme.primaryContainer.withValues(alpha: 0.75),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: g.chrome,
        indicatorColor: scheme.primaryContainer.withValues(alpha: 0.75),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: g.chrome,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(glass.radius + 4), side: g.borderSide),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: g.chrome,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(glass.radius + 4)),
          side: g.borderSide,
        ),
        showDragHandle: true,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: g.chrome,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: shape,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface.withValues(alpha: 0.92),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: g.surface,
        side: g.borderSide,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        iconColor: scheme.onSurfaceVariant,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: g.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: g.borderSide),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: g.borderSide),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          side: g.borderSide,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
      dividerTheme: DividerThemeData(color: g.edge, thickness: 0.7, space: 1),
      sliderTheme: SliderThemeData(
        trackHeight: 5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      switchTheme: SwitchThemeData(trackOutlineColor: WidgetStatePropertyAll(g.edge)),
    );
  }

  CupertinoThemeData cupertinoThemeData(bool sysDark, ColorScheme? lightColorScheme, ColorScheme? darkColorScheme) {
    final bool isDark = switch (mode) {
      AppThemeMode.system => sysDark,
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
      AppThemeMode.black => true,
      // App resolves the clock before building; sysDark is the fallback here
      AppThemeMode.autoTime => sysDark,
    };
    final def = CupertinoThemeData(brightness: isDark ? Brightness.dark : Brightness.light);
    // final def = CupertinoThemeData(brightness: Brightness.dark);

    // return def;
    TextStyle withFonts(TextStyle style) =>
        style.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback);
    final defaultMaterialTheme = isDark ? darkTheme(darkColorScheme) : lightTheme(lightColorScheme);
    return MaterialBasedCupertinoThemeData(
      materialTheme: defaultMaterialTheme.copyWith(
        cupertinoOverrideTheme: def.copyWith(
          textTheme: CupertinoTextThemeData(
            textStyle: withFonts(def.textTheme.textStyle),
            actionTextStyle: withFonts(def.textTheme.actionTextStyle),
            navActionTextStyle: withFonts(def.textTheme.navActionTextStyle),
            navTitleTextStyle: withFonts(def.textTheme.navTitleTextStyle),
            navLargeTitleTextStyle: withFonts(def.textTheme.navLargeTitleTextStyle),
            pickerTextStyle: withFonts(def.textTheme.pickerTextStyle),
            dateTimePickerTextStyle: withFonts(def.textTheme.dateTimePickerTextStyle),
            tabLabelTextStyle: withFonts(def.textTheme.tabLabelTextStyle),
          ).copyWith(),
          barBackgroundColor: def.barBackgroundColor,
          scaffoldBackgroundColor: def.scaffoldBackgroundColor,
        ),
      ),
    );
  }
}
