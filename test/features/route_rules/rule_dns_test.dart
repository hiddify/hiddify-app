import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/route_rules/model/rule_dns.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rule_proxies_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/route_rules/overview/rule_page.dart';
import 'package:hiddify/features/route_rules/widget/rule_dns_field.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/overview/sections/dns_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/routing_options_page.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Directories extends AppDirectories {
  _Directories(this.dir);
  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

const _dns = 'https://192.0.2.1:7443/dns-query';

Rule _rule({String dns = _dns, bool enabled = true}) => Rule(
  name: 'Bank',
  enabled: enabled,
  outbound: Outbound.proxy,
  proxyFilter: 'germany',
  proxyDns: dns,
  domainSuffixes: ['bank.example'],
);

/// A routing rule with a DNS server of its own (proxy_dns). The core refuses to start with one it can not hold to: the
/// app never saves one, and says which rule and why for one that came in another way.
void main() {
  late Translations t;
  setUpAll(() async => t = await AppLocale.en.build());

  test('takes the addresses the core takes', () {
    for (final address in [
      '1.1.1.1',
      '1.1.1.1:5353',
      '2001:db8::1',
      '[2001:db8::1]:53',
      'udp://1.1.1.1',
      'tcp://[2001:db8::2]:5353',
      'tls://8.8.8.8',
      'quic://8.8.8.8:853',
      'h3://1.1.1.1/dns-query',
      'https://1.1.1.1',
      _dns,
      ' $_dns ',
    ]) {
      expect(isRuleDnsAddress(address), isTrue, reason: address);
    }
    for (final address in [
      '',
      'local',
      'dns.example',
      'https://dns.example/dns-query',
      'https://192.0.2.1/a%2Fb',
      'https://192.0.2.1:/dns-query',
      'tcp://192.0.2.1:65536',
      'tcp://192.0.2.1:0',
      'https://192.0.2.1/dns-query?dns=test',
      'https://192.0.2.1/dns-query#a',
      'https://user@192.0.2.1/dns-query',
      'tls://8.8.8.8/dns-query',
      '1.1.1.1/dns-query',
      'dhcp://1.1.1.1',
      '1.1.1',
      '1.1.1.256',
      '01.1.1.1',
      'fe80::1%eth0',
    ]) {
      expect(isRuleDnsAddress(address), isFalse, reason: address);
    }
  });

  test('judges a rule as the core does', () {
    RuleDnsProblem? of(void Function(Rule rule) change, {bool fakeDns = false}) {
      final rule = _rule();
      change(rule);
      return ruleDnsProblem(rule, fakeDns: fakeDns);
    }

    expect(of((_) {}), isNull);
    expect(of((r) => r.clearProxyDns(), fakeDns: true), isNull);
    expect(of((_) {}, fakeDns: true), RuleDnsProblem.fakeDns);
    expect(of((r) => r.proxyDns = 'https://dns.example'), RuleDnsProblem.address);
    expect(of((r) => r.proxyFilter = ' '), RuleDnsProblem.needsFilter);
    expect(of((r) => r.outbound = Outbound.direct), RuleDnsProblem.needsFilter);
    expect(of((r) => r.domainSuffixes.clear()), RuleDnsProblem.needsDomain);
    final conditions = <RuleEnum, void Function(Rule)>{
      RuleEnum.ruleSet: (r) => r.ruleSets.add('https://a.example/a.srs'),
      RuleEnum.packageName: (r) => r.packageNames.add('a.b'),
      RuleEnum.processName: (r) => r.processNames.add('a'),
      RuleEnum.processPath: (r) => r.processPaths.add('/a'),
      RuleEnum.network: (r) => r.network = Network.tcp,
      RuleEnum.portRange: (r) => r.portRanges.add('443'),
      RuleEnum.sourcePortRange: (r) => r.sourcePortRanges.add('443'),
      RuleEnum.protocol: (r) => r.protocols.add(Protocol.tls),
      RuleEnum.ipCidr: (r) => r.ipCidrs.add('192.0.2.0/24'),
      RuleEnum.sourceIpCidr: (r) => r.sourceIpCidrs.add('192.0.2.0/24'),
    };
    for (final MapEntry(key: condition, value: add) in conditions.entries) {
      final rule = _rule();
      add(rule);
      expect(ruleDnsProblem(rule, fakeDns: false), RuleDnsProblem.otherConditions, reason: condition.name);
      expect(ruleDnsConflicts(rule), [condition]);
      expect(RuleDnsProblem.otherConditions.present(t, ruleDnsConflicts(rule)), contains(condition.present(t)));
    }
    expect(brokenRuleDns([_rule(dns: 'x', enabled: false), _rule()], fakeDns: false), isNull);
  });

  Future<ProviderContainer> open(WidgetTester? tester, List<Rule> rules) async {
    final dir = Directory.systemTemp.createTempSync('rule_dns');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final (index, rule) in rules.indexed) {
      rule.listOrder = index;
    }
    File('${dir.path}/route_rule.proto').writeAsBytesSync(RouteRule(rules: rules).writeToBuffer());
    SharedPreferences.setMockInitialValues({'region': 'other'});
    final container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        translationsProvider.overrideWith((ref) => t),
        ruleProxiesProvider.overrideWith((ref) => Future.value([])),
      ],
    );
    addTearDown(container.dispose);
    Future<void> load() async {
      await container.read(appDirectoriesProvider.future);
      await container.read(sharedPreferencesProvider.future);
      await container.read(translationsProvider.future);
    }

    await (tester == null ? load() : tester.runAsync(load));
    container.listen(rulesNotifierProvider, (_, _) {});
    return container;
  }

  Rule bank(ProviderContainer container) =>
      container.read(rulesNotifierProvider).singleWhere((rule) => rule.name == 'Bank');

  test('the core gets the DNS server of a rule and the switch; a start names the rule it can not hold to', () async {
    final container = await open(null, [_rule()]);
    await container.read(ConfigOptions.strictProxyFilter.notifier).update(true);
    SingboxConfigOption options() =>
        container.read(configOptionRepositoryProvider).fullOptionsOverrided(null).getOrElse((failure) => throw failure);

    final json = options().toJson();
    expect(json['strict-proxy-filter'], isTrue);
    final sent = ((json['route-rule'] as Map)['rules'] as List).cast<Map<String, dynamic>>();
    expect(sent.singleWhere((rule) => rule['name'] == 'Bank')['proxy_dns'], _dns);
    expect(ruleDnsFailure(options()), isNull);

    await container.read(ConfigOptions.enableFakeDns.notifier).update(true);
    final failure = ruleDnsFailure(options())!;
    expect(failure, isA<RuleDnsFailure>());
    final shown = failure.present(t);
    expect(shown.type, contains('Bank'));
    expect(shown.message, t.pages.settings.routing.routeRule.rule.proxyDnsFakeDns);
  });

  test('a rule that goes direct has no DNS server of its own', () async {
    final container = await open(null, [_rule()..outbound = Outbound.direct]);
    expect(bank(container).hasProxyDns(), isFalse);
  });

  Future<void> show(WidgetTester tester, ProviderContainer container, Widget page) async {
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/page',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('list')),
          routes: [GoRoute(path: 'page', builder: (_, _) => page)],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the editor says what is wrong, and does not save it', (tester) async {
    final container = await open(tester, [_rule(dns: '')]);
    final order = bank(container).listOrder;
    await show(tester, container, RulePage(ruleListOrder: order));
    final field = find.descendant(of: find.byType(RuleDnsField), matching: find.byType(TextField));
    final invalid = t.pages.settings.routing.routeRule.rule.proxyDnsInvalid;

    await tester.enterText(field, 'https://dns.example/dns-query');
    await tester.pumpAndSettle();
    expect(find.text(invalid), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    expect(find.byType(RulePage), findsOneWidget);
    expect(bank(container).proxyDns, isEmpty);

    await tester.enterText(field, _dns);
    await tester.pumpAndSettle();
    expect(find.text(invalid), findsNothing);
    await tester.runAsync(() async {
      await tester.tap(find.byIcon(Icons.check));
      // the page closes once the file is written
      for (var i = 0; i < 500 && find.byType(RulePage).evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    expect(bank(container).proxyDns, _dns);
    expect(find.text('list'), findsOneWidget);
  });

  testWidgets('the list shows why an imported rule can not be used, and does not turn it on', (tester) async {
    final container = await open(tester, [_rule(enabled: false)..portRanges.add('443')]);
    await show(tester, container, const RoutingOptionsPage(routeRule: null));
    expect(find.textContaining('Remove: Destination ports'), findsOneWidget);
    final row = find.ancestor(of: find.text('Bank'), matching: find.byType(ListTile));
    await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    expect(bank(container).enabled, isFalse);

    await tester.tap(find.text(t.pages.settings.routing.strictProxyFilter));
    await tester.pumpAndSettle();
    expect(container.read(ConfigOptions.strictProxyFilter), isTrue);
  });

  testWidgets('Fake DNS does not turn on beside such a rule, and says which one', (tester) async {
    final container = await open(tester, [_rule()]);
    await show(tester, container, const DnsOptionsPage());
    expect(find.text(t.pages.settings.dns.fakeDnsRule(rule: 'Bank')), findsOneWidget);
    await tester.tap(find.text(t.pages.settings.dns.enableFakeDns));
    await tester.pumpAndSettle();
    expect(container.read(ConfigOptions.enableFakeDns), isFalse);
  });
}
