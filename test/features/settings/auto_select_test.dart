import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/features/proxy/model/proxy_failure.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/overview/sections/auto_select_page.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:humanizer/humanizer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// #2522: one auto mode instead of the default proxy and the balancer strategy, the test interval
// next to it with a minute for gaming, and a mode that moves the main group to its group.
void main() {
  late StreamController<OutboundGroupList> core;
  late _Repo repo;

  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    core = StreamController<OutboundGroupList>.broadcast();
    repo = _Repo();
    final container = ProviderContainer(
      overrides: [
        rulesNotifierProvider.overrideWith(_NoRules.new),
        mainOutboundsNotifierProvider.overrideWith(() => _Main(core.stream)),
        proxyRepositoryProvider.overrideWithValue(repo),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await core.close();
    });
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  Map<String, dynamic> sent(ProviderContainer container) =>
      container.read(ConfigOptions.singboxConfigOptions).toJson();

  test('the core gets fastest and a ten-minute test by default, and no balancer strategy', () async {
    final container = await containerWith({});
    expect(sent(container)['default-proxy'], 'lowest');
    expect(sent(container)['url-test-interval'], 600);
    expect(sent(container).containsKey('balancer-strategy'), isFalse);
  });

  // #197: select by real speed test is off with no sizes by default; on, the core gets the sizes
  // the user picked, in bytes, under its transfer-check setting.
  test('the real speed test is off by default and sends the chosen sizes', () async {
    final container = await containerWith({});
    expect(sent(container)['transfer-check'], {'enable': false, 'upload-bytes': 0, 'download-bytes': 0});

    await container.read(ConfigOptions.realSpeedTest.notifier).update(true);
    await container.read(ConfigOptions.realSpeedTestUploadBytes.notifier).update(4 << 10);
    await container.read(ConfigOptions.realSpeedTestDownloadBytes.notifier).update(128 << 10);
    expect(sent(container)['transfer-check'], {'enable': true, 'upload-bytes': 4096, 'download-bytes': 131072});
    expect(ConfigOptions.realSpeedTestSizes.first, 0);
    expect(ConfigOptions.realSpeedTestSizes.last, 128 << 10);

    // an exported options file is the JSON sent, and the import reads each setting by its path in
    // it: the three are under transfer-check there (above), so their keys are those paths
    expect(ConfigOptions.preferences['transfer-check.enable'], same(ConfigOptions.realSpeedTest));
    expect(ConfigOptions.preferences['transfer-check.upload-bytes'], same(ConfigOptions.realSpeedTestUploadBytes));
    expect(ConfigOptions.preferences['transfer-check.download-bytes'], same(ConfigOptions.realSpeedTestDownloadBytes));

    // a size the page does not offer (an imported options file) is refused: the chosen one stays
    await container.read(ConfigOptions.realSpeedTestDownloadBytes.notifier).updateRaw(512 << 20);
    await container.read(ConfigOptions.realSpeedTestUploadBytes.notifier).updateRaw(-1);
    expect(sent(container)['transfer-check'], {'enable': true, 'upload-bytes': 4096, 'download-bytes': 131072});
  });

  test('gaming tests every minute until the user chooses an interval; reset goes back', () async {
    final container = await containerWith({});
    await container.read(ConfigOptions.defaultProxy.notifier).update(DefaultProxy.gaming);
    expect(sent(container)['default-proxy'], 'gaming');
    expect(sent(container)['url-test-interval'], 60);

    await container.read(ConfigOptions.urlTestInterval.notifier).update(const Duration(minutes: 5));
    expect(sent(container)['url-test-interval'], 300, reason: "the user's choice wins");

    await container.read(ConfigOptions.urlTestInterval.notifier).reset();
    expect(sent(container)['url-test-interval'], 60);

    // the value that equals the stored default is a choice too: it used to change nothing, so gaming
    // kept testing every minute
    await container.read(ConfigOptions.urlTestInterval.notifier).update(const Duration(minutes: 10));
    expect(sent(container)['url-test-interval'], 600);
    await container.read(ConfigOptions.urlTestInterval.notifier).reset();
    expect(sent(container)['url-test-interval'], 60);

    await container.read(ConfigOptions.defaultProxy.notifier).update(DefaultProxy.stable);
    expect(sent(container)['url-test-interval'], 600);
  });

  test('a choice saved by an older version loads as its goal', () async {
    final balance = await containerWith({'default-proxy': 'balance', 'balancer-strategy': 'round-robin'});
    expect(sent(balance)['default-proxy'], 'spread');
    expect(sent(balance).containsKey('balancer-strategy'), isFalse);
    expect((await containerWith({'default-proxy': 'first'})).read(ConfigOptions.defaultProxy), DefaultProxy.firstAlive);
  });

  test('a mode moves the main group to its group, now or once the core answers', () async {
    final container = await containerWith({});
    container.listen(mainOutboundsNotifierProvider, (_, _) {});
    OutboundGroupList list(String selected) => OutboundGroupList(
      items: [OutboundGroup(tag: 'select', selected: selected)],
    );

    // the core is not running yet: the move waits
    await container.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(DefaultProxy.gaming);
    expect(container.read(Preferences.autoModeSelectPending), isTrue);
    expect(repo.selected, isEmpty);

    core.add(list('lowest'));
    await pumpEventQueue();
    // the overridden build has no doOnData; the notifier applies it at the next choice or event
    await container.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(DefaultProxy.gaming);
    expect(repo.selected, [('select', 'balance')]);
    expect(container.read(Preferences.autoModeSelectPending), isFalse);

    // fastest goes back to the lowest group
    core.add(list('balance'));
    await pumpEventQueue();
    await container.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(DefaultProxy.lowest);
    expect(repo.selected.last, ('select', 'lowest'));
  });

  testWidgets('the page lists the goals and shows the gaming default interval', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        rulesNotifierProvider.overrideWith(_NoRules.new),
        mainOutboundsNotifierProvider.overrideWith(() => _Main(const Stream.empty())),
        proxyRepositoryProvider.overrideWithValue(_Repo()),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
      ],
    );
    addTearDown(container.dispose);
    final t = await container.read(translationsProvider.future);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    String byDefault(int minutes) => t.pages.settings.autoSelect.checkIntervalDefault(
      interval: Duration(minutes: minutes).toApproximateTime(isRelativeToNow: false),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AutoSelectPage()),
      ),
    );
    await tester.pump();
    for (final mode in DefaultProxy.values) {
      expect(find.text(mode.present(t)), findsOneWidget);
    }
    expect(find.text(byDefault(10)), findsOneWidget);

    // a tap chooses the goal through the main group's notifier
    await tester.tap(find.text(DefaultProxy.gaming.present(t)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(container.read(ConfigOptions.defaultProxy), DefaultProxy.gaming);
    await tester.pump();
    expect(find.text(byDefault(1)), findsOneWidget);
  });
}

class _Main extends MainOutboundsNotifier {
  _Main(this._stream);
  final Stream<OutboundGroupList> _stream;

  @override
  Stream<OutboundGroupList> build() => _stream;
}

class _Repo implements ProxyRepository {
  final selected = <(String, String)>[];

  @override
  TaskEither<ProxyFailure, Unit> selectProxy(String groupTag, String outboundTag) => TaskEither(() async {
    selected.add((groupTag, outboundTag));
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => [];
}
