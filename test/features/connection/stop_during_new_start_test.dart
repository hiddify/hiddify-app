import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Directories extends AppDirectories {
  _Directories(this.dir);
  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

class _Interface implements CoreInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Counts the stops as the service does; [duringStop] is what happens while one runs.
class _Core implements HiddifyCoreService {
  @override
  int stopRequests = 0;
  int starts = 0;
  Future<void> Function()? duringStop;

  @override
  final CoreInterface core = _Interface();

  @override
  TaskEither<String, Unit> setup() => TaskEither.of(unit);

  @override
  TaskEither<String, Unit> changeOptions(SingboxConfigOption options) => TaskEither.of(unit);

  @override
  TaskEither<String, Unit> stop({bool byUser = true}) => TaskEither(() async {
    stopRequests++;
    final meanwhile = duringStop;
    duringStop = null;
    await meanwhile?.call();
    return right(unit);
  });

  @override
  TaskEither<ConnectionFailure, Unit> start(String path, String name, bool disableMemoryLimit) => TaskEither(() async {
    starts++;
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// A setting that needs a new start stops the connection and makes it again. The connect read the count of stops
// afresh, so the user's own stop during the app's was taken as already known, and the VPN came back.
void main() {
  /// The starts of the core after a change that needs a new one; [userStops]: the user disconnects while the app
  /// stops the core for it.
  Future<int> startsAfterChange({required bool userStops}) async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('new_start');
    addTearDown(() => dir.deleteSync(recursive: true));
    final core = _Core();
    final repository = Provider(
      (ref) => ConnectionRepositoryImpl(
        ref: ref,
        directories: (baseDir: dir, workingDir: dir, tempDir: dir),
        singbox: core,
        configOptionRepository: ref.read(configOptionRepositoryProvider),
        profilePathResolver: ProfilePathResolver(dir),
      ),
    );
    final container = ProviderContainer(overrides: [appDirectoriesProvider.overrideWith(() => _Directories(dir))]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appDirectoriesProvider.future);
    final profile = ProfileEntity.local(id: 'p', active: true, name: 'p', lastUpdate: DateTime(2026));
    final repo = container.read(repository);
    expect((await repo.connect(profile, false).run()).isRight(), isTrue);
    expect(core.starts, 1);

    await container.read(ConfigOptions.combineNetworks.notifier).update(true);
    // the options are read again, as the settings notifier of the app has them
    container.invalidate(configOptionRepositoryProvider);
    container.invalidate(repository);
    final changed = container.read(repository);
    // what the connection runs with
    await changed.applyConfigOption(profile).run();
    await container.read(ConfigOptions.combineNetworks.notifier).update(false);
    if (userStops) core.duringStop = () => repo.disconnect().run();
    expect((await changed.reconnect(profile, false).run()).isRight(), isTrue);
    return core.starts - 1;
  }

  test('a change that needs a new start stops the core and starts it again', () async {
    expect(await startsAfterChange(userStops: false), 1);
  });

  test('a stop of the user during it keeps the VPN off', () async {
    expect(await startsAfterChange(userStops: true), 0);
  });
}
