import 'package:hiddify/core/localization/translations.dart';
import 'package:material_ui/material_ui.dart';

enum AppThemeMode {
  system,
  light,
  dark,
  black,
  autoTime;

  String present(TranslationsEn t) => switch (this) {
    system => t.pages.settings.general.themeModes.system,
    light => t.pages.settings.general.themeModes.light,
    dark => t.pages.settings.general.themeModes.dark,
    black => t.pages.settings.general.themeModes.black,
    autoTime => t.pages.settings.general.themeModes.autoTime,
  };

  ThemeMode get flutterThemeMode => switch (this) {
    system => ThemeMode.system,
    light => ThemeMode.light,
    dark => ThemeMode.dark,
    black => ThemeMode.dark,
    // resolved against the clock in App; system is only a placeholder
    autoTime => ThemeMode.system,
  };

  bool get trueBlack => this == black;
}
