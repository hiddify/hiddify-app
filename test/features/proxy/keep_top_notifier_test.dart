import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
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

  @override
  void build() {}

  @override
  Future<UserOverride?> showKeepTop({
    required ProfileEntity profile,
    required List<ProfileProxy> proxies,
    List<(String, int)> regions = const [],
    int? currentPing,
  }) async {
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
    ),
  );
}

class _Proxies extends ProxiesOverviewNotifier {
  @override
  Stream<OutboundGroup?> build() => const Stream.empty();
}

/// Keep top set from anywhere, for the profile in use and for one that is not.
void main() {
  late _Repo repo;
  late _Dialogs dialogs;
  late _Connection connection;
  late ProviderContainer container;
  late KeepTopNotifier keepTop;

  setUp(() async {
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
}
