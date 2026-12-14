import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_data_providers.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/features/route_rules/overview/generic_list_page.dart';
import 'package:hiddify/features/route_rules/overview/rule_page.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        // App-based routing on desktop: Exclude with Telegram picked, so it goes direct ahead of every rule
        desktopAppRouteRulesProvider.overrideWith(
          (ref) => Stream.value([
            Rule(outbound: Outbound.direct, processNames: ['Telegram.exe']),
          ]),
        ),
      ],
    );
    await container.read(translationsProvider.future);
  });

  tearDown(() => container.dispose());

  Future<void> pump(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the rule page lists its fields: name, outbound, sets, domains, IPs, protocol, then processes', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, const RulePage());
    final t = container.read(translationsProvider).requireValue;
    final order = [
      RuleEnum.name,
      RuleEnum.outbound,
      RuleEnum.ruleSet,
      RuleEnum.domain,
      RuleEnum.domainSuffix,
      RuleEnum.domainKeyword,
      RuleEnum.domainRegex,
      RuleEnum.ipCidr,
      RuleEnum.sourceIpCidr,
      RuleEnum.network,
      RuleEnum.portRange,
      RuleEnum.sourcePortRange,
      RuleEnum.protocol,
      RuleEnum.packageName,
      RuleEnum.processName,
      RuleEnum.processPath,
    ];
    final tops = [for (final field in order) tester.getTopLeft(find.text(field.present(t)).first).dy];
    expect(tops, [...tops]..sort());
  });

  testWidgets('on desktop, the process list FAB opens Browse and Type a name; an excluded program is marked', (
    tester,
  ) async {
    container.read(ruleNotifierProvider(null).notifier).update<List<dynamic>>(RuleEnum.processName, [
      'Telegram.exe',
      'game.exe',
    ]);
    await pump(tester, const GenericListPage(ruleEnum: RuleEnum.processName));
    if (!PlatformUtils.isDesktop) return;

    // only the excluded one says the rule won't apply to it
    expect(find.text('Outside the VPN · rule won’t apply'), findsOneWidget);
    expect(find.byIcon(Icons.remove_moderator_outlined), findsOneWidget);
    expect(find.text('Browse for a program'), findsNothing);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Browse for a program'), findsOneWidget);
    expect(find.text('Type a name'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Browse for a program'), findsNothing);
  });
}
