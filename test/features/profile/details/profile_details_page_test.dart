import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/details/profile_details_notifier.dart';
import 'package:hiddify/features/profile/details/profile_details_page.dart';
import 'package:hiddify/features/profile/details/profile_details_state.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A profile whose save ends when the test says so.
class _Details extends ProfileDetailsNotifier {
  // made in the test, so its future runs in the test's fake time
  late final Completer<bool> saving;
  int saves = 0;

  @override
  Future<ProfileDetailsState> build(String id) async => ProfileDetailsState(
    loadingState: const AsyncData(null),
    profile: ProfileEntity.local(id: id, active: false, name: 'my profile', lastUpdate: DateTime(2026)),
    config: const AsyncLoading(),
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

/// The Save button of the profile details page (issue 2993): the page may be left while the save
/// runs, and it must not use its `ref` when the save ends; the save's own toast or error dialog is the
/// only message.
void main() {
  late Translations t;
  late _Details details;
  late _Notifications notifications;

  setUp(() async {
    t = await AppLocale.en.build();
    details = _Details();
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
          profileDetailsNotifierProvider('p').overrideWith(() => details),
          profileLockProvider.overrideWith((ref, profile) => Future.value(ProfileLock.open)),
          profileProxyListProvider('p').overrideWith((ref) => Future.value(const <ProfileProxy>[])),
          inAppNotificationControllerProvider.overrideWithValue(notifications),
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
}
