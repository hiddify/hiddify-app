import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/config_editor/config_editor_data.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hiddify/features/profile/details/profile_details_notifier.dart';
import 'package:hiddify/features/profile/details/profile_details_page.dart';
import 'package:hiddify/features/profile/details/profile_details_state.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A profile whose save ends when the test says so.
class _Details extends ProfileDetailsNotifier {
  _Details({this.config = const AsyncLoading()});

  final AsyncValue<EditableConfig> config;

  // made in the test, so its future runs in the test's fake time
  late final Completer<bool> saving;
  int saves = 0;

  @override
  Future<ProfileDetailsState> build(String id) async => ProfileDetailsState(
    loadingState: const AsyncData(null),
    profile: ProfileEntity.local(id: id, active: false, name: 'my profile', lastUpdate: DateTime(2026)),
    config: config,
    isDetailsChanged: true,
  );

  @override
  Future<bool> save() {
    saves++;
    saving = Completer<bool>();
    return saving.future;
  }
}

class _Notifications extends InAppNotificationController {
  final successes = <String>[];

  @override
  void showSuccessToast(String message, {ToastAction? action}) => successes.add(message);
}

/// A remote profile, with a link shorter than the page.
class _Remote extends _Details {
  @override
  Future<ProfileDetailsState> build(String id) async => ProfileDetailsState(
    loadingState: const AsyncData(null),
    profile: ProfileEntity.remote(
      id: id,
      active: false,
      name: 'my profile',
      url: 'https://example.com/sub',
      lastUpdate: DateTime(2026),
    ),
    config: const AsyncLoading(),
    isDetailsChanged: false,
  );
}

/// The Save button of the profile details page (issue 2993): the page may be left while the save
/// runs, and it must not use its `ref` when the save ends; the save's own toast or error dialog is the
/// only message.
void main() {
  late Translations t;
  late _Details details;
  late SharedPreferences preferences;
  late _Notifications notifications;
  final editorData = ConfigEditorData(
    ConfigSchema.decode(File('assets/config_editor/config_schema.json').readAsStringSync()),
    FieldDocs.decode(File('assets/config_editor/config_field_docs.json').readAsStringSync()),
  );

  setUp(() async {
    t = await AppLocale.en.build();
    details = _Details();
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    notifications = _Notifications();
  });

  Future<GoRouter> show(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
          routes: [GoRoute(path: 'details', builder: (_, _) => const ProfileDetailsPage(id: 'p'))],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => t),
          sharedPreferencesProvider.overrideWithValue(AsyncData(preferences)),
          profileDetailsNotifierProvider('p').overrideWith(() => details),
          profileLockProvider.overrideWith((ref, profile) => Future.value(ProfileLock.open)),
          profileProxyListProvider('p').overrideWith((ref) => Future.value(const <ProfileProxy>[])),
          inAppNotificationControllerProvider.overrideWithValue(notifications),
          configEditorDataProvider.overrideWith((ref) => editorData),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    // opened over home, as the profiles list opens it
    unawaited(router.push('/details'));
    // the editor's spinner never settles
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return router;
  }

  /// Enough frames for a page transition to end (one pump with a long duration is a single frame).
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('leaving the page while it saves', (tester) async {
    final router = await show(tester);
    await tester.tap(find.text(t.common.save));
    await tester.pump();
    expect(details.saves, 1);

    router.go('/');
    await frames(tester);
    expect(find.byType(ProfileDetailsPage), findsNothing);

    details.saving.complete(true);
    await frames(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('home'), findsOneWidget);
    expect(notifications.successes, isEmpty);
  });

  testWidgets('a failed save keeps the page and says nothing of success', (tester) async {
    await show(tester);
    await tester.tap(find.text(t.common.save));
    await tester.pump();
    details.saving.complete(false);
    await frames(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(ProfileDetailsPage), findsOneWidget);
    expect(notifications.successes, isEmpty);
  });

  testWidgets('a saved profile closes the page', (tester) async {
    await show(tester);
    await tester.tap(find.text(t.common.save));
    await tester.pump();
    details.saving.complete(true);
    await frames(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(ProfileDetailsPage), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  group('searching the proxies on a phone (issue 3034)', () {
    setUp(
      () => details = _Details(
        config: AsyncData((
          text: jsonEncode({
            'outbounds': [
              for (var i = 0; i < 12; i++)
                {'type': 'socks', 'tag': 'main $i', 'server': '5.6.7.$i', 'server_port': 1080},
            ],
          }),
          isJson: true,
        )),
      ),
    );

    Future<void> showOnPhone(WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester);
    }

    testWidgets('the results take the room of the details above the keyboard', (tester) async {
      await showOnPhone(tester);
      await tester.tap(find.byIcon(Icons.search_rounded));
      tester.view.viewInsets = const FakeViewPadding(bottom: 390);
      await frames(tester);
      await tester.enterText(find.byType(TextField), 'main');
      await frames(tester);
      expect(find.text('my profile'), findsNothing);
      final whole = [
        for (var i = 0; i < 12; i++)
          if (find.text('5.6.7.$i:1080').evaluate().isNotEmpty &&
              tester.getRect(find.text('5.6.7.$i:1080')).bottom <= 915 - 390)
            i,
      ];
      expect(whole.length, greaterThanOrEqualTo(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('what was typed in the details is there when the search closes', (tester) async {
      await showOnPhone(tester);
      await tester.enterText(find.byType(TextFormField).first, 'renamed');
      await tester.tap(find.byIcon(Icons.search_rounded));
      await frames(tester);
      expect(find.text('renamed'), findsNothing);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await frames(tester);
      expect(find.text('renamed').hitTestable(), findsOneWidget);
    });

    testWidgets('a save the details refuse closes the search and shows why', (tester) async {
      await showOnPhone(tester);
      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.tap(find.byIcon(Icons.search_rounded));
      await frames(tester);
      await tester.tap(find.text(t.common.save));
      await frames(tester);
      expect(details.saves, 0);
      expect(find.text(t.pages.profileDetails.form.emptyName).hitTestable(), findsOneWidget);
      expect(find.text('Add proxy'), findsOneWidget);
    });
  });

  testWidgets('the URL starts where the name does, and there is one filter', (tester) async {
    details = _Remote();
    await show(tester);
    final url = find.text('https://example.com/sub');
    expect(tester.getTopLeft(url).dx, tester.getTopLeft(find.text(t.common.url)).dx);
    // the page's opening transition is about to end
    expect(tester.getTopLeft(url).dx, closeTo(16, 1));
    expect(find.text(t.pages.proxies.filter.title), findsOneWidget);
    expect(find.text(t.pages.profileDetails.filter.keepNames), findsNothing);
  });
}
