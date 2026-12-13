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

  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    releases = _Releases();
    final container = ProviderContainer(
      overrides: [appInfoProvider.overrideWith(_AppInfo.new), appUpdateRepositoryProvider.overrideWithValue(releases)],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appInfoProvider.future);
    return container;
  }

  test('offers a newer release once a day by default', () async {
    final container = await containerWith({});
    final release = await container.read(appUpdateNotifierProvider.notifier).checkOnStart();
    expect(release?.version, '9.0.0');
    expect(releases.asked, 1);
  });

  test('does not look at all when the user turned it off', () async {
    final container = await containerWith({'flutter.auto_check_updates': false});
    final release = await container.read(appUpdateNotifierProvider.notifier).checkOnStart();
    expect(release, isNull);
    expect(releases.asked, 0);
  });

  test('a check from About still runs when it is off', () async {
    final container = await containerWith({'flutter.auto_check_updates': false});
    await container.read(appUpdateNotifierProvider.notifier).check();
    expect(releases.asked, 1);
  });
}

class _Releases implements AppUpdateRepository {
  int asked = 0;

  @override
  TaskEither<AppUpdateFailure, RemoteVersionEntity> getLatestVersion({
    bool includePreReleases = false,
    Release release = Release.general,
  }) {
    asked++;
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
  @override
  Future<AppInfoEntity> build() async => const AppInfoEntity(
    name: 'Hiddify',
    version: '6.0.0',
    buildNumber: '60000',
    release: Release.general,
    operatingSystem: 'windows',
    operatingSystemVersion: '10',
    environment: Environment.prod,
  );
}
