import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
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

class _Repo implements ConnectionRepository {
  @override
  SingboxConfigOption? get configOptionsSnapshot => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Connected; its first reconnect fails when the test says so.
class _Connection extends ConnectionNotifier {
  final first = Completer<void>();
  var reconnects = 0;

  @override
  Stream<ConnectionStatus> build() => Stream.value(const ConnectionStatus.connected());

  @override
  Future<void> reconnect(ProfileEntity? profile, {bool restart = false}) async {
    if (++reconnects == 1) await first.future;
  }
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

  // #3211: the connection kept the old settings until yet another one was changed
  test('a setting changed while the one before fails to apply is still applied', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final connection = _Connection();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        environmentProvider.overrideWithValue(Environment.dev),
        appDirectoriesProvider.overrideWith(_Directories.new),
        connectionRepositoryProvider.overrideWithValue(_Repo()),
        connectionNotifierProvider.overrideWith(() => connection),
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
    await pumpEventQueue();
    expect(connection.reconnects, 1);
    await container.read(ConfigOptions.mtu.notifier).update(1400);
    await container.pump();
    connection.first.completeError(StateError('failed'));
    await pumpEventQueue();
    // once for the change that came meanwhile; the failed one alone is not tried again
    expect(connection.reconnects, 2);
  });
}
