import 'package:hiddify/core/analytics/analytics_controller.dart';
import 'package:hiddify/core/localization/locale_extensions.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/app_palette.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/glass.dart';
import 'package:hiddify/core/theme/theme_preferences.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class LocalePrefTile extends ConsumerWidget {
  const LocalePrefTile({super.key, this.onChanged});

  /// Called after the user picks a language (not on reset).
  final ValueChanged<AppLocale>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final locale = ref.watch(localePreferencesProvider);
    return ListTile(
      title: Text(t.pages.settings.general.locale),
      subtitle: Text(locale.localeName),
      leading: const Icon(Icons.translate_rounded),
      trailing: _localeFlag(locale, size: 40),
      onTap: () async {
        final selectedLocale = await ref
            .read(dialogNotifierProvider.notifier)
            .showSettingPicker<AppLocale>(
              title: t.pages.settings.general.locale,
              selected: locale,
              onReset: () => ref.read(localePreferencesProvider.notifier).changeLocale(AppLocale.en),
              options: _localeOrder,
              getTitle: (e) => e.localeName,
              getSecondary: _localeFlag,
            );
        if (selectedLocale != null) {
          await ref.read(localePreferencesProvider.notifier).changeLocale(selectedLocale);
          onChanged?.call(selectedLocale);
        }
      },
    );
  }
}

/// English first, Persian second, then the rest as declared.
final _localeOrder = [
  AppLocale.en,
  AppLocale.fa,
  ...AppLocale.values.where((e) => e != AppLocale.en && e != AppLocale.fa),
];

/// The language's flag (Persian's with the lion and sun); none for a language without one.
Widget? _localeFlag(AppLocale locale, {double size = 32}) =>
    locale.flagCountryCode.isEmpty ? null : IPCountryFlag(countryCode: locale.flagCountryCode, size: size);

class EnableAnalyticsPrefTile extends ConsumerWidget {
  const EnableAnalyticsPrefTile({super.key, this.onChanged});

  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final enabled = ref.watch(analyticsControllerProvider).requireValue;

    return SwitchListTile.adaptive(
      title: Text(t.pages.settings.general.enableAnalytics),
      subtitle: Text(t.pages.settings.general.enableAnalyticsMsg, style: Theme.of(context).textTheme.bodySmall),
      secondary: const Icon(Icons.analytics_rounded),
      value: enabled,
      onChanged: (value) async {
        if (onChanged != null) {
          return onChanged!(value);
        }
        if (enabled) {
          await ref.read(analyticsControllerProvider.notifier).disableAnalytics();
        } else {
          await ref.read(analyticsControllerProvider.notifier).enableAnalytics();
        }
      },
    );
  }
}

class ThemeModePrefTile extends ConsumerWidget {
  const ThemeModePrefTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final themeMode = ref.watch(themePreferencesProvider);

    return ListTile(
      title: Text(t.pages.settings.general.themeMode),
      subtitle: Text(themeMode.present(t)),
      leading: Icon(switch (ref.watch(themePreferencesProvider)) {
        AppThemeMode.system => Icons.auto_awesome_rounded,
        AppThemeMode.light => Icons.light_mode_rounded,
        AppThemeMode.dark => Icons.dark_mode_rounded,
        AppThemeMode.black => Icons.contrast_rounded,
        AppThemeMode.autoTime => Icons.schedule_rounded,
      }),
      onTap: () async {
        final selectedThemeMode = await ref
            .read(dialogNotifierProvider.notifier)
            .showSettingPicker<AppThemeMode>(
              title: t.pages.settings.general.themeMode,
              selected: themeMode,
              onReset: () => ref.read(themePreferencesProvider.notifier).changeThemeMode(AppThemeMode.system),
              options: AppThemeMode.values,
              getTitle: (e) => e.present(t),
            );
        if (selectedThemeMode != null) {
          await ref.read(themePreferencesProvider.notifier).changeThemeMode(selectedThemeMode);
        }
      },
    );
  }
}

class ClosingPrefTile extends ConsumerWidget {
  const ClosingPrefTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final action = ref.watch(Preferences.actionAtClose);

    return ListTile(
      title: Text(t.pages.settings.general.actionAtClosing),
      subtitle: Text(action.present(t)),
      leading: const Icon(Icons.logout_rounded),
      onTap: () async {
        final selectedAction = await ref.read(dialogNotifierProvider.notifier).showActionAtClosing(selected: action);
        if (selectedAction != null) {
          await ref.read(Preferences.actionAtClose.notifier).update(selectedAction);
        }
      },
    );
  }
}

class PalettePrefTile extends ConsumerWidget {
  const PalettePrefTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final palette = ref.watch(palettePreferencesProvider);
    return ListTile(
      title: Text(t.pages.settings.general.palette),
      subtitle: Text(palette.present(t)),
      leading: const Icon(Icons.palette_rounded),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final p in AppPalette.values.skip(1).take(5))
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4),
              child: CircleAvatar(radius: 7, backgroundColor: p.swatch),
            ),
        ],
      ),
      onTap: () async {
        final selected = await ref
            .read(dialogNotifierProvider.notifier)
            .showSettingPicker<AppPalette>(
              title: t.pages.settings.general.palette,
              selected: palette,
              onReset: () => ref.read(palettePreferencesProvider.notifier).change(AppPalette.system),
              options: AppPalette.values,
              getTitle: (e) => e.present(t),
              getSecondary: (e) => CircleAvatar(radius: 11, backgroundColor: e.swatch),
            );
        if (selected != null) await ref.read(palettePreferencesProvider.notifier).change(selected);
      },
    );
  }
}

class GlassPrefTile extends ConsumerWidget {
  const GlassPrefTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final glass = ref.watch(glassPreferencesProvider);
    return ListTile(
      title: Text(t.pages.settings.general.glass),
      subtitle: Text('${glass.present(t)} — ${t.pages.settings.general.glassMsg}'),
      leading: const Icon(Icons.blur_on_rounded),
      onTap: () async {
        final selected = await ref
            .read(dialogNotifierProvider.notifier)
            .showSettingPicker<GlassIntensity>(
              title: t.pages.settings.general.glass,
              selected: glass,
              onReset: () => ref.read(glassPreferencesProvider.notifier).change(GlassIntensity.subtle),
              options: GlassIntensity.values,
              getTitle: (e) => e.present(t),
            );
        if (selected != null) await ref.read(glassPreferencesProvider.notifier).change(selected);
      },
    );
  }
}

/// The two boundary hours of the auto-by-time mode; shown only in that mode.
class AutoTimeHoursTiles extends ConsumerWidget {
  const AutoTimeHoursTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    if (ref.watch(themePreferencesProvider) != AppThemeMode.autoTime) return const SizedBox.shrink();
    final hours = ref.watch(autoTimePreferencesProvider);
    String fmt(int h) => '${h.toString().padLeft(2, '0')}:00';
    Future<void> pick({required bool light}) async {
      final selected = await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingPicker<int>(
            title: light ? t.pages.settings.general.autoLightFrom : t.pages.settings.general.autoDarkFrom,
            selected: light ? hours.lightFromHour : hours.darkFromHour,
            options: List.generate(24, (i) => i),
            getTitle: fmt,
          );
      if (selected == null) return;
      await ref
          .read(autoTimePreferencesProvider.notifier)
          .change(lightFromHour: light ? selected : null, darkFromHour: light ? null : selected);
    }

    return Column(
      children: [
        ListTile(
          title: Text(t.pages.settings.general.autoLightFrom),
          subtitle: Text(fmt(hours.lightFromHour)),
          leading: const Icon(Icons.wb_sunny_rounded),
          onTap: () => pick(light: true),
        ),
        ListTile(
          title: Text(t.pages.settings.general.autoDarkFrom),
          subtitle: Text(fmt(hours.darkFromHour)),
          leading: const Icon(Icons.nightlight_round),
          onTap: () => pick(light: false),
        ),
      ],
    );
  }
}
