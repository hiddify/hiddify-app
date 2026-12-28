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

/// Quitting the app, or deleting the active profile, after the core failed: the kill switch's firewall stayed,
/// and the computer was offline with no Hiddify open.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<String>> abort({bool failReconnect = false, bool stopFirst = false, bool atOnce = false}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _Repo(connected: failReconnect);
    final container = ProviderContainer(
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
    final notifier = container.read(connectionNotifierProvider.notifier);
    if (failReconnect) {
      final reconnected = notifier.reconnect(
        ProfileEntity.local(id: 'a', active: true, name: 'A', lastUpdate: DateTime(2026)),
      );
      if (stopFirst) {
        while (!atOnce && repo.calls.isEmpty) {
          await Future<void>.delayed(Duration.zero);
        }
        await notifier.abortConnection();
        repo.refuse.complete();
        await reconnected;
        expect(container.read(connectionNotifierProvider).hasError, isFalse, reason: 'the user asked for it');
        expect(_Dialogs.shown, 0);
        return repo.calls;
      }
      repo.refuse.complete();
      await reconnected;
      // refused before the core changed anything: the connection before it goes on, and says so
      expect(container.read(connectionNotifierProvider).requireValue.isConnected, isTrue);
    }
    await notifier.abortConnection();
    return repo.calls;
  }

  test('ending a connection that already failed releases the kill switch', () async {
    expect(await abort(), ['release']);
  });

  test('a disconnect during a reconnect ends in no error', () async {
    expect(await abort(failReconnect: true, stopFirst: true), ['reconnect', 'disconnect']);
    expect(await abort(failReconnect: true, stopFirst: true, atOnce: true), ['disconnect']);
  });

  // the VPN went on without its kill switch
  test('ending one whose reconnect failed stops the VPN', () async {
    expect(await abort(failReconnect: true), ['reconnect', 'disconnect']);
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
  _Repo({required this.connected});
  final bool connected;
  final calls = <String>[];
  final refuse = Completer<void>();

  @override
  TaskEither<ConnectionFailure, Unit> setup() => TaskEither.of(unit);

  @override
  Stream<ConnectionStatus> watchConnectionStatus() async* {
    yield connected
        ? const ConnectionStatus.connected()
        : const ConnectionStatus.disconnected(ConnectionFailure.unexpected('the core failed'));
    await Completer<void>().future;
  }

  @override
  TaskEither<ConnectionFailure, Unit> reconnect(ProfileEntity activeProfile, bool disableMemoryLimit, {bool restart = false}) {
    return TaskEither(() async {
      calls.add('reconnect');
      await refuse.future;
      return left(const ConnectionFailure.unexpected('refused'));
    });
  }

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
