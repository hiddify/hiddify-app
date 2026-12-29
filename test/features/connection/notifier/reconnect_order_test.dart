import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/data/connection_data_providers.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Changes of the profile and the settings that come one after another, or while the app connects: the VPN ran
/// an older one than the app showed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Repo repo;
  late ProviderContainer container;
  late ConnectionNotifier notifier;

  Future<void> start(ConnectionStatus status) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repo = _Repo()..status.add(status);
    _Dialogs.shown = 0;
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        connectionRepositoryProvider.overrideWithValue(repo),
        activeProfileProvider.overrideWith(_NoProfile.new),
        dialogNotifierProvider.overrideWith(_Dialogs.new),
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
      ],
    );
    addTearDown(container.dispose);
    await container.listen(sharedPreferencesProvider.future, (_, _) {}).read();
    await container.listen(translationsProvider.future, (_, _) {}).read();
    container.listen(connectionNotifierProvider, (_, _) {});
    await container.read(connectionNotifierProvider.future);
    notifier = container.read(connectionNotifierProvider.notifier);
  }

  ProfileEntity profile(String id) => ProfileEntity.local(id: id, active: true, name: id, lastUpdate: DateTime(2026));
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  test('a profile picked while the app connects is applied once it is connected', () async {
    await start(const ConnectionStatus.connecting());
    final picked = notifier.reconnect(profile('B'));
    await settle();
    expect(repo.calls, isEmpty);
    repo.status.add(const ConnectionStatus.connected());
    await settle();
    expect(repo.calls, ['reconnect B']);
    repo.answers.removeAt(0).complete(right(unit));
    await picked;
  });

  test('changes one after another: one at a time, and the newest wins', () async {
    await start(const ConnectionStatus.connected());
    final all = [notifier.reconnect(profile('B'))];
    await settle();
    all.addAll([notifier.reconnect(profile('C')), notifier.reconnect(profile('D'))]);
    await settle();
    expect(repo.calls, ['reconnect B']);
    repo.answers.removeAt(0).complete(right(unit));
    await settle();
    expect(repo.calls, ['reconnect B', 'reconnect D']);
    repo.answers.removeAt(0).complete(right(unit));
    await Future.wait(all);
    expect(_Dialogs.shown, 0);
  });

  test('one that is refused leaves the connection usable, and the next change is applied', () async {
    await start(const ConnectionStatus.connected());
    final refused = notifier.reconnect(profile('B'));
    await settle();
    repo.answers.removeAt(0).complete(left(const ConnectionFailure.unexpected('refused')));
    await refused;
    expect(container.read(connectionNotifierProvider).requireValue.isConnected, isTrue);
    expect(_Dialogs.shown, 1);
    unawaited(notifier.reconnect(profile('C')));
    await settle();
    expect(repo.calls, ['reconnect B', 'reconnect C']);
    repo.answers.removeAt(0).complete(right(unit));
    await settle();
  });

  test('a disconnect ends the ones that wait', () async {
    await start(const ConnectionStatus.connecting());
    final waiting = notifier.reconnect(profile('B'));
    await settle();
    await notifier.abortConnection();
    repo.status.add(const ConnectionStatus.disconnected());
    await waiting;
    expect(repo.calls, ['disconnect']);
  });

  test('a restart a disconnect ended is not made by a later change', () async {
    await start(const ConnectionStatus.connecting());
    final waiting = notifier.reconnect(profile('B'), restart: true);
    await settle();
    await notifier.abortConnection();
    await waiting;
    repo.status.add(const ConnectionStatus.connected());
    await settle();
    unawaited(notifier.reconnect(profile('C')));
    await settle();
    expect(repo.calls, ['disconnect', 'reconnect C']);
    expect(repo.restarts, [false]);
    repo.answers.removeAt(0).complete(right(unit));
    await settle();
  });
}

class _NoProfile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

class _Dialogs extends DialogNotifier {
  static int shown = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> showCustomAlertFromErr(PresentableError err) async => shown++;
}

class _Repo implements ConnectionRepository {
  final status = StreamController<ConnectionStatus>();
  final calls = <String>[];
  final restarts = <bool>[];
  final answers = <Completer<Either<ConnectionFailure, Unit>>>[];

  @override
  TaskEither<ConnectionFailure, Unit> setup() => TaskEither.of(unit);

  @override
  Stream<ConnectionStatus> watchConnectionStatus() => status.stream;

  @override
  TaskEither<ConnectionFailure, Unit> reconnect(ProfileEntity activeProfile, bool disableMemoryLimit, {bool restart = false}) =>
      TaskEither(() {
        calls.add('reconnect ${activeProfile.name}');
        restarts.add(restart);
        answers.add(Completer());
        return answers.last.future;
      });

  @override
  TaskEither<ConnectionFailure, Unit> disconnect({bool byUser = true}) {
    calls.add('disconnect');
    return TaskEither.of(unit);
  }

  @override
  Future<void> releaseKillSwitch() async => calls.add('release');

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}
