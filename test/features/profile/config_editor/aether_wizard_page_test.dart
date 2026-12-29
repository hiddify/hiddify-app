import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/config_editor/config_editor_data.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hiddify/features/profile/config_editor/pages/proxy_editor_page.dart';
import 'package:hiddify/features/profile/config_editor/widgets/config_editor.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCore implements HiddifyCoreService {
  String? content;
  List<Map<String, dynamic>> endpoints = [
    {'type': 'warp', 'tag': 'Aether § 0', 'mode': 'wg'},
  ];

  @override
  TaskEither<String, String?> parseContent(String content) {
    this.content = content;
    return TaskEither.right(jsonEncode({'endpoints': endpoints}));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final data = ConfigEditorData(
    ConfigSchema.decode(File('assets/config_editor/config_schema.json').readAsStringSync()),
    FieldDocs.decode(File('assets/config_editor/config_field_docs.json').readAsStringSync()),
  );
  late _FakeCore core;
  String? saved;

  /// Opens the wizard the way every other protocol's is opened: Add proxy, set up by hand, the picker.
  Future<void> openWizard(WidgetTester tester) async {
    core = _FakeCore();
    saved = null;
    SharedPreferences.setMockInitialValues({'warp-consent-given': true});
    final preferences = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          configEditorDataProvider.overrideWith((ref) => data),
          sharedPreferencesProvider.overrideWith((ref) => preferences),
          hiddifyCoreServiceProvider.overrideWithValue(core),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: appScaffoldMessengerKey,
          home: Scaffold(body: ConfigEditor(json: '{"outbounds":[]}', onChanged: (v) => saved = v)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add proxy').first);
    await tester.pumpAndSettle();
    expect(find.text('Aether'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('add_proxy_manual')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar), 'aether');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aether'));
    await tester.pumpAndSettle();
    expect(find.text('New Aether'), findsOneWidget);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('WireGuard: asks what it uses, and its draft opens in the editor like the others', (tester) async {
    await openWizard(tester);
    expect(find.text('Step 1 of 6'), findsOneWidget);
    await tap(tester, 'WireGuard');
    expect(find.text('Step 1 of 4'), findsOneWidget);
    await tap(tester, 'Next');

    // an address without a port keeps the step
    await tester.enterText(find.byKey(const ValueKey('aether_endpoint')), '188.114.97.1');
    await tester.pumpAndSettle();
    await tap(tester, 'Next');
    expect(find.text('Step 2 of 4'), findsOneWidget);
    expect(find.text('Not a valid value.'), findsWidgets);
    await tester.enterText(find.byKey(const ValueKey('aether_endpoint')), '188.114.97.1:4500');
    await tester.pumpAndSettle();
    expect(find.text('Scan depth'), findsNothing);
    await tap(tester, 'Next');

    expect(find.text('Noise count'), findsNothing);
    await tap(tester, 'SIP (VoIP call)');
    expect(find.text('Noise count'), findsOneWidget);
    await tap(tester, 'Next');

    const link = 'aether://188.114.97.1:4500?protocol=wg&ip=v4&ifpm=sip#Aether';
    expect(find.text(link), findsOneWidget);
    await tap(tester, 'Create draft');
    expect(core.content, link);
    expect(find.byType(ProxyEditorPage), findsOneWidget);
    expect(saved, isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(((jsonDecode(saved!) as Map)['endpoints'] as List).single, {'type': 'warp', 'tag': 'Aether', 'mode': 'wg'});
  });

  testWidgets('a tunnel inside another is added as its two endpoints', (tester) async {
    await openWizard(tester);
    core.endpoints = [
      {'type': 'warp', 'tag': 'Aether § 0', 'mode': 'masque'},
      {'type': 'warp', 'tag': 'Aether § 1', 'mode': 'wg', 'detour': 'Aether § 0'},
    ];
    await tap(tester, 'MASQUE + WireGuard');
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Netherlands');
    // HTTP/2 has nothing to send ahead of the handshake
    expect(find.text('Step 3 of 6'), findsOneWidget);
    await tap(tester, 'HTTP/2 (TCP)');
    expect(find.text('Step 3 of 5'), findsOneWidget);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Create draft');
    expect(Uri.parse(core.content!).queryParameters, containsPair('nat64', 'NL'));
    expect(find.byType(ProxyEditorPage), findsNothing);
    expect(find.text('2 proxies added'), findsOneWidget);
    final endpoints = (jsonDecode(saved!) as Map)['endpoints'] as List;
    expect((endpoints[1] as Map)['detour'], (endpoints[0] as Map)['tag']);
  });

  testWidgets('a wrong value left behind with Back does not lock the steps before it', (tester) async {
    await openWizard(tester);
    await tap(tester, 'Next');
    await tester.enterText(find.byKey(const ValueKey('aether_endpoint')), '188.114.97.1');
    await tester.pumpAndSettle();
    await tap(tester, 'Back');
    await tap(tester, 'WireGuard');
    await tap(tester, 'Next');
    expect(find.text('Step 2 of 4'), findsOneWidget);
    await tap(tester, 'Next');
    expect(find.text('Step 2 of 4'), findsOneWidget, reason: 'it is corrected where it is');
  });
}
