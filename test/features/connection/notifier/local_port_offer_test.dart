import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connection/notifier/local_port_offer.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart' show IconData;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Windows refused the local proxy's port on every connect, and the app showed only the core's text (#3134).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PackageInfo.setMockInitialValues(appName: 'H', packageName: 'a', version: '1.0.0', buildNumber: '1', buildSignature: '');

  late ProviderContainer container;
  late _Connection repo;
  late _Dialogs dialogs;

  Future<ConnectionNotifier> start({
    required bool agree,
    int? free = 23456,
    ConnectionStatus status = const Disconnected(),
    Map<String, Object> saved = const {},
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    final prefs = await SharedPreferences.getInstance();
    final dir = Directory.systemTemp.createTempSync('local_port');
    addTearDown(() => dir.deleteSync(recursive: true));
    final paths = ProfilePathResolver(dir);
    paths.file('a')
      ..createSync(recursive: true)
      ..writeAsStringSync('{}');
    repo = _Connection(status, () => container.read(ConfigOptions.mixedPort));
    dialogs = _Dialogs(agree);
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        environmentProvider.overrideWithValue(Environment.dev),
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        connectionRepositoryProvider.overrideWithValue(repo),
        profileRepositoryProvider.overrideWith((ref) => _Profiles()),
        activeProfileProvider.overrideWith(_Active.new),
        dialogNotifierProvider.overrideWith(() => dialogs),
        localPortOfferProvider.overrideWith((ref) => _Offer(ref, free)),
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
    return container.read(connectionNotifierProvider.notifier);
  }

  // the dialog is not part of the connect
  Future<void> toggle(ConnectionNotifier notifier, {int calls = 1}) async {
    await notifier.toggleConnection();
    // however busy the machine is: what is to come has the time it takes, and then a moment for what must not come
    final watch = Stopwatch()..start();
    while ((repo.calls.length < calls || dialogs.shown.isEmpty) && watch.elapsed < const Duration(seconds: 15)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  test('agreed: the new port is saved and the app connects again with it', () async {
    final notifier = await start(agree: true);
    await toggle(notifier, calls: 2);
    expect(repo.calls, ['connect 12334', 'connect 23456']);
    expect(dialogs.shown, ['Port 12334 is unavailable']);
    expect(container.read(ConfigOptions.lanSharingPort), isNot(23456));
    expect(container.read(Preferences.startedByUser), isTrue);
  });

  test('declined: the port stays, and nothing connects', () async {
    final notifier = await start(agree: false);
    await toggle(notifier);
    expect(repo.calls, ['connect 12334']);
    expect(container.read(ConfigOptions.mixedPort), 12334);
    expect(container.read(Preferences.startedByUser), isFalse);
    expect(container.read(connectionNotifierProvider).value, isA<Disconnected>());
  });

  test('no free port, or a port of no setting: only says so', () async {
    var notifier = await start(agree: true, free: null);
    await toggle(notifier);
    expect(repo.calls, ['connect 12334']);
    expect(dialogs.shown, ['alert Port 12334 is unavailable']);

    notifier = await start(agree: true, saved: {'mixed-port': 5555});
    await toggle(notifier);
    expect(repo.calls, ['connect 5555']);
    expect(dialogs.shown, ['alert Port 12334 is unavailable']);
    expect(container.read(ConfigOptions.mixedPort), 5555);
  });

  test('a disconnect while the dialog is open: the port is saved, and nothing connects', () async {
    final notifier = await start(agree: true);
    // the tray connects and disconnects behind the dialog
    dialogs.meanwhile = () async {
      repo.status.add(const Connecting());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await notifier.abortConnection();
    };
    await toggle(notifier, calls: 2);
    expect(repo.calls, ['connect 12334', 'disconnect']);
    expect(container.read(ConfigOptions.mixedPort), 23456);
  });

  test('a changed setting that ends a running connection offers it too', () async {
    final notifier = await start(agree: true, status: const Connected());
    final done = notifier.reconnect(_profile);
    repo.status.add(const Disconnected());
    await done;
    expect(repo.calls, ['reconnect 12334', 'connect 23456']);
  });
}

final _profile = ProfileEntity.local(id: 'a', active: true, name: 'a', lastUpdate: DateTime(2026));

class _Offer extends LocalPortOffer {
  _Offer(super._ref, this.free);
  final int? free;

  @override
  Future<int?> findPort(Set<int> except) async => free;
}

class _Dialogs extends DialogNotifier {
  _Dialogs(this.agree);
  final bool agree;
  final shown = <String>[];
  Future<void> Function()? meanwhile;

  @override
  Future<void> showCustomAlertFromErr(PresentableError err) async => shown.add('alert ${err.type}');

  @override
  Future<bool> showConfirmation({
    required String title,
    required String message,
    IconData? icon,
    String? positiveBtnTxt,
  }) async {
    shown.add(title);
    await meanwhile?.call();
    return agree;
  }
}

/// Refuses the port 12334, whatever the settings say, on the first connect only.
class _Connection implements ConnectionRepository {
  _Connection(ConnectionStatus first, this.port) {
    status.add(first);
  }
  final int Function() port;
  final status = StreamController<ConnectionStatus>();
  final calls = <String>[];

  @override
  Stream<ConnectionStatus> watchConnectionStatus() => status.stream;

  @override
  TaskEither<ConnectionFailure, Unit> connect(ProfileEntity activeProfile, bool disableMemoryLimit) => _start('connect');

  @override
  TaskEither<ConnectionFailure, Unit> reconnect(
    ProfileEntity activeProfile,
    bool disableMemoryLimit, {
    bool restart = false,
  }) => _start('reconnect');

  TaskEither<ConnectionFailure, Unit> _start(String name) => TaskEither(() async {
    calls.add('$name ${port()}');
    return calls.length == 1 ? left(const ConnectionFailure.localPortUnavailable(12334)) : right(unit);
  });

  @override
  TaskEither<ConnectionFailure, Unit> disconnect({bool byUser = true}) {
    calls.add('disconnect');
    return TaskEither.of(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Profiles implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Active extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(_profile);
}

class _Directories extends AppDirectories {
  _Directories(this.dir);
  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}
