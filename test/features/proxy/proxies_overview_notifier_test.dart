import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/widget/ambient_motion.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/features/proxy/model/proxy_failure.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_page.dart';
import 'package:hiddify/features/proxy/widget/proxy_tile.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/google/protobuf/timestamp.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The core's side: the test sends each proxy list the core would stream.
class _Repository implements ProxyRepository {
  final updates = StreamController<Either<ProxyFailure, OutboundGroupList>>.broadcast();
  bool selectFails = false;
  final tested = <String>[];

  @override
  Stream<Either<ProxyFailure, OutboundGroupList>> watchProxies() => updates.stream;

  /// While set, a selection waits for it: the core still busy with it.
  Completer<void>? selectAnswer;

  @override
  TaskEither<ProxyFailure, Unit> selectProxy(String groupTag, String outboundTag) => TaskEither(() async {
    await selectAnswer?.future;
    return selectFails ? left(const ProxyFailure.unexpected()) : right(unit);
  });

  bool testFails = false;

  @override
  TaskEither<ProxyFailure, Unit> urlTestProxies(List<String> tags) {
    tested.addAll(tags);
    return testFails ? TaskEither.left(const ProxyFailure.unexpected()) : TaskEither.right(unit);
  }

  @override
  TaskEither<ProxyFailure, Unit> urlTest(String groupTag) {
    tested.add(groupTag);
    return testFails ? TaskEither.left(const ProxyFailure.unexpected()) : TaskEither.right(unit);
  }

  final uploaded = <(String, int)>[];

  /// How many at once each speed test asked for.
  final parallels = <int>[];

  @override
  TaskEither<ProxyFailure, Unit> uploadTest(String tag, int bytes, {int parallel = 1}) {
    parallels.add(parallel);
    uploaded.add((tag, bytes));
    return TaskEither.right(unit);
  }

  final downloaded = <(String, int)>[];
  int cleared = 0;

  @override
  TaskEither<ProxyFailure, Unit> clearSpeedTests() {
    cleared++;
    return TaskEither.right(unit);
  }

  int usedMarksCleared = 0;
  bool clearUsedMarksFails = false;

  @override
  TaskEither<ProxyFailure, Unit> clearUsedMarks() {
    usedMarksCleared++;
    return clearUsedMarksFails ? TaskEither.left(const ProxyFailure.unexpected()) : TaskEither.right(unit);
  }

  @override
  TaskEither<ProxyFailure, Unit> downloadTest(String tag, int bytes, {int parallel = 1}) {
    parallels.add(parallel);
    downloaded.add((tag, bytes));
    return TaskEither.right(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Notifications extends InAppNotificationController {
  final errors = <String>[];

  @override
  void showErrorToast(String message) => errors.add(message);
}

/// A proxy as the core reports it; [testedAt] is the second its ping was measured. The core sends
/// the ping again as sort_delay, which the list sorts by.
OutboundInfo proxy(String tag, int delay, {int testedAt = 1, bool group = false}) => OutboundInfo(
  tag: tag,
  isGroup: group,
  urlTestDelay: delay,
  sortDelay: delay,
  urlTestTime: Timestamp.fromDateTime(DateTime.fromMillisecondsSinceEpoch(testedAt * 1000, isUtc: true)),
);

class _NoProfile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

void main() {
  late _Repository repository;
  late _Notifications notifications;
  late ProviderContainer container;

  Future<void> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'haptic_feedback': false});
    repository = _Repository();
    notifications = _Notifications();
    container = ProviderContainer(
      overrides: [
        serviceRunningProvider.overrideWithValue(true),
        proxyRepositoryProvider.overrideWithValue(repository),
        activeProfileProvider.overrideWith(_NoProfile.new),
        inAppNotificationControllerProvider.overrideWithValue(notifications),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
      ],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    await tester.runAsync(() => container.read(translationsProvider.future));
    // the page listens while it is open
    container.listen(proxiesOverviewNotifierProvider, (_, _) {});
    await tester.pump();
  }

  ProxiesOverviewNotifier notifier() => container.read(proxiesOverviewNotifierProvider.notifier);

  List<String> rows() => [
    for (final item in container.read(proxiesOverviewNotifierProvider).requireValue!.items) item.tag,
  ];

  /// The rows the page shows after the core streams [items], with [selected] picked (the first by default).
  Future<List<String>> stream(WidgetTester tester, List<OutboundInfo> items, {String? selected}) async {
    final group = OutboundGroup(tag: 'select', selected: selected ?? items.first.tag, items: items);
    repository.updates.add(right(OutboundGroupList(items: [group])));
    await tester.pump();
    return rows();
  }

  testWidgets('a failed selection tells the user', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100)]);
    repository.selectFails = true;
    await notifier().changeProxy('select', 'b');
    expect(notifications.errors, [container.read(translationsProvider).requireValue.pages.proxies.switchFailed]);
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.selected, 'a');
  });

  // #2958: the row waited for the core's reply, which comes after the core closed the old
  // connections and queued the tests of the new pick
  testWidgets('the picked row shows as selected before the core answers', (tester) async {
    await open(tester);
    await stream(tester, [proxy('lowest', 100, group: true), proxy('a', 300), proxy('b', 100)], selected: 'a');
    final answer = repository.selectAnswer = Completer();
    final changing = notifier().changeProxy('select', 'lowest');
    await tester.pump();
    final shown = container.read(proxiesOverviewNotifierProvider).requireValue!;
    expect(shown.selected, 'lowest');
    expect([for (final e in shown.items) if (e.isSelected) e.tag], ['lowest']);
    answer.complete();
    await changing;
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.selected, 'lowest');
  });

  testWidgets('a refused selection puts the previous one back', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100)]);
    repository.selectFails = true;
    final answer = repository.selectAnswer = Completer();
    final changing = notifier().changeProxy('select', 'b');
    await tester.pump();
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.selected, 'b');
    answer.complete();
    await changing;
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.selected, 'a');
  });

  testWidgets('a list the core sent meanwhile wins over a refused selection', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100), proxy('c', 200)]);
    repository.selectFails = true;
    final answer = repository.selectAnswer = Completer();
    final changing = notifier().changeProxy('select', 'b');
    await tester.pump();
    await stream(tester, [proxy('a', 300), proxy('b', 100), proxy('c', 200)], selected: 'c');
    answer.complete();
    await changing;
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.selected, 'c');
  });

  // #2838: the failure was rethrown from a tap nothing awaits and ended as an uncaught error
  testWidgets('a failed ping test tells the user instead of throwing', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100)]);
    repository.testFails = true;
    await notifier().urlTest('select');
    // the keep top card and the picker stop waiting for results on this
    expect(await notifier().urlTestProxies(['a', 'b']), isFalse);
    final failed = container.read(translationsProvider).requireValue.pages.proxies.testFailed;
    expect(notifications.errors, [failed, failed]);
  });

  testWidgets('the picked proxy stays in its row while the rest re-sorts', (tester) async {
    await open(tester);
    expect(await stream(tester, [proxy('a', 100), proxy('b', 200), proxy('c', 300)]), ['a', 'b', 'c']);
    await notifier().changeProxy('select', 'b');
    // its new ping would send it to the end
    expect(await stream(tester, [proxy('a', 100), proxy('b', 900), proxy('c', 300)], selected: 'b'), ['a', 'b', 'c']);
    // the others still sort
    expect(await stream(tester, [proxy('a', 500), proxy('b', 900), proxy('c', 300)], selected: 'b'), ['c', 'b', 'a']);
  });

  testWidgets('the row is free again once another proxy is selected elsewhere', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 100), proxy('b', 200), proxy('c', 300)]);
    await notifier().changeProxy('select', 'b');
    expect(await stream(tester, [proxy('a', 100), proxy('b', 900), proxy('c', 300)], selected: 'a'), ['a', 'c', 'b']);
  });

  testWidgets('picking lowest pins the lowest row, not the proxy lowest picks', (tester) async {
    await open(tester);
    final before = [
      proxy('balance', 200, group: true),
      proxy('lowest', 300, group: true),
      proxy('a', 100),
      proxy('b', 150),
    ];
    expect(await stream(tester, before), ['balance', 'lowest', 'a', 'b']);
    await notifier().changeProxy('select', 'lowest');
    // lowest's new ping would move it up; a and b, among them lowest's pick, still re-sort
    final after = [
      proxy('balance', 200, group: true),
      proxy('lowest', 50, group: true),
      proxy('a', 400),
      proxy('b', 150),
    ];
    expect(await stream(tester, after, selected: 'lowest'), ['balance', 'lowest', 'b', 'a']);
  });

  // #3109: a tap changed nothing on the page until the first new ping
  group('the test button', () {
    final idle = find.widgetWithIcon(FloatingActionButton, Icons.bolt_rounded);
    final busy = find.descendant(
      of: find.byType(FloatingActionButton),
      matching: find.byType(CircularProgressIndicator),
    );

    Future<void> page(WidgetTester tester) async {
      await open(tester);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MaterialApp(home: ProxiesOverviewPage())),
      );
      await tester.pump();
    }

    testWidgets('turns until every proxy has a new result', (tester) async {
      await page(tester);
      final rest = [proxy('lowest', 80, group: true), proxy('asleep', 0)..resting = true];
      await stream(tester, [...rest, proxy('a', 100), proxy('b', 200)]);
      await tester.pump();
      await tester.tap(idle);
      await tester.pump();
      expect(repository.tested, ['select']);
      expect(busy, findsOneWidget);
      expect(idle, findsNothing);
      await tester.tap(find.byType(FloatingActionButton).last);
      expect(repository.tested, ['select'], reason: 'no second test meanwhile');

      await stream(tester, [...rest, proxy('a', 90, testedAt: 9), proxy('b', 200)]);
      await tester.pump();
      expect(busy, findsOneWidget);
      // a timeout is a result too
      await stream(tester, [...rest, proxy('a', 90, testedAt: 9), proxy('b', 65535, testedAt: 9)]);
      await tester.pump();
      expect(idle, findsOneWidget);
      await tester.pump(const Duration(seconds: 1)); // the entrance of the rows
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('is offered again when the core refuses, or a proxy never gets a result', (tester) async {
      await page(tester);
      await stream(tester, [proxy('a', 100)]);
      await tester.pump();
      repository.testFails = true;
      await tester.tap(idle);
      await tester.pump();
      await tester.pump();
      expect(idle, findsOneWidget);
      expect(notifications.errors, hasLength(1));

      repository.testFails = false;
      await tester.tap(idle);
      await tester.pump();
      expect(busy, findsOneWidget);
      await tester.pump(const Duration(seconds: 31));
      await tester.pump();
      expect(idle, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('is not there with nothing to test', (tester) async {
      await page(tester);
      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('proxy row', () {
    /// One row of the page, for [info].
    Future<void> row(WidgetTester tester, OutboundInfo info) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(body: ProxyTile(info, selected: false, onTap: () {})),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }

    // the ping's own tap area, inside the row's
    Finder ping() => find.descendant(of: find.byType(ListTile), matching: find.byType(InkWell)).last;

    testWidgets('a tap on the ping tests only that proxy', (tester) async {
      await open(tester);
      await stream(tester, [proxy('a', 300), proxy('b', 100)]);
      await row(tester, proxy('b', 100));
      await tester.tap(ping());
      await tester.pump();
      expect(repository.tested, ['b']);
    });

    testWidgets("a long press on the ping tests the proxy's upload speed", (tester) async {
      await open(tester);
      await row(tester, proxy('a', 182));
      await tester.longPress(ping());
      await tester.pump(const Duration(milliseconds: 500));
      expect(repository.uploaded, [('a', 1 << 20)]);
      expect(repository.tested, isEmpty);
    });

    testWidgets('the signal style switch keeps the choice', (tester) async {
      await open(tester);
      await row(tester, proxy('a', 182));
      expect(find.text('182'), findsOneWidget);
      await tester.runAsync(() => container.read(proxyPingStyleNotifierProvider.notifier).toggle());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(container.read(proxyPingStyleNotifierProvider), ProxyPingStyle.signal);
      expect(find.text('182'), findsNothing);
      final saved = await tester.runAsync(SharedPreferences.getInstance);
      expect(saved!.getString('proxies_ping_style'), 'signal');
    });

    testWidgets('a proxy that gave up says so; a waiting one shows its status, not the core mark', (tester) async {
      await open(tester);
      final t = container.read(translationsProvider).requireValue;
      await row(tester, OutboundInfo(tag: 'd', type: 'DNSTT ❌ Failed', status: Status.FAILED));
      expect(find.text(t.pages.proxies.status.failed), findsOneWidget);
      await row(tester, OutboundInfo(tag: 'w', type: 'WARP ⏳ Connecting...', status: Status.CONNECTING));
      expect(find.text('WARP'), findsOneWidget);
      expect(find.textContaining(t.pages.proxies.status.connecting), findsOneWidget);
      expect(find.textContaining('⏳'), findsNothing);
    });

    testWidgets('a proxy the user picked before shows the history mark; another does not', (tester) async {
      await open(tester);
      final t = container.read(translationsProvider).requireValue;
      await row(tester, proxy('a', 182));
      expect(find.byIcon(Icons.history_rounded), findsNothing);
      await row(tester, proxy('b', 182)..lastUse = Int64(DateTime(2026, 12, 7, 14, 5).millisecondsSinceEpoch));
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);
      // the tooltip says when, the last time
      final tooltip = tester.widget<Tooltip>(
        find.ancestor(of: find.byIcon(Icons.history_rounded), matching: find.byType(Tooltip)).first,
      );
      expect(tooltip.message, startsWith(t.pages.proxies.usedBefore));
      expect(tooltip.message, contains('2:05'));
    });
  });

  testWidgets('clearing the used marks asks the core', (tester) async {
    await open(tester);
    await notifier().clearUsedMarks();
    expect(repository.usedMarksCleared, 1);
    expect(notifications.errors, isEmpty);
  });

  testWidgets('a failed clearing of the used marks tells the user', (tester) async {
    await open(tester);
    repository.clearUsedMarksFails = true;
    await notifier().clearUsedMarks();
    final t = container.read(translationsProvider).requireValue;
    expect(notifications.errors, [t.pages.proxies.clearUsedMarksFailed]);
  });

  testWidgets('by last use: groups, then the proxy picked last, then the ones never picked', (tester) async {
    await open(tester);
    await tester.runAsync(() => container.read(proxiesSortNotifierProvider.notifier).update(ProxiesSort.lastUse));
    // the list rebuilds for the new order on its next read: it subscribes again before the core
    // streams, as the page's listener makes it do in the app
    container.read(proxiesOverviewNotifierProvider);
    await tester.pump();
    final items = [
      proxy('never', 100),
      proxy('old', 100)..lastUse = Int64(1000),
      proxy('lowest', 100, group: true),
      proxy('latest', 100)..lastUse = Int64(2000),
    ];
    expect(await stream(tester, items, selected: 'lowest'), ['lowest', 'latest', 'old', 'never']);
  });

  testWidgets('a speed test of a short list tests its group, with the megabytes of the settings', (tester) async {
    await open(tester);
    await stream(tester, [proxy('lowest', 100, group: true), proxy('a', 100), proxy('b', 200)]);
    await tester.runAsync(() => container.read(ConfigOptions.uploadTestSize.notifier).update(2));
    await notifier().speedTestAll();
    expect(repository.uploaded, [('select', 2 << 20)]);
  });

  testWidgets('a speed test of a long list tests only the fastest, one by one, the way it is set', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100), proxy('c', 200), proxy('d', 65535)]);
    await tester.runAsync(() async {
      await container.read(ConfigOptions.uploadTestLimit.notifier).update(2);
      await container.read(ConfigOptions.speedTestDirection.notifier).update(SpeedTestDirection.download);
    });
    await notifier().speedTestAll();
    expect(repository.downloaded, [('b', 1 << 20), ('c', 1 << 20)]);
    expect(repository.uploaded, isEmpty);
  });

  testWidgets('a speed test of the ones not tested yet goes on with the next fastest', (tester) async {
    await open(tester);
    // p5 did not answer its ping
    final items = [proxy('p5', 65535), for (var i = 1; i <= 4; i++) proxy('p$i', i * 100)];
    await stream(tester, items);
    await tester.runAsync(() => container.read(ConfigOptions.uploadTestLimit.notifier).update(2));
    await notifier().speedTestAll(untestedOnly: true);
    expect(repository.uploaded.map((e) => e.$1), ['p1', 'p2']);
    items[1].uploadSpeed = Int64(1000);
    items[2].uploadSpeed = Int64(-1);
    items[3].uploadQueued = true;
    await stream(tester, items);
    repository.uploaded.clear();
    await notifier().speedTestAll(untestedOnly: true);
    expect(repository.uploaded.map((e) => e.$1), ['p4', 'p5']);
  });

  testWidgets('a speed test set to all of them tests the group', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100), proxy('c', 200)]);
    await tester.runAsync(() => container.read(ConfigOptions.uploadTestLimit.notifier).update(0));
    await notifier().speedTestAll();
    expect(repository.uploaded, [('select', 1 << 20)]);
  });

  testWidgets('a speed test of the list measures as many at once as it is set; one of a proxy, alone', (tester) async {
    await open(tester);
    await stream(tester, [proxy('a', 300), proxy('b', 100)]);
    await notifier().speedTestAll();
    expect(repository.parallels, [1]);
    await tester.runAsync(() async {
      await container.read(ConfigOptions.speedTestParallel.notifier).update(3);
      await container.read(ConfigOptions.speedTestDirection.notifier).update(SpeedTestDirection.both);
    });
    await notifier().speedTestAll();
    expect(repository.parallels, [1, 3, 3]);
    await notifier().uploadTest('a');
    await notifier().downloadTest('a');
    expect(repository.parallels, [1, 3, 3, 1, 1]);
  });

  test('the fastest proxies are those that answered, by their ping', () {
    final proxies = [
      proxy('slow', 900),
      proxy('dead', 65535),
      proxy('fast', 80),
      proxy('untested', 0),
      proxy('mid', 300),
    ];
    expect(fastestProxies(proxies, 2), ['fast', 'mid']);
    expect(fastestProxies(proxies, 10), ['fast', 'mid', 'slow']);
  });

  test('a proxy at rest, not tested in this run, counts by its ping of the run before', () {
    final proxies = [
      proxy('running', 120),
      OutboundInfo(tag: 'resting', resting: true, sortDelay: 40),
      OutboundInfo(tag: 'failed now', urlTestDelay: 65535, sortDelay: 30),
      OutboundInfo(tag: 'never tested', resting: true),
    ];
    expect(fastestProxies(proxies, 10), ['resting', 'running']);
  });

  test('by upload speed: this run first, then the cached, then by download, then by ping', () {
    OutboundInfo speeds(String tag, int up, int down, int delay, {bool cached = false}) => OutboundInfo(
      tag: tag,
      uploadSpeed: Int64(up),
      uploadSpeedCached: cached,
      downloadSpeed: Int64(down),
      urlTestDelay: delay,
    );
    final proxies = [
      speeds('untested', 0, 0, 90),
      speeds('cached, fastest', 900, 0, 50, cached: true),
      speeds('slow up', 100, 900, 50),
      speeds('fast up, slow down', 500, 100, 300),
      speeds('fast up, fast down, slow ping', 500, 800, 400),
      speeds('fast up, fast down, fast ping', 500, 800, 120),
      speeds('cached, slower', 300, 0, 50, cached: true),
      speeds('failed up', -1, 900, 40),
    ]..sort((a, b) => compareBySpeeds(a, b, uploadFirst: true));
    expect(proxies.map((e) => e.tag), [
      // this run's uploads, the fastest first
      'fast up, fast down, fast ping',
      'fast up, fast down, slow ping',
      'fast up, slow down',
      'slow up',
      // then the earlier runs', the fastest first
      'cached, fastest',
      'cached, slower',
      // no upload: by download, then ping
      'failed up',
      'untested',
    ]);
    // by download: equal downloads go by upload, a failed one after a measured one
    proxies.sort((a, b) => compareBySpeeds(a, b, uploadFirst: false));
    expect(proxies.take(2).map((e) => e.tag), ['slow up', 'failed up']);
  });

  // hiddify-core proxy_filter: a routing rule's group is shown next to the main one, and picked in
  testWidgets('the page switches between the main group and a routing rule\'s', (tester) async {
    await open(tester);
    const rule = '🇩🇪 §rule-1§';
    OutboundGroupList list({bool withRule = true}) => OutboundGroupList(
      items: [
        OutboundGroup(tag: 'select', selectable: true, selected: 'a', items: [proxy('a', 100), proxy('de', 200)]),
        // the auto groups are not switched to: the page lists them inside their group
        OutboundGroup(tag: 'lowest', selected: 'a', items: [proxy('a', 100)]),
        if (withRule) ...[
          OutboundGroup(
            tag: rule,
            selectable: true,
            selected: 'lowest §rule-1§',
            items: [proxy('lowest §rule-1§', 200, group: true), proxy('de', 200)],
          ),
          OutboundGroup(tag: 'lowest §rule-1§', selected: 'de', items: [proxy('de', 200)]),
        ],
      ],
    );
    repository.updates.add(right(list()));
    await tester.pump();
    expect(notifier().groups.map((g) => g.tag), ['select', rule]);
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.tag, 'select');

    await notifier().showGroup(rule);
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.tag, rule);
    expect(rows(), ['lowest §rule-1§', 'de']);
    // the next list keeps the group shown
    repository.updates.add(right(list()));
    await tester.pump();
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.tag, rule);

    // the rule is gone: back to the main group
    repository.updates.add(right(list(withRule: false)));
    await tester.pump();
    expect(container.read(proxiesOverviewNotifierProvider).requireValue!.tag, 'select');
    expect(notifier().groups.map((g) => g.tag), ['select']);
  });

  group('the proxies in use', () {
    OutboundGroupList list(String selected) => OutboundGroupList(
      items: [
        OutboundGroup(
          tag: 'select',
          selectable: true,
          selected: selected,
          inUse: [selected],
          items: [
            proxy('lowest', 100, group: true),
            proxy('balance', 100, group: true),
            for (final tag in ['a', 'b', 'c', 'd']) proxy(tag, 100),
          ],
        ),
        OutboundGroup(tag: 'lowest', selected: 'b', inUse: ['b'], items: [proxy('b', 100)]),
        OutboundGroup(tag: 'balance', selected: 'a', inUse: ['a', 'c', 'd'], items: [proxy('a', 100)]),
        OutboundGroup(tag: 'turns', selected: 'a', items: [proxy('a', 100)]),
        OutboundGroup(tag: 'nested', selected: 'lowest', inUse: ['lowest'], items: [proxy('lowest', 100)]),
        OutboundGroup(tag: 'loop', selected: 'loop', inUse: ['loop'], items: [proxy('loop', 100)]),
      ],
    );
    Set<String> inUse(String selected) => proxiesInUse(list(selected).items.first, list(selected).items);

    test('are those of the automatic mode selected', () {
      expect(inUse('lowest'), {'b'});
      expect(inUse('balance'), {'a', 'c', 'd'}, reason: 'all it spreads over, not only the one it shows');
      expect(inUse('nested'), {'b'});
    });

    test('are none for a pick of the user, or a mode that turns with every connection', () {
      expect(inUse('b'), isEmpty);
      expect(inUse('turns'), isEmpty);
      expect(inUse('loop'), isEmpty);
    });

    testWidgets('have a dot on their flag, which goes when the user picks one', (tester) async {
      await open(tester);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ProxiesOverviewPage()),
        ),
      );
      repository.updates.add(right(list('balance')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final dot = find.byKey(const ValueKey('in-use'));
      Set<String> marked() => {
        for (final tile in tester.widgetList<ProxyTile>(find.ancestor(of: dot, matching: find.byType(ProxyTile))))
          tile.proxy.tag,
      };
      expect(marked(), {'a', 'c', 'd'});

      // it blinks for as long as it is seen, past the time the decoration runs
      final light = find.descendant(of: dot.first, matching: find.byType(Opacity));
      expect(light, findsNothing, reason: 'nothing may move yet');
      allowAmbientMotion(true);
      await tester.pump(ambientFor + const Duration(seconds: 1));
      expect(ambientMotion.value, isFalse);
      expect(light, findsOneWidget);
      allowAmbientMotion(false);
      await tester.pump();
      expect(light, findsNothing);

      await notifier().changeProxy('select', 'c');
      await tester.pump();
      expect(marked(), isEmpty, reason: 'the row picked is filled');
      await tester.pumpWidget(const SizedBox());
    });
  });
}
