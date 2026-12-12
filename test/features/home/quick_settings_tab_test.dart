import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/home/widget/home_page.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // On a phone the shell's bottom navigation bar keeps the body above the system bar.
  // A wide layout (a tablet, a desktop window) has no such bar: the tab must still stand
  // on the safe area, not under the gesture bar that used to cut it in half.
  testWidgets('the quick settings tab stands on the safe area', (tester) async {
    const screen = Size(700, 900);
    const systemBar = 48.0;
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: systemBar);
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        appInfoProvider.overrideWith(_AppInfo.new),
        hasAnyProfileProvider.overrideWith((ref) => Stream.value(true)),
        activeProfileProvider.overrideWith(_NoActiveProfile.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appInfoProvider.future);
    await container.read(sharedPreferencesProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pump();

    final tab = find.ancestor(of: find.byIcon(Icons.arrow_drop_up_rounded), matching: find.byType(Material)).first;

    expect(tester.getBottomRight(tab).dy, screen.height - systemBar);
    // The content keeps clear of the system bar too: the gap it leaves for the tab stays under
    // the tab, so the active proxy footer is never covered by it nor drawn under the bar.
    expect(tester.getBottomRight(find.byType(CustomScrollView)).dy, screen.height - systemBar);
  });
}

class _NoActiveProfile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

class _AppInfo extends AppInfo {
  @override
  Future<AppInfoEntity> build() async => const AppInfoEntity(
    name: 'Hiddify',
    version: '6.0.0',
    buildNumber: '1',
    release: Release.general,
    operatingSystem: 'android',
    operatingSystemVersion: '12',
    environment: Environment.dev,
  );
}
