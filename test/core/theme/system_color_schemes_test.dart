import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/system_color_schemes.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// 5 tonal palettes of 13 tones each, as Android sends them
const _green = 0xFF2E7D32;
final _palette = List<int>.filled(5 * 13, _green);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall call) reply) {
    messenger.setMockMethodCallHandler(DynamicColorPlugin.channel, (call) async => reply(call));
  }

  tearDown(() => messenger.setMockMethodCallHandler(DynamicColorPlugin.channel, null));

  test('the schemes come from the Android core palette', () async {
    answer((call) => call.method == DynamicColorPlugin.methodName ? _palette : null);
    final palette = CorePalette.fromList(_palette);
    final schemes = await readSystemColorSchemes();
    expect(schemes!.light, palette.toColorScheme());
    expect(schemes.dark, palette.toColorScheme(brightness: Brightness.dark));
  });

  test('without a core palette the accent color seeds them', () async {
    answer((call) {
      if (call.method == DynamicColorPlugin.methodName) throw PlatformException(code: 'unsupported');
      return _green;
    });
    final schemes = await readSystemColorSchemes();
    expect(schemes!.light, ColorScheme.fromSeed(seedColor: const Color(_green)));
    expect(schemes.dark, ColorScheme.fromSeed(seedColor: const Color(_green), brightness: Brightness.dark));
  });

  test('a system without dynamic colors keeps the app colors', () async {
    answer((_) => null);
    expect(await readSystemColorSchemes(), isNull);
  });

  // bootstrap waits for the provider before runApp: the app's first build must then read the system's
  // colors at once, not the default blue that DynamicColorBuilder gave until the platform answered (#2862)
  test('once awaited, the first build already has the system colors', () async {
    answer((call) => call.method == DynamicColorPlugin.methodName ? _palette : null);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(systemColorSchemesProvider.future, (_, _) {});
    await subscription.read();
    subscription.close();

    final systemColors = container.read(systemColorSchemesProvider).value;
    final theme = AppTheme(AppThemeMode.light, 'Roboto').lightTheme(systemColors?.light);
    final palette = CorePalette.fromList(_palette);
    expect(theme.colorScheme.primary, palette.toColorScheme().primary);
    final blue = AppTheme(AppThemeMode.light, 'Roboto').lightTheme(null).colorScheme.primary;
    expect(theme.colorScheme.primary, isNot(blue));
  });
}
