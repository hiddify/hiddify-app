import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/notifier/config_option/config_option_notifier.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A connection the app did not start: it is up, and the app has no options it was started with.
class _Repo implements ConnectionRepository {
  final calls = <String>[];
  final reconnected = Completer<void>();

  @override
  SingboxConfigOption? get configOptionsSnapshot => null;

  @override
  TaskEither<ConnectionFailure, Unit> setup() => TaskEither.of(unit);

  @override
  Stream<ConnectionStatus> watchConnectionStatus() async* {
    yield const ConnectionStatus.connected();
    await Completer<void>().future;
  }

  @override
  TaskEither<ConnectionFailure, Unit> connect(ProfileEntity activeProfile, bool disableMemoryLimit) => _call('connect');

  @override
  Future<void> releaseKillSwitch() async => calls.add('release');

  @override
  TaskEither<ConnectionFailure, Unit> disconnect({bool byUser = true}) => _call('disconnect');

  @override
  TaskEither<ConnectionFailure, Unit> reconnect(
    ProfileEntity activeProfile,
    bool disableMemoryLimit, {
    bool restart = false,
  }) =>
      TaskEither(() async {
        calls.add(restart ? 'restart' : 'reconnect');
        await reconnected.future;
        return right(unit);
      });

  TaskEither<ConnectionFailure, Unit> _call(String name) => TaskEither(() async {
    calls.add(name);
    return right(unit);
  });
}

class _Profile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() =>
      Stream.value(ProfileEntity.local(id: 'a', active: true, name: 'A', lastUpdate: DateTime(2026)));
}

class _Directories extends AppDirectories {
  @override
  Future<Directories> build() async => (baseDir: Directory('.'), workingDir: Directory('.'), tempDir: Directory('.'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PackageInfo.setMockInitialValues(
    appName: 'Hiddify',
    packageName: 'app',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );

  // A VPN turned on from a widget, or up since before the app: IPv6 turned it off and on again, and
  // off for good in the background, where iOS suspends the app once the widget's tap has ended.
  test('a setting of a connection the app did not start reloads it, and followed() waits for that', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _Repo();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        environmentProvider.overrideWithValue(Environment.dev),
        appDirectoriesProvider.overrideWith(_Directories.new),
        connectionRepositoryProvider.overrideWithValue(repo),
        activeProfileProvider.overrideWith(_Profile.new),
      ],
    );
    addTearDown(container.dispose);
    await container.listen(sharedPreferencesProvider.future, (_, _) {}).read();
    await container.listen(appDirectoriesProvider.future, (_, _) {}).read();
    await container.listen(appInfoProvider.future, (_, _) {}).read();
    await container.listen(activeProfileProvider.future, (_, _) {}).read();
    container.listen(connectionNotifierProvider, (_, _) {});
    await container.read(connectionNotifierProvider.future);
    container.listen(configOptionNotifierProvider, (_, _) {});
    await container.pump();

    await container.read(ConfigOptions.ipv6Mode.notifier).update(IPv6Mode.preferIPv6);
    await container.pump();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repo.calls, ['reconnect']);

    var followed = false;
    final wait = container.read(connectionNotifierProvider.notifier).followed().then((_) => followed = true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(followed, isFalse);
    repo.reconnected.complete();
    await wait;
    expect(repo.calls, ['reconnect']);

    // the same OpenVPN credentials again build the config the core already runs (#3060)
    final profile = await container.read(activeProfileProvider.future);
    await container.read(connectionNotifierProvider.notifier).reconnect(profile, restart: true);
    expect(repo.calls, ['reconnect', 'restart']);
  });
}
