import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/auto_start/notifier/auto_start_notifier.dart';
import 'package:hiddify/features/auto_start/widget/auto_start_tile.dart';
import 'package:hiddify/features/settings/overview/sections/inbound_options_page.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AutoStart extends AutoStartNotifier {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> enable() async => state = const AsyncData(true);

  @override
  Future<void> disable() async => state = const AsyncData(false);
}

class _Interface implements CoreInterface {
  @override
  bool get killSwitchBySystem => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Core implements HiddifyCoreService {
  @override
  CoreInterface get core => _Interface();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The Inbound page offers "Start at login" in router mode (#3122).
void main() {
  late Translations t;

  setUp(() async => t = await AppLocale.en.build());

  Future<ProviderContainer> show(WidgetTester tester, ServiceMode mode) async {
    SharedPreferences.setMockInitialValues({'service-mode': mode.key});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        hiddifyCoreServiceProvider.overrideWithValue(_Core()),
        autoStartNotifierProvider.overrideWith(_AutoStart.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: InboundOptionsPage()),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('in router mode the switch is there, and is the one of the General page', (tester) async {
    final container = await show(tester, ServiceMode.router);
    expect(find.text(t.pages.settings.general.autoStartMsg), findsOneWidget);
    await tester.tap(find.byType(AutoStartTile));
    await tester.pumpAndSettle();
    expect(container.read(autoStartNotifierProvider).value, isTrue);
  });

  testWidgets('not in VPN mode', (tester) async {
    await show(tester, ServiceMode.tun);
    expect(find.byType(AutoStartTile), findsNothing);
  });
}
