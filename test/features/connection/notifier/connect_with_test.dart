import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProfileEntity _profile(String id) =>
    ProfileEntity.local(id: id, active: true, name: id, lastUpdate: DateTime(2026));

class _Connection implements ConnectionRepository {
  _Connection(this.status);
  final ConnectionStatus status;
  final calls = <String>[];

  @override
  TaskEither<ConnectionFailure, Unit> setup() => TaskEither.of(unit);

  @override
  Stream<ConnectionStatus> watchConnectionStatus() async* {
    yield status;
    await Completer<void>().future;
  }

  @override
  TaskEither<ConnectionFailure, Unit> connect(ProfileEntity activeProfile, bool disableMemoryLimit) =>
      _call('connect ${activeProfile.id}');

  @override
  TaskEither<ConnectionFailure, Unit> reconnect(
    ProfileEntity activeProfile,
    bool disableMemoryLimit, {
    bool restart = false,
  }) => _call('reconnect ${activeProfile.id}');

  TaskEither<ConnectionFailure, Unit> _call(String name) => TaskEither(() async {
    calls.add(name);
    return right(unit);
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// Saves the active profile at once; who watches it hears of it a moment later, as from the database.
class _Profiles implements ProfileRepository {
  _Profiles(this.watched, this.before, this.becomes);
  final String? before;

  /// The active profile by the time it is looked for: another than the one set when the user changed it since.
  final String? becomes;
  final StreamController<ProfileEntity?> watched;

  @override
  TaskEither<ProfileFailure, Unit> setAsActive(String id) => TaskEither(() async {
    // as the database's stream: what is the same as before is not told
    if (becomes != before) Timer(const Duration(milliseconds: 50), () => watched.add(_active(becomes)));
    return right(unit);
  });

  @override
  Stream<Either<ProfileFailure, ProfileEntity?>> watchActiveProfile() => Stream.value(right(_active(becomes)));

  static ProfileEntity? _active(String? id) => id == null ? null : _profile(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Active extends ActiveProfile {
  _Active(this.watched);
  final StreamController<ProfileEntity?> watched;

  @override
  Stream<ProfileEntity?> build() => watched.stream;
}

class _Directories extends AppDirectories {
  _Directories(this.dir);
  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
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

  /// What the connection does for `connectWith('b')` while [before] is the active profile.
  Future<List<String>> connectWithB(ConnectionStatus status, {String? before = 'a', String? becomes = 'b'}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dir = Directory.systemTemp.createTempSync('connect_with');
    addTearDown(() => dir.deleteSync(recursive: true));
    final paths = ProfilePathResolver(dir);
    for (final id in ['a', 'b', 'c']) {
      paths.file(id)
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
    }
    final repo = _Connection(status);
    final watched = StreamController<ProfileEntity?>()..add(before == null ? null : _profile(before));
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        environmentProvider.overrideWithValue(Environment.dev),
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        connectionRepositoryProvider.overrideWithValue(repo),
        profileRepositoryProvider.overrideWith((ref) => _Profiles(watched, before, becomes)),
        activeProfileProvider.overrideWith(() => _Active(watched)),
      ],
    );
    addTearDown(container.dispose);
    await container.listen(sharedPreferencesProvider.future, (_, _) {}).read();
    await container.listen(translationsProvider.future, (_, _) {}).read();
    await container.listen(appDirectoriesProvider.future, (_, _) {}).read();
    await container.listen(appInfoProvider.future, (_, _) {}).read();
    await container.listen(profileRepositoryProvider.future, (_, _) {}).read();
    await container.listen(activeProfileProvider.future, (_, _) {}).read();
    container.listen(connectionNotifierProvider, (_, _) {});
    await container.read(connectionNotifierProvider.future);

    final notifier = container.read(connectionNotifierProvider.notifier);
    await notifier.connectWith('b');
    await notifier.followed();
    return repo.calls;
  }

  test('disconnected: connects with the new profile, not the one that was active', () async {
    expect(await connectWithB(const Disconnected()), ['connect b']);
  });

  // it waited forever, and connected whenever "b" was chosen later
  test('another profile chosen meanwhile: connects nothing', () async {
    expect(await connectWithB(const Disconnected(), becomes: 'c').timeout(const Duration(seconds: 5)), isEmpty);
  });

  // #3211: the watched profile is the same before and after, so it never told of a change
  test('no active profile before, and the new one deleted meanwhile: connects nothing', () async {
    final calls = connectWithB(const Disconnected(), before: null, becomes: null);
    expect(await calls.timeout(const Duration(seconds: 5)), isEmpty);
  });

  test('the profile before chosen again meanwhile: connects nothing', () async {
    expect(await connectWithB(const Disconnected(), becomes: 'a').timeout(const Duration(seconds: 5)), isEmpty);
  });

  test('connected: the connection follows to the new profile, and is not turned off', () async {
    expect(await connectWithB(const Connected()), ['reconnect b']);
  });
}
