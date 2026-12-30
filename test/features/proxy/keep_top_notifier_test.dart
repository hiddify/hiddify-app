import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_hop_filters.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

ProfileEntity _profile(String id, [UserOverride? o]) =>
    ProfileEntity.local(id: id, active: id == 'active', name: id, lastUpdate: DateTime(2026), userOverride: o);

class _Repo implements ProfileRepository {
  final stored = <String, UserOverride?>{'active': const UserOverride(keepTop: 3), 'other': null};
  final saves = <(String, UserOverride)>[];

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id) => TaskEither.of(_profile(id, stored[id]));

  @override
  TaskEither<ProfileFailure, Unit> setUserOverride(String id, UserOverride userOverride) => TaskEither(() async {
    stored[id] = userOverride;
    saves.add((id, userOverride));
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Dialogs extends DialogNotifier {
  UserOverride? answer;
  int? ping;
  List<ProfileProxy>? proxies;
  UserOverride? given;

  @override
  void build() {}

  @override
  Future<UserOverride?> showKeepTop({
    required ProfileEntity profile,
    required List<ProfileProxy> proxies,
    List<(String, int)> regions = const [],
    int? currentPing,
    ChainType? hop,
  }) async {
    given = profile.userOverride;
    ping = currentPing;
    this.proxies = proxies;
    return answer;
  }
}

class _Active extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(_profile('active', const UserOverride(keepTop: 3)));
}

class _Connection extends ConnectionNotifier {
  final reconnects = <ProfileEntity?>[];
  Future<void>? busy;

  @override
  Stream<ConnectionStatus> build() => const Stream.empty();

  @override
  Future<void> reconnect(ProfileEntity? profile, {bool restart = false}) {
    reconnects.add(profile);
    return busy ?? Future.value();
  }
}

class _Main extends MainOutboundsNotifier {
  @override
  Stream<OutboundGroupList> build() => Stream.value(
    OutboundGroupList(
      items: [
        OutboundGroup(tag: 'select', items: [OutboundInfo(tag: 'a', urlTestDelay: 480)]),
      ],
      chainHop: OutboundInfo(tag: 'other 1 § 🔓 Unblocker · Profile', urlTestDelay: 90),
    ),
  );
}

class _Proxies extends ProxiesOverviewNotifier {
  @override
  Stream<OutboundGroup?> build() => const Stream.empty();

  void show(OutboundGroup shown, List<OutboundGroup> all) {
    groups = all;
    state = AsyncData(shown);
  }
}

/// The hop takes its proxies from the profile 'other'.
class _HopProfile extends ChainProfileNotifier {
  @override
  Future<ProfileEntity?> build(ChainType type) async =>
      (await ref.read(profileRepositoryProvider).requireValue.getById('other').run()).toNullable();
}

/// Keep top set from anywhere, for the profile in use and for one that is not.
void main() {
  late _Repo repo;
  late _Dialogs dialogs;
  late _Connection connection;
  late ProviderContainer container;
  late KeepTopNotifier keepTop;
  var chain = ChainStatus.unblocker;

  setUp(() async {
    chain = ChainStatus.unblocker;
    final dir = Directory.systemTemp.createTempSync('keep_top');
    addTearDown(() => dir.deleteSync(recursive: true));
    final paths = ProfilePathResolver(dir);
    repo = _Repo();
    dialogs = _Dialogs();
    connection = _Connection();
    container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        profilePathResolverProvider.overrideWith((ref) => paths),
        dialogNotifierProvider.overrideWith(() => dialogs),
        activeProfileProvider.overrideWith(_Active.new),
        connectionNotifierProvider.overrideWith(() => connection),
        mainOutboundsNotifierProvider.overrideWith(_Main.new),
        proxiesOverviewNotifierProvider.overrideWith(_Proxies.new),
        chainProfileNotifierProvider.overrideWith(_HopProfile.new),
        activeChainProvider.overrideWith(
          (ref) => ActiveChain(status: chain, extraSecurityMode: ChainMode.warp, unblockerMode: ChainMode.profile),
        ),
      ],
    );
    addTearDown(container.dispose);
    for (final id in ['active', 'other']) {
      paths.file(id)
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'outbounds': [
              {'type': 'vless', 'tag': '$id 1'},
            ],
          }),
        );
    }
    container
      ..listen(activeProfileProvider, (_, _) {})
      ..listen(mainOutboundsNotifierProvider, (_, _) {});
    await container.read(profileRepositoryProvider.future);
    await container.read(activeProfileProvider.future);
    await container.read(mainOutboundsNotifierProvider.future);
    keepTop = container.read(keepTopNotifierProvider.notifier);
  });

  test('the profile in use: its ping is offered, and the answer is saved once and applied', () async {
    dialogs.answer = const UserOverride(keepTop: 5, keepTopMaxPing: 750);
    await keepTop.choose(_profile('active', const UserOverride(keepTop: 3)));
    expect(dialogs.ping, 480);
    expect(repo.saves, [('active', dialogs.answer)]);
    expect(connection.reconnects.single?.userOverride, dialogs.answer);
  });

  test('a profile not in use: its own proxies, no ping, saved without touching the connection', () async {
    dialogs.answer = const UserOverride(keepTop: 5);
    await keepTop.choose(_profile('other'));
    expect(dialogs.ping, isNull);
    expect(dialogs.proxies?.single.tag, 'other 1');
    expect(repo.saves, [('other', dialogs.answer)]);
    expect(connection.reconnects, isEmpty);
  });

  test('dismissed, or nothing changed, saves nothing', () async {
    await keepTop.choose(_profile('active', const UserOverride(keepTop: 3)));
    dialogs.answer = const UserOverride(keepTop: 3);
    await keepTop.choose(_profile('active', const UserOverride(keepTop: 3)));
    expect(repo.saves, isEmpty);
  });

  test('a choice is saved while the one before waits for the connection', () async {
    final connecting = Completer<void>();
    connection.busy = connecting.future;
    dialogs.answer = const UserOverride(keepTop: 5);
    final first = keepTop.choose(_profile('active', const UserOverride(keepTop: 3)));
    // it reads a file before it saves: started at once, the second choice could be saved first
    while (connection.reconnects.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    dialogs.answer = const UserOverride(keepTop: 7);
    await keepTop.choose(_profile('other')).timeout(const Duration(seconds: 5));
    expect(repo.saves, const [('active', UserOverride(keepTop: 5)), ('other', UserOverride(keepTop: 7))]);
    connecting.complete();
    await first;
  });

  test('a picker runs all the proxies of the connection, and what the profile saved is never touched', () async {
    final woken = keepTop.wakeAll('active');
    final restored = keepTop.restore('active');
    await Future.wait([woken, restored]);
    final connection = container.read(connectionNotifierProvider.notifier) as _Connection;
    expect(connection.reconnects.map((p) => p?.userOverride?.keepTop), [-1, 3]);
    expect(repo.saves, isEmpty);
    expect(repo.stored['active'], const UserOverride(keepTop: 3));
  });

  // hiddify-app #3166
  group('the filter of a chain hop', () {
    ProfileEntity hopProfile() => _profile('other', repo.stored['other']).asHop;

    test('is saved beside the own one of its profile, and the connection follows', () async {
      repo.stored['other'] = const UserOverride(keepTop: 9);
      dialogs.answer = const UserOverride(keepTop: 2, keepTopProtocols: ['trojan']);
      await keepTop.choose(hopProfile(), hop: ChainType.unblocker);
      expect(dialogs.given, isNull, reason: "the profile's own filter is not the hop's");
      expect(dialogs.ping, 90, reason: "the hop's, not the main proxy's");
      expect(repo.saves, [('other', UserOverride(keepTop: 9, hopFilter: dialogs.answer))]);
      expect(connection.reconnects.single?.id, 'active');

      final sent = await container.read(chainHopFiltersProvider).of('other');
      expect(sent?['keep-top'], 2);
      expect(sent?['keep-top-protocols'], ['trojan']);
      // what the profile runs with as the main one has none of it
      expect(_profile('other', repo.stored['other']).profileOverride(), contains('"keep-top":9'));
      expect(_profile('other', repo.stored['other']).profileOverride(), isNot(contains('trojan')));
    });

    test('of a hop that does not run changes no connection', () async {
      chain = ChainStatus.off;
      container.invalidate(activeChainProvider);
      dialogs.answer = const UserOverride(keepTop: 2);
      await keepTop.choose(hopProfile(), hop: ChainType.unblocker);
      expect(repo.saves, hasLength(1));
      expect(connection.reconnects, isEmpty);
    });

    test('the picker runs all of its proxies for a while, and saves nothing', () async {
      repo.stored['other'] = const UserOverride(hopFilter: UserOverride(keepTop: 2, keepTags: ['other 1']));
      final filters = container.read(chainHopFiltersProvider);
      await keepTop.wakeAll('other', hop: ChainType.unblocker);
      final awake = await filters.of('other');
      expect(awake?['keep-top'], -1);
      expect(awake, isNot(contains('keep-tags')));
      await keepTop.restore('other', hop: ChainType.unblocker);
      expect((await filters.of('other'))?['keep-tags'], ['other 1']);
      expect(connection.reconnects.map((p) => p?.id), ['active', 'active']);
      expect(repo.saves, isEmpty);
    });

    test('is the one behind the hop group on the proxies page', () async {
      repo.stored['other'] = const UserOverride(keepTop: 9, hopFilter: UserOverride(keepTop: 2));
      container
        ..listen(shownFilterProvider, (_, _) {})
        ..listen(chainProfileNotifierProvider(ChainType.unblocker), (_, _) {});
      container.invalidate(chainProfileNotifierProvider);
      await container.read(chainProfileNotifierProvider(ChainType.unblocker).future);
      final main = OutboundGroup(tag: 'select', items: [OutboundInfo(tag: 'active 1')]);
      final hop = OutboundGroup(
        tag: '🔓 Unblocker · Profile §hide§',
        items: [
          OutboundInfo(tag: '🔓 Unblocker · Lowest §hide§', isGroup: true),
          OutboundInfo(tag: 'other 1 § 🔓 Unblocker · Profile'),
        ],
      );
      final proxies = container.read(proxiesOverviewNotifierProvider.notifier) as _Proxies;
      proxies.show(main, [main, hop]);
      expect(container.read(shownFilterProvider)?.profile.id, 'active');
      expect(container.read(shownFilterProvider)?.hop, isNull);
      proxies.show(hop, [main, hop]);
      expect(container.read(shownFilterProvider)?.hop, ChainType.unblocker);
      expect(container.read(shownFilterProvider)?.profile.keepTop, 2);
      expect(proxies.running(ChainType.unblocker).keys, ['other 1']);
      expect(proxies.running(null).keys, ['active 1']);
      expect(proxiesListed(hop, hop.items), 1, reason: 'its automatic group is no proxy');
    });
  });

  test('a hop filter survives being stored', () {
    const override = UserOverride(keepTop: 3, hopFilter: UserOverride(keepTop: 2, dropNames: ['x']));
    expect(UserOverride.fromStr(override.toStr()), override);
  });
}
