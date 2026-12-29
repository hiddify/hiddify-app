import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/chain/notifier/chain_switch.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One saved profile, the active one; a save is told to the watchers a moment later, as drift does.
class _Repo implements ProfileRepository {
  _Repo(this.saved);

  ProfileEntity saved;
  final others = <String, ProfileEntity>{};
  final changes = StreamController<ProfileEntity?>.broadcast();

  @override
  TaskEither<ProfileFailure, ProfileEntity?> getById(String id) => TaskEither.of(others[id] ?? saved);

  @override
  TaskEither<ProfileFailure, Unit> setUserOverride(String id, UserOverride userOverride) => TaskEither(() async {
    saved = saved.copyWith(userOverride: userOverride);
    Timer(const Duration(milliseconds: 10), () => changes.add(saved));
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Active extends ActiveProfile {
  _Active(this.repo);
  final _Repo repo;

  @override
  Stream<ProfileEntity?> build() async* {
    yield repo.saved;
    yield* repo.changes.stream;
  }
}

class _Connection extends ConnectionNotifier {
  final reconnected = <ProfileEntity?>[];

  /// The unblocker's mode at each of them.
  final modes = <ChainMode>[];

  @override
  Stream<ConnectionStatus> build() => Stream.value(const Connected());

  @override
  Future<void> reconnect(ProfileEntity? profile, {bool restart = false}) async {
    reconnected.add(profile);
    modes.add(ref.read(ConfigOptions.unblockerMode));
  }
}

// #3124: each profile may have its own chain, over the settings' one.
void main() {
  late _Repo repo;
  late _Connection connection;

  Future<ProviderContainer> containerFor({UserOverride? own, Map<String, dynamic>? headers, bool connected = true}) async {
    SharedPreferences.setMockInitialValues({});
    repo = _Repo(
      ProfileEntity.local(
        id: 'p',
        active: true,
        name: 'p',
        lastUpdate: DateTime(2026),
        userOverride: own,
        populatedHeaders: headers,
      ),
    );
    connection = _Connection();
    final c = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) => repo),
        activeProfileProvider.overrideWith(() => _Active(repo)),
        connectionNotifierProvider.overrideWith(() => connection),
      ],
    );
    addTearDown(c.dispose);
    await c.read(sharedPreferencesProvider.future);
    c.listen(activeChainProvider, (_, _) {});
    if (connected) c.listen(connectionNotifierProvider, (_, _) {});
    await c.listen(activeProfileProvider.future, (_, _) {}).read();
    return c;
  }

  test('a profile without its own chain follows the settings, and its switch changes them', () async {
    final c = await containerFor();
    await c.read(chainSwitchProvider).set(ChainStatus.unblocker, mode: ChainMode.warp);
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.unblocker);
    expect(c.read(ConfigOptions.unblockerMode), ChainMode.warp);
    expect(c.read(activeChainProvider).status, ChainStatus.unblocker);
    expect(repo.saved.userOverride, isNull);
    // the settings' notifier follows a change of the settings
    expect(connection.reconnected, isEmpty);
  });

  test("a profile's own chain wins, and its switch changes only the profile and connects again", () async {
    final c = await containerFor(own: const UserOverride(chain: ChainStatus.off, keepTop: 7));
    await c.read(ConfigOptions.chainStatus.notifier).update(ChainStatus.extraSecurity);
    expect(c.read(activeChainProvider).status, ChainStatus.off);

    await c.read(chainSwitchProvider).set(ChainStatus.unblocker, mode: ChainMode.warp);
    expect(repo.saved.userOverride, const UserOverride(chain: ChainStatus.unblocker, keepTop: 7));
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.extraSecurity);
    // told of at once: a widget redraws right after
    expect(c.read(activeChainProvider).status, ChainStatus.unblocker);
    expect(c.read(activeChainProvider).hopMode, ChainMode.warp);
    expect(connection.reconnected.single?.userOverride?.chain, ChainStatus.unblocker);
    expect(connection.modes, [ChainMode.warp], reason: 'it connects with the new mode, not the one before');
  });

  test('extra security a subscription asks for shows as on, can be turned off, and back on in its mode', () async {
    final c = await containerFor(headers: {'extra-security': 'warp'});
    await c.read(ConfigOptions.extraSecurityMode.notifier).update(ChainMode.psiphon);
    expect(c.read(activeChainProvider).status, ChainStatus.extraSecurity);
    expect(c.read(activeChainProvider).hopMode, ChainMode.warp);

    await c.read(chainSwitchProvider).set(ChainStatus.off);
    expect(c.read(activeChainProvider).status, ChainStatus.off);
    expect(c.read(activeChainProvider).modeOf(ChainType.extraSecurity), ChainMode.warp);

    await c.read(chainSwitchProvider).set(ChainStatus.extraSecurity);
    expect(repo.saved.userOverride?.chain, isNull);
    expect(c.read(activeChainProvider).hopMode, ChainMode.warp);

    // a mode picked by hand is the settings' own
    await c.read(chainSwitchProvider).set(ChainStatus.extraSecurity, mode: ChainMode.psiphon);
    expect(repo.saved.userOverride?.chain, ChainStatus.extraSecurity);
    expect(c.read(activeChainProvider).hopMode, ChainMode.psiphon);
  });

  // #3133: the hop of one profile may go through a profile of its own
  test("a hop picked for the profile stays through off and on, and leaves the settings alone", () async {
    final c = await containerFor(own: const UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'b'));
    expect(c.read(ConfigOptions.unblockerMode), isNot(ChainMode.profile));
    final settingsMode = c.read(ConfigOptions.unblockerMode);
    expect(c.read(activeChainProvider).hopMode, ChainMode.profile);

    await c.read(chainSwitchProvider).set(ChainStatus.off);
    await c.read(chainSwitchProvider).set(ChainStatus.unblocker);
    await c.read(chainSwitchProvider).set(ChainStatus.unblocker, mode: ChainMode.profile);
    expect(repo.saved.userOverride, const UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'b'));
    expect(c.read(ConfigOptions.unblockerMode), settingsMode);

    await c.read(chainSwitchProvider).setOwnHopProfile('c');
    expect(repo.saved.userOverride?.chainProfileId, 'c');
    expect(connection.reconnected.last?.userOverride?.chainProfileId, 'c');
  });

  test('another mode takes the place of the hop picked for the profile', () async {
    final c = await containerFor(own: const UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'b'));
    await c.read(chainSwitchProvider).set(ChainStatus.unblocker, mode: ChainMode.warp);
    expect(repo.saved.userOverride, const UserOverride(chain: ChainStatus.unblocker));
    expect(c.read(activeChainProvider).hopMode, ChainMode.warp);
  });

  test("the hop's profile is the one picked for the active profile, and the settings keep theirs", () async {
    final c = await containerFor(own: const UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'b'));
    await c.read(ConfigOptions.unblockerProfileId.notifier).update('a');
    await c.read(profileRepositoryProvider.future);
    repo.others['b'] = ProfileEntity.local(id: 'b', active: false, name: 'b', lastUpdate: DateTime(2026));
    final hop = await c.listen(chainProfileNotifierProvider(ChainType.unblocker).future, (_, _) {}).read();
    expect(hop?.id, 'b');
    expect(c.read(ConfigOptions.unblockerProfileId), 'a');
  });

  test('without the app (a tap on the widget) no connection is made for the change', () async {
    final c = await containerFor(own: const UserOverride(chain: ChainStatus.off), connected: false);
    await c.read(chainSwitchProvider).set(ChainStatus.extraSecurity);
    expect(repo.saved.userOverride?.chain, ChainStatus.extraSecurity);
    expect(c.exists(connectionNotifierProvider), isFalse);
  });
}
