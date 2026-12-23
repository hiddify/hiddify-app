import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/app_update/data/app_update_data_providers.dart';
import 'package:hiddify/features/app_update/data/app_update_repository.dart';
import 'package:hiddify/features/app_update/model/app_update_failure.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/app_update/notifier/app_update_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// #2674: the daily check at start can be turned off in About; a check from About still runs.
void main() {
  late _Releases releases;

  Future<ProviderContainer> containerWith(
    Map<String, Object> stored, {
    String version = '6.0.0',
    String beta = '',
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    releases = _Releases();
    final container = ProviderContainer(
      overrides: [
        appInfoProvider.overrideWith(() => _AppInfo(version, beta)),
        appUpdateRepositoryProvider.overrideWithValue(releases),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appInfoProvider.future);
    return container;
  }

  test('offers a newer release once a day by default', () async {
    final container = await containerWith({});
    final release = await container.read(appUpdateNotifierProvider.notifier).autoCheck();
    expect(release?.version, '9.0.0');
    expect(releases.asked, 1);
  });

  test('does not look at all when the user turned it off', () async {
    final container = await containerWith({'flutter.auto_check_updates': false});
    final release = await container.read(appUpdateNotifierProvider.notifier).autoCheck();
    expect(release, isNull);
    expect(releases.asked, 0);
  });

  test('a beta is offered the release of its version', () async {
    final container = await containerWith({}, version: '9.0.0', beta: 'b2');
    expect((await container.read(appUpdateNotifierProvider.notifier).autoCheck())?.version, '9.0.0');
  });

  test('a beta the user ignored does not hide the release', () async {
    final container = await containerWith(
      {'flutter.ignored_release_version': '9.0.0.b2'},
      version: '9.0.0',
      beta: 'b1',
    );
    expect((await container.read(appUpdateNotifierProvider.notifier).autoCheck())?.version, '9.0.0');
  });

  test('a day passes between checks, six hours on the beta channel', () async {
    final sevenHoursAgo = DateTime.now().subtract(const Duration(hours: 7)).millisecondsSinceEpoch;
    final stored = {'flutter.last_update_check': sevenHoursAgo};
    var container = await containerWith(stored);
    expect(await container.read(appUpdateNotifierProvider.notifier).autoCheck(), isNull);
    expect(releases.asked, 0);

    container = await containerWith({...stored, 'flutter.beta_updates': true});
    final notifier = container.read(appUpdateNotifierProvider.notifier);
    expect((await notifier.autoCheck())?.version, '9.0.0');
    expect(await notifier.autoCheck(), isNull);
    expect(releases.asked, 1);
  });

  test('a check that failed is tried again', () async {
    final container = await containerWith({});
    final notifier = container.read(appUpdateNotifierProvider.notifier);
    releases.fails = true;
    expect(await notifier.autoCheck(), isNull);
    releases.fails = false;
    expect((await notifier.autoCheck())?.version, '9.0.0');
  });

  test('the release is not offered to itself', () async {
    final container = await containerWith({}, version: '9.0.0');
    expect(await container.read(appUpdateNotifierProvider.notifier).autoCheck(), isNull);
  });

  test('a check from About still runs when it is off', () async {
    final container = await containerWith({'flutter.auto_check_updates': false});
    await container.read(appUpdateNotifierProvider.notifier).check();
    expect(releases.asked, 1);
  });
}

class _Releases implements AppUpdateRepository {
  int asked = 0;
  bool fails = false;

  @override
  TaskEither<AppUpdateFailure, RemoteVersionEntity> getLatestVersion({
    bool includePreReleases = false,
    Release release = Release.general,
  }) {
    asked++;
    if (fails) return TaskEither.left(const AppUpdateFailure.unexpected());
    return TaskEither.right(
      RemoteVersionEntity(
        version: '9.0.0',
        buildNumber: '90000',
        releaseTag: 'v9.0.0',
        preRelease: false,
        url: 'https://github.com/hiddify/hiddify-app/releases/tag/v9.0.0',
        publishedAt: DateTime(2026, 12),
        flavor: Environment.prod,
      ),
    );
  }
}

class _AppInfo extends AppInfo {
  _AppInfo(this.version, this.beta);

  final String version;
  final String beta;

  @override
  Future<AppInfoEntity> build() async => AppInfoEntity(
    name: 'Hiddify',
    version: version,
    beta: beta,
    buildNumber: '60000',
    release: Release.general,
    operatingSystem: 'windows',
    operatingSystemVersion: '10',
    environment: Environment.prod,
  );
}
