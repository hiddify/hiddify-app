import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

// #3078: on the desktop each service mode can run its own core with its own memory of the picks. A
// proxy picked in one mode is selected on the first list of a connection in another.
void main() {
  late _Core core;
  late ProviderContainer container;

  Future<void> start([Map<String, Object> stored = const {}]) async {
    SharedPreferences.setMockInitialValues(stored);
    core = _Core();
    container = ProviderContainer(
      overrides: [
        serviceRunningProvider.overrideWith((ref) => ref.watch(_running)),
        hiddifyCoreServiceProvider.overrideWithValue(core),
        activeProfileProvider.overrideWithBuild((ref, _) => Stream.value(null)),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await core.lists.close();
    });
    await container.read(sharedPreferencesProvider.future);
    container.listen(mainOutboundsNotifierProvider, (_, _) {});
  }

  Future<void> connect(OutboundGroupList list) async {
    container.read(_running.notifier).set(false);
    await pumpEventQueue();
    container.read(_running.notifier).set(true);
    await pumpEventQueue();
    core.lists.add(OutboundGroupList()); // the cached list, empty for a new connection
    core.lists.add(list);
    await pumpEventQueue();
  }

  Future<void> pick(String group, String tag) => container.read(proxyRepositoryProvider).selectProxy(group, tag).run();

  test('a pick made in one mode is selected in the core of another, once', () async {
    await start();
    await connect(_list('lowest'));
    expect(core.selected, isEmpty, reason: 'nothing was picked yet');
    await pick('select', 'server A');
    core.selected.clear();

    await connect(_list('lowest'));
    expect(core.selected, [('select', 'server A')]);

    // a later list is the core's own newest selection
    core.lists.add(_list('lowest'));
    await pumpEventQueue();
    expect(core.selected, hasLength(1));

    // back in the first mode, whose core remembers the pick itself
    await connect(_list('server A'));
    expect(core.selected, hasLength(1));
  });

  test('every selectable group gets its pick, the others none', () async {
    await start({'selected_proxies': '{"select":"A","rule":"B","lowest":"C"}'});
    await connect(
      OutboundGroupList(
        items: [
          OutboundGroup(tag: 'select', selected: 'lowest', selectable: true),
          OutboundGroup(tag: 'lowest', selected: 'A'),
          OutboundGroup(tag: 'rule', selected: 'A', selectable: true),
        ],
      ),
    );
    expect(core.selected, [('select', 'A'), ('rule', 'B')]);
  });

  test('an auto mode chosen while disconnected replaces the pick, also where nothing is sent', () async {
    await start({'selected_proxies': '{"select":"A"}', 'auto_mode_select_pending': true});
    await connect(_list('lowest'));
    expect(core.selected, isEmpty);
    expect(container.read(Preferences.selectedProxies), {'select': 'lowest'});

    await connect(_list('A'));
    expect(core.selected, [('select', 'lowest')]);
  });

  // #3211: lists come faster than the core answers, and both saw the auto mode waiting
  test('two lists at once: the waiting auto mode is sent once', () async {
    await start({'auto_mode_select_pending': true});
    // saving a setting takes a moment on a device
    SharedPreferencesStorePlatform.instance = _SlowStore({'flutter.auto_mode_select_pending': true});
    container.read(_running.notifier).set(true);
    await pumpEventQueue();
    core.lists
      ..add(_list('A'))
      ..add(_list('A'));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(core.selected, [('select', 'lowest')]);
  });

  test('a refused pick is not kept; one whose answer came late is', () async {
    await start({'selected_proxies': '{"select":"A"}'});
    core.error = const GrpcError.unknown('outbound not found in selector');
    await connect(_list('lowest'));
    expect(core.selected, [('select', 'A')]);
    await pick('select', 'B');
    expect(container.read(Preferences.selectedProxies), {'select': 'A'}, reason: 'kept for its own profile');

    core.error = const GrpcError.deadlineExceeded('late');
    await pick('select', 'B');
    expect(container.read(Preferences.selectedProxies), {'select': 'B'});
  });
}

OutboundGroupList _list(String selected) => OutboundGroupList(
  items: [OutboundGroup(tag: 'select', selected: selected, selectable: true)],
);

final _running = NotifierProvider<_Running, bool>(_Running.new);

class _SlowStore extends InMemorySharedPreferencesStore {
  _SlowStore(super.data) : super.withData();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return super.setValue(valueType, key, value);
  }
}

class _Running extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

class _Core implements HiddifyCoreService {
  final lists = StreamController<OutboundGroupList>.broadcast();
  final selected = <(String, String)>[];
  GrpcError? error;

  @override
  Stream<OutboundGroupList> watchActiveGroups() => lists.stream;

  @override
  TaskEither<String, Unit> selectOutbound(String groupTag, String outboundTag) => TaskEither(() async {
    selected.add((groupTag, outboundTag));
    if (error case final error?) throw error;
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
