import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/details/profile_chain_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Dialogs extends DialogNotifier {
  _Dialogs({required this.agree, this.pick});
  final bool agree;

  /// The title picked in the profile picker, and the titles it offered.
  final String? pick;
  List<String> offered = [];

  @override
  Future<T?> showSettingPicker<T>({
    required String title,
    bool showFlag = false,
    required T selected,
    required List<T> options,
    required String Function(T e) getTitle,
    VoidCallback? onReset,
    Widget? Function(T e)? getSecondary,
  }) async {
    offered = options.map(getTitle).toList();
    return options.where((e) => getTitle(e) == pick).firstOrNull;
  }

  final asked = <ChainMode>[];

  @override
  Future<bool> askChainConsent(ChainMode mode) async {
    asked.add(mode);
    return agree;
  }
}

class _Notifications extends InAppNotificationController {
  @override
  void showErrorToast(String message) {}
}

ProfileEntity _other(String id) => ProfileEntity.local(id: id, active: false, name: 'name-$id', lastUpdate: DateTime(2026));

class _Profiles extends ProfilesNotifier {
  @override
  Stream<List<ProfileEntity>> build() => Stream.value([_other('p'), _other('b'), _other('c')]);
}

void main() {
  Future<(_Dialogs, List<UserOverride>)> pump(
    WidgetTester tester, {
    UserOverride? start,
    Map<String, dynamic>? headers,
    bool agree = true,
    String? pickProfile,
  }) async {
    SharedPreferences.setMockInitialValues({'chain-status': 'unblocker'});
    final prefs = await SharedPreferences.getInstance();
    final dialogs = _Dialogs(agree: agree, pick: pickProfile);
    final changes = <UserOverride>[];
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        dialogNotifierProvider.overrideWith(() => dialogs),
        profilesNotifierProvider.overrideWith(_Profiles.new),
        inAppNotificationControllerProvider.overrideWithValue(_Notifications()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: ProfileChainSection(
              profile: ProfileEntity.local(
                id: 'p',
                active: false,
                name: 'n',
                lastUpdate: DateTime(2026),
                userOverride: start,
                populatedHeaders: headers,
              ),
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    // the chain's icon moves for as long as it is on: no pumpAndSettle
    await tester.pump();
    return (dialogs, changes);
  }

  Future<void> pick(WidgetTester tester, String choice) async {
    await tester.tap(find.byType(ListTile));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(choice).last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets("says what the profile gets from the app's setting, and saves another choice", (tester) async {
    final (dialogs, changes) = await pump(tester, start: const UserOverride(keepTop: 3));
    expect(find.text('App setting (Proxy unblocker)'), findsOneWidget);
    await pick(tester, 'Off');
    expect(changes, [const UserOverride(keepTop: 3, chain: ChainStatus.off)]);
    expect(dialogs.asked, isEmpty);
  });

  testWidgets('extra security is chosen once its terms are agreed to', (tester) async {
    final (dialogs, changes) = await pump(tester);
    await pick(tester, 'Extra security');
    expect(dialogs.asked, hasLength(1));
    expect(changes.single.chain, ChainStatus.extraSecurity);
  });

  testWidgets('a decline of the terms changes nothing', (tester) async {
    final (dialogs, changes) = await pump(tester, agree: false);
    await pick(tester, 'Extra security');
    expect(dialogs.asked, hasLength(1));
    expect(changes, isEmpty);
  });

  // #3133
  testWidgets('offers the other profiles for the hop only while a chain is chosen', (tester) async {
    await pump(tester);
    expect(find.text('Select profile'), findsNothing);
    await pump(tester, start: const UserOverride(chain: ChainStatus.off, chainProfileId: 'b'));
    expect(find.text('Select profile'), findsNothing);

    final (dialogs, changes) = await pump(
      tester,
      start: const UserOverride(chain: ChainStatus.unblocker, keepTop: 3),
      pickProfile: 'name-b',
    );
    await tester.pump();
    await tester.tap(find.text('Select profile'));
    await tester.pump();
    expect(dialogs.offered, [startsWith('App setting ('), 'name-b', 'name-c']);
    expect(changes, [const UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'b', keepTop: 3)]);
    expect(dialogs.asked, isEmpty);
  });

  testWidgets("shows the picked profile, and goes back to the settings' hop once its terms are agreed to", (
    tester,
  ) async {
    const start = UserOverride(chain: ChainStatus.extraSecurity, chainProfileId: 'c');
    var (dialogs, changes) = await pump(tester, start: start);
    await tester.pump();
    expect(find.text('name-c'), findsOneWidget);
    await tester.tap(find.text('Select profile'));
    await tester.pump();
    final appSetting = dialogs.offered.first;

    (dialogs, changes) = await pump(tester, start: start, pickProfile: appSetting, agree: false);
    await tester.pump();
    await tester.tap(find.text('Select profile'));
    await tester.pump();
    expect(changes, isEmpty);

    (dialogs, changes) = await pump(tester, start: start, pickProfile: appSetting);
    await tester.pump();
    await tester.tap(find.text('Select profile'));
    await tester.pump();
    expect(changes, [const UserOverride(chain: ChainStatus.extraSecurity)]);
  });

  testWidgets('goes back to what the subscription asks for', (tester) async {
    final (_, changes) = await pump(
      tester,
      start: const UserOverride(chain: ChainStatus.off),
      headers: {'extra-security': 'psiphon'},
    );
    await pick(tester, 'Profile default (Extra security)');
    expect(changes.single.chain, isNull);
  });
}
