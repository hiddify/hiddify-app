import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/details/profile_chain_section.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Dialogs extends DialogNotifier {
  _Dialogs({required this.agree});
  final bool agree;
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

void main() {
  Future<(_Dialogs, List<UserOverride>)> pump(
    WidgetTester tester, {
    UserOverride? start,
    Map<String, dynamic>? headers,
    bool agree = true,
  }) async {
    SharedPreferences.setMockInitialValues({'chain-status': 'unblocker'});
    final prefs = await SharedPreferences.getInstance();
    final dialogs = _Dialogs(agree: agree);
    final changes = <UserOverride>[];
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        sharedPreferencesProvider.overrideWith((ref) => prefs),
        dialogNotifierProvider.overrideWith(() => dialogs),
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
