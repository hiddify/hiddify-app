import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rule_proxies_provider.dart';
import 'package:hiddify/features/route_rules/widget/proxy_filter_editor.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _Profile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() =>
      Stream.value(ProfileEntity.local(id: 'p', active: true, name: 'P', lastUpdate: DateTime(2026)));
}

class _Running extends ProxiesOverviewNotifier {
  @override
  Stream<OutboundGroup?> build() => Stream.value(
    OutboundGroup(
      tag: 'select',
      items: [
        OutboundInfo(tag: 'lowest', type: 'balancer', isGroup: true),
        OutboundInfo(tag: 'direct §hide§', type: 'direct'),
        OutboundInfo(tag: 'Live 1', type: 'vless'),
      ],
    ),
  );
}

void main() {
  test('proxies that share a name are one entry, without the core numbering', () {
    final proxies = ruleProxiesOf([
      (tag: 'DE', type: 'vless'),
      (tag: 'FR § 1', type: 'trojan'),
      (tag: 'de § 2', type: 'vmess'),
      (tag: '§default§', type: 'vless'),
    ]);
    expect(proxies.map((p) => p.name), ['DE', 'FR']);
    expect(proxies.first.types, {'vless', 'vmess'});
  });

  ProviderContainer container(List<ProfileProxy> saved) {
    final container = ProviderContainer(
      overrides: [
        activeProfileProvider.overrideWith(_Profile.new),
        profileProxyListProvider('p').overrideWith((ref) => Future.value(saved)),
        proxiesOverviewNotifierProvider.overrideWith(_Running.new),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<List<String>> names(ProviderContainer container) async {
    container.listen(ruleProxiesProvider, (_, _) {});
    await pumpEventQueue();
    return container.read(ruleProxiesProvider).requireValue.map((p) => p.name).toList();
  }

  test('they come from the profile config, else from the running core', () async {
    expect(await names(container([(tag: 'Saved', type: 'vless', transport: null, security: null, port: null)])), ['Saved']);
    expect(await names(container(const [])), ['Live 1']);
  });

  const odd = '🇩🇪 DE (fast) 1.5x';
  Future<List<String>> show(WidgetTester tester, String value, List<RuleProxy> proxies) async {
    final saved = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          ruleProxiesProvider.overrideWith((ref) => Future.value(proxies)),
        ],
        child: MaterialApp(
          navigatorKey: rootNavKey,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProxyFilterEditor(value: value, onChanged: saved.add),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return saved;
  }

  final proxies = <RuleProxy>[
    (name: 'FR', types: {'trojan'}),
    (name: odd, types: {'vless'}),
  ];
  final mainProxyUsed = find.textContaining('this rule uses the main proxy');
  Finder chip(String text) => find.widgetWithText(InputChip, text);
  Finder row(String name) => find.widgetWithText(CheckboxListTile, name);

  testWidgets('several proxies are ticked in the list, and a text of the user stays', (tester) async {
    final saved = await show(tester, '^Gone\$', proxies);
    expect(mainProxyUsed, findsOneWidget);

    await tester.tap(find.text('Choose proxies'));
    await tester.pumpAndSettle();
    final search = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(search, 'nothing');
    await tester.pumpAndSettle();
    expect(find.text('No proxy matches “nothing”.'), findsOneWidget);
    await tester.enterText(search, 'FAST');
    await tester.pumpAndSettle();
    expect(row('FR'), findsNothing);
    await tester.tap(row(odd));
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tester.tap(row('FR'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(saved.last, r'^Gone$|^FR$|^🇩🇪 DE \(fast\) 1\.5x$');
    expect(find.byType(AlertDialog), findsNothing);
    expect(mainProxyUsed, findsNothing);
    expect(find.text('No proxy of the active profile matches: Gone'), findsOneWidget);

    // unticked in the list, its chip goes
    await tester.tap(find.text('Choose proxies'));
    await tester.pumpAndSettle();
    await tester.tap(row('FR'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(chip('FR'), findsNothing);
    expect(chip('Gone'), findsOneWidget);
    expect(saved.last, r'^Gone$|^🇩🇪 DE \(fast\) 1\.5x$');
  });

  testWidgets('a chip is edited in its place, and removed', (tester) async {
    final saved = await show(tester, 'Germany 1|France|us', proxies);
    final field = find.byType(TextField);

    await tester.tap(chip('Germany 1'));
    await tester.pumpAndSettle();
    expect(chip('Germany 1'), findsNothing);
    expect(tester.widget<TextField>(field).controller!.text, 'Germany 1');
    await tester.enterText(field, 'Germany');
    expect(saved.last, 'Germany|France|us', reason: 'what is in the field counts before it is added');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(chip('Germany'), findsOneWidget);
    expect(saved.last, 'Germany|France|us');

    await tester.tap(find.descendant(of: chip('France'), matching: find.byTooltip('Delete')));
    await tester.pumpAndSettle();
    expect(saved.last, 'Germany|us');

    // a new one, and one there already
    await tester.enterText(field, 'nl');
    await tester.pump();
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'NL');
    await tester.pump();
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    expect(saved.last, 'Germany|us|nl');
    expect(find.byType(InputChip), findsNWidgets(3));
  });

  testWidgets('the chips follow the mode; a regex goes on from them', (tester) async {
    final saved = await show(tester, 'FR|a.b'.replaceAll('.', r'\.'), proxies);
    await tester.tap(find.text('Name is'));
    await tester.pumpAndSettle();
    expect(saved.last, r'^FR$|^a\.b$');
    await tester.tap(find.text('Regex'));
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);
    expect(find.text('Choose proxies'), findsNothing);
    expect(find.widgetWithText(TextField, r'^FR$|^a\.b$'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'x|y');
    await tester.tap(find.text('Name contains'));
    await tester.pumpAndSettle();
    expect(chip('x'), findsOneWidget);
    expect(saved.last, 'x|y');
  });

  testWidgets('no list to pick from: the name is typed, with no warning', (tester) async {
    await show(tester, '^Gone\$', const []);
    expect(find.text('Choose proxies'), findsNothing);
    expect(mainProxyUsed, findsNothing);
  });
}
