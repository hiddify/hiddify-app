import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/home/widget/switch_profile_hint.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _Profiles extends ProfilesNotifier {
  _Profiles(this._profiles);

  final List<ProfileEntity> _profiles;

  @override
  Stream<List<ProfileEntity>> build() => Stream.value(_profiles);
}

ProfileEntity _local(String id, String name) =>
    ProfileEntity.local(id: id, active: id == '1', name: name, lastUpdate: DateTime(2026));

/// The tip under the main profile card (#2882): shown only once a second
/// profile exists to switch to.
void main() {
  late Translations t;

  setUp(() async {
    t = await AppLocale.en.build();
  });

  Future<void> show(WidgetTester tester, List<ProfileEntity> profiles) async {
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        profilesNotifierProvider.overrideWith(() => _Profiles(profiles)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SwitchProfileHint())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('with one profile there is no tip', (tester) async {
    await show(tester, [_local('1', 'One')]);
    expect(find.text(t.pages.home.tapProfileToSwitch), findsNothing);
  });

  testWidgets('with a second profile the tip is shown', (tester) async {
    await show(tester, [_local('1', 'One'), _local('2', 'Two')]);
    expect(find.text(t.pages.home.tapProfileToSwitch), findsOneWidget);
  });
}
