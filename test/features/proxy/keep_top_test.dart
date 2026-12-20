import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/details/profile_filter_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top_widgets.dart';
import 'package:hiddify/features/proxy/keep_top/proxies_filter_dialog.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/proxy/widget/upload_speed.dart';
import 'package:hiddify/hiddifycore/generated/google/protobuf/timestamp.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> _override({Map<String, dynamic>? headers, UserOverride? userOverride}) =>
    jsonDecode(ProfileParser.profileOverride(populatedHeaders: headers, userOverride: userOverride))
        as Map<String, dynamic>;

ProfileEntity _profile({String? header, int? keepTop, UserOverride? userOverride}) => ProfileEntity.local(
  id: 'id',
  active: true,
  name: 'name',
  lastUpdate: DateTime(2026),
  populatedHeaders: header == null ? null : {'keep-top': header},
  userOverride: userOverride ?? UserOverride(keepTop: keepTop),
);

class _Profile extends ActiveProfile {
  _Profile(this.profile);
  final ProfileEntity profile;

  @override
  Stream<ProfileEntity?> build() => Stream.value(profile);
}

/// Keeps the tags it is asked to test, and tests none.
class _Proxies extends ProxiesOverviewNotifier {
  final tested = <List<String>>[];

  @override
  Stream<OutboundGroup?> build() => Stream.value(OutboundGroup(tag: 'select'));

  @override
  Future<bool> urlTestProxies(List<String> tags) async {
    tested.add(tags);
    return true;
  }
}

void main() {
  filterDialogTests();

  test('counts the proxies the core keeps top of', () {
    final config = jsonEncode({
      'outbounds': [
        {'type': 'vless', 'tag': 'a § 0'},
        {'type': 'trojan', 'tag': 'b § 1'},
        {'type': 'direct', 'tag': 'own direct'},
        {'type': 'socks', 'tag': 'hidden §hide§'},
        {'type': 'selector', 'tag': 'group'},
        {'type': 'urltest', 'tag': 'auto'},
        {'type': 'direct', 'tag': 'direct'},
        {'type': 'block', 'tag': 'block'},
        {'type': 'dns', 'tag': 'dns-out'},
      ],
      'endpoints': [
        {'type': 'wireguard', 'tag': 'wg § 2'},
      ],
    });
    expect(countProxies(config), 4);
    expect(countProxies('{}'), 0);
  });

  test('a keep-top header is a count, or -1 for all', () {
    expect(ProfileParser.keepTopHeader('10'), 10);
    expect(ProfileParser.keepTopHeader(' 5 '), 5);
    expect(ProfileParser.keepTopHeader('-1'), -1);
    for (final wrong in [null, '', '0', '-2', 'ten', '1.5']) {
      expect(ProfileParser.keepTopHeader(wrong), isNull, reason: '$wrong');
    }
  });

  test('the core gets the user choice, else the header, else the default', () {
    expect(_override(headers: {'keep-top': '10'})['keep-top'], 10);
    expect(_override(headers: {'keep-top': '-1'})['keep-top'], -1);
    expect(_override(headers: {'keep-top': 'x'})['keep-top'], keepTopDefault);
    expect(_override()['keep-top'], keepTopDefault);
    expect(_override(headers: {'keep-top': '10'}, userOverride: const UserOverride(keepTop: -1))['keep-top'], -1);
    expect(_override(userOverride: const UserOverride(keepTop: 10))['keep-top'], 10);
  });

  test('the core gets the quick test unless the user turned it off', () {
    expect(_override(userOverride: const UserOverride(keepTop: 10, keepTopQuick: true))['keep-top-quick'], isTrue);
    expect(
      _override(userOverride: const UserOverride(keepTop: 10, keepTopQuick: false)).containsKey('keep-top-quick'),
      isFalse,
    );
    expect(_override(userOverride: const UserOverride(keepTop: 10))['keep-top-quick'], isTrue, reason: 'on by default');
    expect(
      _override(headers: {'keep-top-quick': 'false'})['keep-top-quick'],
      isTrue,
      reason: 'a subscription can not turn it off',
    );
  });

  test('the core ends the pick at the first ones only when the user turned it on', () {
    expect(
      _override(userOverride: const UserOverride(keepTop: 10, keepTopFirstFound: true))['keep-top-first-found'],
      isTrue,
    );
    expect(_override(userOverride: const UserOverride(keepTop: 10)).containsKey('keep-top-first-found'), isFalse);
    expect(
      _override(headers: {'keep-top-first-found': 'true'}).containsKey('keep-top-first-found'),
      isFalse,
      reason: 'a subscription can not turn it on',
    );
    expect(UserOverride.fromStr(const UserOverride(keepTopFirstFound: true).toStr())!.keepTopFirstFound, isTrue);
  });

  test("the core gets the countries the user chose, never a subscription's", () {
    expect(
      _override(userOverride: const UserOverride(keepTop: 5, keepTopCountries: ['DE', 'FR']))['keep-top-countries'],
      ['DE', 'FR'],
    );
    expect(_override(userOverride: const UserOverride(keepTop: 5)).containsKey('keep-top-countries'), isFalse);
    expect(_override(headers: {'keep-top-countries': 'DE'}).containsKey('keep-top-countries'), isFalse);
  });

  test("the core gets the proxies the user keeps loaded, never a subscription's", () {
    expect(
      _override(userOverride: const UserOverride(keepTop: 5, keepTopPinned: ['a § 0', 'b § 1']))['keep-top-pinned'],
      ['a § 0', 'b § 1'],
    );
    expect(_override(userOverride: const UserOverride(keepTop: 5)).containsKey('keep-top-pinned'), isFalse);
    expect(_override(headers: {'keep-top-pinned': 'a'}).containsKey('keep-top-pinned'), isFalse);
  });

  test("the core gets the protocols and transports the user chose, never a subscription's", () {
    final override = _override(
      userOverride: const UserOverride(keepTopProtocols: ['vless'], keepTopTransports: ['xhttp', 'grpc']),
    );
    expect(override['keep-top-protocols'], ['vless']);
    expect(override['keep-top-transports'], ['xhttp', 'grpc']);
    expect(_override(userOverride: const UserOverride(keepTop: 5)).containsKey('keep-top-protocols'), isFalse);
    expect(_override(userOverride: const UserOverride(keepTop: 5)).containsKey('keep-top-transports'), isFalse);
    final sub = _override(headers: {'keep-top-protocols': 'vless', 'keep-top-transports': 'ws'});
    expect(sub.containsKey('keep-top-protocols') || sub.containsKey('keep-top-transports'), isFalse);
  });

  test("the core gets the ping limit and the security the user chose, never a subscription's", () {
    final override = _override(userOverride: const UserOverride(keepTopMaxPing: 300, keepTopSecurity: ['reality']));
    expect(override['keep-top-max-ping'], 300);
    expect(override['keep-top-security'], ['reality']);
    final none = _override(userOverride: const UserOverride(keepTop: 5, keepTopMaxPing: 0));
    expect(none.containsKey('keep-top-max-ping') || none.containsKey('keep-top-security'), isFalse);
    final sub = _override(headers: {'keep-top-max-ping': '100', 'keep-top-security': 'reality'});
    expect(sub.containsKey('keep-top-max-ping') || sub.containsKey('keep-top-security'), isFalse);
  });

  test("the core gets the profile's filter the user set, never a subscription's", () {
    final override = _override(
      userOverride: const UserOverride(
        keepNames: ['berlin', ' ', 'paris '],
        dropNames: ['test'],
        keepProtocols: ['vless'],
        dropProtocols: ['shadowsocks'],
        keepCountries: ['DE'],
        dropCountries: ['US'],
        dropInsecure: true,
        dropDuplicates: true,
      ),
    );
    expect(override['keep-names'], ['berlin', 'paris']);
    expect(override['drop-names'], ['test']);
    expect(override['keep-protocols'], ['vless']);
    expect(override['keep-countries'], ['DE']);
    expect(override['drop-protocols'], ['shadowsocks']);
    expect(override['drop-countries'], ['US']);
    expect(override['drop-insecure'], isTrue);
    expect(override['drop-duplicates'], isTrue);

    const keys = ProfileParser.filterKeys;
    final unset = _override(
      userOverride: const UserOverride(keepNames: [' '], dropInsecure: false, dropDuplicates: false),
    );
    expect(keys.where(unset.containsKey), isEmpty);
    final sub = _override(headers: {for (final key in keys) key: key.startsWith('drop-i') ? 'true' : 'x'});
    expect(keys.where(sub.containsKey), isEmpty);
  });

  test('the filter section reads one name pattern a line', () {
    expect(filterPatterns(' berlin \n\n[test\n  '), ['berlin', '[test']);
    expect(filterPatterns(''), isEmpty);
  });

  test('a proxy has the transport the core names it by, and keeps the kinds it filters on', () {
    const config = """
{"outbounds":[
      {"type":"vless","tag":"tcp"},
      {"type":"vless","tag":"raw","transport":{"type":"raw"}},
      {"type":"vless","tag":"xhttp","transport":{"type":"xhttp"}},
      {"type":"vmess","tag":"grpc","transport":{"type":"grpc"}},
      {"type":"trojan","tag":"kcp","transport":{"type":"kcp"}},
      {"type":"hysteria2","tag":"hy2"},
      {"type":"direct","tag":"direct"}
    ],"endpoints":[{"type":"warp","tag":"warp"}]}""";
    final proxies = profileProxies(config);
    expect(
      {for (final p in proxies) p.tag: p.transport},
      {'tcp': 'tcp', 'raw': 'tcp', 'xhttp': 'xhttp', 'grpc': 'grpc', 'kcp': 'mkcp', 'hy2': null, 'warp': null},
    );
    expect(kindsOf(proxies).protocols.first, ('vless', 3));
    expect(kindsOf(proxies).transports.first, ('tcp', 2));
    expect(transportName('grpc'), 'gRPC');
    expect(
      kindsOf([(tag: 'x', type: 'invalid', transport: null, security: null), ...proxies]).protocols.map((e) => e.$1),
      isNot(contains('invalid')),
      reason: 'a config the core could not read is no protocol to choose',
    );
    expect(countOfKinds(proxies, const [], const []), 7);
    expect(countOfKinds(proxies, const ['vless'], const []), 3);
    expect(countOfKinds(proxies, const [], const ['tcp', 'grpc']), 3);
    expect(countOfKinds(proxies, const ['vless'], const ['grpc']), 7, reason: 'none of them: all run');
    expect(countOfKinds(proxies, const ['Hysteria2', 'warp'], const []), 2);
  });

  test('a proxy has the security the core names it by, and keep top counts by it', () {
    const config = """
{"outbounds":[
      {"type":"vless","tag":"reality","tls":{"enabled":true,"reality":{"enabled":true}}},
      {"type":"vless","tag":"tls","tls":{"enabled":true}},
      {"type":"trojan","tag":"plain"},
      {"type":"hysteria2","tag":"hy2","tls":{"enabled":true}}
    ]}""";
    final proxies = profileProxies(config);
    expect({for (final p in proxies) p.tag: p.security}, {'reality': 'reality', 'tls': 'tls', 'plain': 'none', 'hy2': null});
    expect(countOfKinds(proxies, const [], const [], const ['reality']), 1);
    expect(countOfKinds(proxies, const ['vless'], const [], const ['reality', 'none']), 1);
    expect(countOfKinds(proxies, const ['trojan'], const [], const ['reality']), 4, reason: 'none of them: all run');
  });

  test('a ping limit is keep top leaving proxies at rest, even with all of them to run', () {
    final profile = ProfileEntity.remote(
      id: 'id',
      active: true,
      name: 'p',
      url: 'https://example.com',
      lastUpdate: DateTime(2026),
      userOverride: const UserOverride(keepTop: -1, keepTopMaxPing: 300),
    );
    expect(profile.keepTopMaxPing, 300);
    expect(profile.keepsTop, isTrue);
    expect(profile.offersKeepTop(3), isTrue);
  });

  test('a proxy keep top left at rest shows as resting, not as waiting for a ping', () {
    expect(OutboundInfo(tag: 'a').rowState, ProxyRowState.untested);
    expect(OutboundInfo(tag: 'a', resting: true).rowState, ProxyRowState.resting);
    expect(OutboundInfo(tag: 'a', resting: true, urlTestDelay: 120).rowState, ProxyRowState.resting);
  });

  test('keep top is on with a count, the answering ones or countries, and not with chosen proxies', () {
    expect(_profile().keepsTop, isTrue);
    expect(_profile(userOverride: const UserOverride(keepTop: -1)).keepsTop, isFalse);
    expect(_profile(userOverride: const UserOverride(keepTop: 5)).keepsTop, isTrue);
    expect(_profile(userOverride: const UserOverride(keepTop: keepTopAnswering)).keepsTop, isTrue);
    expect(_profile(userOverride: const UserOverride(keepTop: -1, keepTopCountries: ['DE'])).keepsTop, isTrue);
    expect(_profile(userOverride: const UserOverride(keepTop: 5, keepTags: ['a'])).keepsTop, isFalse);
  });

  test('the fastest few run unless the user or the subscription says otherwise', () {
    expect(_profile().keepTop, keepTopDefault);
    expect(_profile(header: 'x').keepTop, keepTopDefault);
    expect(_profile(header: '10').keepTop, 10);
    expect(_profile(header: '-1').keepTop, -1);
    expect(_profile(header: '10', keepTop: -1).keepTop, -1);
    expect(_profile(keepTop: 10).keepTop, 10);
  });

  test('an old user override reads without a choice', () {
    final old = UserOverride.fromStr('{"version":3,"name":"n","adminPreference":"unset"}')!;
    expect(old.keepTop, isNull);
    expect(UserOverride.fromStr(const UserOverride(keepTop: 10).toStr())!.keepTop, 10);
  });

  Future<KeepTopChoice?> answer(
    WidgetTester tester,
    Future<void> Function() act, {
    List<(String, int)> available = const [],
  }) async {
    KeepTopChoice? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.buildSync())],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showDialog<KeepTopChoice>(
                context: context,
                builder: (_) => KeepTopDialog(count: 50, keep: 10, available: available),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await act();
    await tester.pumpAndSettle();
    return result;
  }

  // the chevron of the keep button opens the counts
  Future<void> openCounts(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await tester.pumpAndSettle();
  }

  testWidgets('the dialog keeps the count the user picks', (tester) async {
    final result = await answer(tester, () async {
      await openCounts(tester);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('100'), findsNothing, reason: 'not more than the profile has');
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep the 20 fastest'));
    });
    expect((result?.keep, result?.quick), (20, true));
  });

  testWidgets('the dialog can run them all', (tester) async {
    final result = await answer(tester, () async {
      await openCounts(tester);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use all 50'));
    });
    expect((result?.keep, result?.quick), (-1, true));
  });

  testWidgets('the dialog can keep the ones that answer', (tester) async {
    final result = await answer(tester, () async {
      await openCounts(tester);
      await tester.tap(find.text('Working'));
      // its dots shimmer until the dialog closes
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Keep working ones'));
    });
    expect((result?.keep, result?.quick), (keepTopAnswering, true));
  });

  testWidgets('the dialog keeps the regions the user finds', (tester) async {
    final result = await answer(tester, () async {
      await openCounts(tester);
      await tester.tap(find.text('Region'));
      await tester.pumpAndSettle();
      // the profile's own countries are listed at once, the most proxies first
      expect(find.textContaining('Germany'), findsOneWidget);
      await tester.tap(find.textContaining('Netherlands'));
      await tester.pumpAndSettle();
      // any other country by its name, or "uk"
      final field = find.byType(TextField);
      await tester.enterText(field, 'turk');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Turkey'));
      await tester.pumpAndSettle();
      await tester.enterText(field, 'uk');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('United Kingdom'));
      await tester.pumpAndSettle();
      // ticked again, it is off
      await tester.enterText(field, '');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('Netherlands'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Netherlands'));
      await tester.pumpAndSettle();
      // the menus stayed open; closing them, the choice stays
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      if (find.byType(TextField).evaluate().isNotEmpty) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.textContaining('Keep the 10 fastest'));
    }, available: const [('DE', 12), ('FR', 7), ('NL', 4)]);
    expect(result?.countries, unorderedEquals(['TR', 'GB']));
  });

  testWidgets('the dialog hands over to choosing by hand', (tester) async {
    final result = await answer(tester, () async {
      await tester.ensureVisible(find.text('Choose the proxies yourself'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose the proxies yourself'));
    });
    expect(result?.keep, KeepTopDialog.pickByHand);
  });

  testWidgets('the quick test can be turned off', (tester) async {
    final result = await answer(tester, () async {
      await tester.ensureVisible(find.text('Quick test'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quick test'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep the 10 fastest'));
    });
    expect((result?.keep, result?.quick), (10, false));
  });

  testWidgets('the pick can end at the first ones that answer', (tester) async {
    final result = await answer(tester, () async {
      expect(find.text('Stops once 20 proxies work, keeps the 10 fastest'), findsOneWidget);
      await tester.ensureVisible(find.text('Stop at the first working'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stop at the first working'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep the 10 fastest'));
    });
    expect((result?.keep, result?.quick, result?.firstFound), (10, true, true));
  });

  testWidgets('ending at the first ones needs a count', (tester) async {
    final result = await answer(tester, () async {
      await openCounts(tester);
      await tester.tap(find.text('Working'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Stop at the first working'), findsNothing);
      await tester.tap(find.text('Keep working ones'));
    });
    expect((result?.keep, result?.firstFound), (keepTopAnswering, false));
  });

  test('speeds read in Mbps: three decimals below 1, one below 10, none above', () {
    String mbps(double megabits) => formatMbps((megabits * 1e6 / 8).round());
    expect(mbps(.04), '0.040');
    expect(mbps(.5), '0.500');
    expect(mbps(.0004), '0.000');
    expect(mbps(3.25), '3.3');
    expect(mbps(42.9), '43');
  });

  test('proxies of other regions that answered faster than the running ones are counted', () {
    OutboundInfo proxy(String tag, {int delay = 0, int sortDelay = 0, bool resting = false, String country = ''}) =>
        OutboundInfo(
          tag: tag,
          urlTestDelay: delay,
          sortDelay: sortDelay,
          resting: resting,
          ipinfo: IpInfo(countryCode: country),
        );
    final proxies = [
      proxy('de1', delay: 200, country: 'DE'),
      proxy('de2', delay: 300, country: 'DE'),
      proxy('us1', sortDelay: 90, resting: true, country: 'US'),
      proxy('🇫🇷 fr1', sortDelay: 150, resting: true),
      proxy('nl1', sortDelay: 400, resting: true, country: 'NL'),
      proxy('de3', sortDelay: 50, resting: true, country: 'DE'),
      proxy('gb1', resting: true, country: 'GB'),
    ];
    expect(fasterOutsideRegions(proxies, ['DE']), 2);
    expect(fasterOutsideRegions(proxies, []), 0);
    expect(fasterOutsideRegions([proxy('de1', country: 'DE'), ...proxies.skip(2)], ['de']), 0);
  });

  testWidgets('with protocols and transports kept, the footer counts only the proxies of them', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          activeProfileProvider.overrideWith(
            () => _Profile(
              _profile(
                userOverride: const UserOverride(
                  keepTop: -1,
                  keepTopProtocols: ['vless'],
                  keepTopTransports: ['xhttp'],
                ),
              ),
            ),
          ),
          profileProxyListProvider('id').overrideWith(
            (ref) => Future.value([
              (tag: 'a', type: 'vless', transport: 'xhttp', security: null),
              (tag: 'b', type: 'vless', transport: 'xhttp', security: null),
              (tag: 'c', type: 'vless', transport: 'tcp', security: null),
              (tag: 'd', type: 'hysteria2', transport: null, security: null),
            ]),
          ),
          proxiesOverviewNotifierProvider.overrideWith(_Proxies.new),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: KeepTopFooter(listed: 2, picking: false))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('VLESS · XHTTP'), findsOneWidget);
    expect(find.text('/ 2'), findsNothing, reason: 'the 2 of those kinds all run: none rests');
    expect(find.text('2'), findsOneWidget, reason: 'of the 4, the 2 VLESS XHTTP ones run');
  });

  testWidgets('"test again" tests every proxy, the ones at rest too, and waits for their results', (tester) async {
    final proxies = _Proxies();
    final items = [
      OutboundInfo(tag: 'a', urlTestDelay: 100),
      OutboundInfo(tag: 'b', resting: true),
      OutboundInfo(tag: 'c', resting: true),
      OutboundInfo(tag: 'auto', isGroup: true),
    ];
    Widget footer(List<OutboundInfo> items) => ProviderScope(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        activeProfileProvider.overrideWith(() => _Profile(_profile(keepTop: 1))),
        profileProxyListProvider('id').overrideWith(
          (ref) => Future.value([
            for (final tag in ['a', 'b', 'c']) (tag: tag, type: 'socks', transport: null, security: null),
          ]),
        ),
        proxiesOverviewNotifierProvider.overrideWith(() => proxies),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: KeepTopFooter(listed: 1, picking: false, proxies: items)),
        ),
      ),
    );
    await tester.pumpWidget(footer(items));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test again'));
    await tester.pump();
    expect(proxies.tested, [
      ['a', 'b', 'c'],
    ]);
    expect(find.text('Testing… 3 left'), findsOneWidget);

    // results come in: one is left
    OutboundInfo tested(OutboundInfo p) => p.deepCopy()..urlTestTime = Timestamp.fromDateTime(DateTime.utc(2026));
    await tester.pumpWidget(footer([tested(items[0]), tested(items[1]), items[2], items[3]]));
    expect(find.text('Testing… 1 left'), findsOneWidget);
    await tester.pumpWidget(footer([...items.take(3).map(tested), items[3]]));
    await tester.pump();
    expect(find.text('Test again'), findsOneWidget);
    // the timer that gives up on the results
    await tester.pump(const Duration(minutes: 3));
  });

  // L20: keep top is offered for a subscription of more than 50 proxies, not 20
  test('a profile is big above 50 proxies', () {
    expect(_profile().offersKeepTop(50), isFalse);
    expect(_profile().offersKeepTop(51), isTrue);
    // one whose keep top was chosen keeps the offer, to change it back
    expect(_profile(keepTop: 3).offersKeepTop(10), isTrue);
  });

  // L20: "stop at the first working" waits for more than it keeps, as the core asks sing-box
  test('the first working are max(2 × keep, min(20, 4 × keep))', () {
    expect(firstFoundCount(1), 4);
    expect(firstFoundCount(5), 20);
    expect(firstFoundCount(10), 20);
    expect(firstFoundCount(30), 60);
    expect(firstFoundCount(keepTopAnswering), 0);
  });
}

/// Keeps what the filter dialog applies, instead of saving it.
class _RecordingKeepTop extends KeepTopNotifier {
  final applied = <Map<String, Object>>[];

  @override
  Future<void> setFilter(
    ProfileEntity profile, {
    required int maxPing,
    required List<String> protocols,
    required List<String> security,
    required bool dropInsecure,
  }) async => applied.add({
    'maxPing': maxPing,
    'protocols': protocols,
    'security': security,
    'dropInsecure': dropInsecure,
  });
}

class _ListFilter extends ProxiesFilterNotifier {
  @override
  ProxiesFilter build() => const ProxiesFilter();

  @override
  Future<void> update(ProxiesFilter value) async => state = value;
}

void filterDialogTests() {
  testWidgets('the one filter applies the ping limit, the protocols and REALITY to keep top, at once', (tester) async {
    final keepTop = _RecordingKeepTop();
    final profile = _profile(userOverride: const UserOverride(keepTopProtocols: ['trojan']));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          keepTopNotifierProvider.overrideWith(() => keepTop),
          proxiesFilterNotifierProvider.overrideWith(_ListFilter.new),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ProxiesFilterDialog(
                  profile: profile,
                  proxies: const [
                    (tag: 'a', type: 'vless', transport: 'tcp', security: 'reality'),
                    (tag: 'b', type: 'vless', transport: 'ws', security: 'tls'),
                    (tag: 'c', type: 'trojan', transport: 'tcp', security: 'tls'),
                  ],
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Only matching proxies run. Slower ones rest.'), findsOneWidget);
    expect(tester.widget<Text>(find.text('VLESS')).locale, latinName, reason: 'a protocol name keeps its Latin digits');
    for (final chip in ['≤ 300', 'VLESS', 'REALITY', 'Insecure']) {
      await tester.ensureVisible(find.text(chip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(chip));
      await tester.pump();
    }
    expect(keepTop.applied, isEmpty, reason: 'nothing changes before OK');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(keepTop.applied, hasLength(1));
    expect(keepTop.applied.single['maxPing'], 300);
    expect({...keepTop.applied.single['protocols']! as List<String>}, {'trojan', 'vless'});
    expect(keepTop.applied.single['security'], ['reality']);
    expect(keepTop.applied.single['dropInsecure'], isTrue);
  });
}
