import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/about/widget/about_page.dart';
import 'package:hiddify/features/about/widget/build_versions.dart';
import 'package:hiddify/features/app_update/data/app_update_data_providers.dart';
import 'package:hiddify/features/app_update/data/app_update_repository.dart';
import 'package:hiddify/features/app_update/model/app_update_failure.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/app_update/notifier/app_update_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The About page tells how a check started there ended. The checks the app makes by itself, every
/// hour while it runs, are not its business: an ignored release was offered again.
void main() {
  testWidgets('only a check started in About is answered there', (tester) async {
    SharedPreferences.setMockInitialValues({'ignored_release_version': '9.0.0'});
    final offered = <String>[];
    final container = ProviderContainer(
      overrides: [
        appInfoProvider.overrideWith(_Info.new),
        appUpdateRepositoryProvider.overrideWithValue(_Releases()),
        coreVersionProvider.overrideWith((ref) => null),
        dialogNotifierProvider.overrideWith(() => _Dialogs(offered)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appInfoProvider.future);
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AboutPage()),
      ),
    );
    await tester.pump();

    expect(await container.read(appUpdateNotifierProvider.notifier).autoCheck(), isNull);
    await tester.pump();
    expect(offered, isEmpty);

    await tester.tap(find.text(t.pages.about.checkForUpdate));
    await tester.pump();
    await tester.pump();
    expect(offered, ['9.0.0']);
  });
}

class _Dialogs extends DialogNotifier {
  _Dialogs(this.offered);

  final List<String> offered;

  @override
  Future<void> showNewVersion({
    required String currentVersion,
    required RemoteVersionEntity newVersion,
    required bool canIgnore,
  }) async => offered.add(newVersion.fullVersion);
}

class _Releases implements AppUpdateRepository {
  @override
  TaskEither<AppUpdateFailure, RemoteVersionEntity> getLatestVersion({
    bool includePreReleases = false,
    Release release = Release.general,
  }) => TaskEither.right(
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

class _Info extends AppInfo {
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
