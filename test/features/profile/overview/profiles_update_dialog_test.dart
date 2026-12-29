import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_run.dart';
import 'package:hiddify/features/profile/overview/profiles_update_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime.now();

  RemoteProfileEntity remote(String id) =>
      ProfileEntity.remote(id: id, active: false, name: id, url: 'https://example.com/$id', lastUpdate: now)
          as RemoteProfileEntity;

  ProviderContainer container() {
    final c = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())]);
    addTearDown(c.dispose);
    return c;
  }

  test('a run reports each step, then ends; closing its dialog keeps it only while it runs', () {
    final c = container();
    final run = c.read(profilesUpdateRunProvider.notifier);
    run.begin();
    expect(run.isRunning, isTrue);
    run.plan([remote('a'), remote('b')], localCount: 3);
    run.step('a', ProfileUpdateStep.updating);
    expect(c.read(profilesUpdateRunProvider)!.current!.profile.id, 'a');
    run.step('a', ProfileUpdateStep.updated);
    run.step('b', ProfileUpdateStep.failed, error: const ProfileFailure.unexpected(), failingSince: now);

    run.closed();
    expect(c.read(profilesUpdateRunProvider)!.expanded, isFalse, reason: 'minimized while it runs');

    run.finish();
    final state = c.read(profilesUpdateRunProvider)!;
    expect((state.done, state.total, state.updated, state.failures.length, state.localCount), (2, 2, 1, 1, 3));

    run.closed();
    expect(c.read(profilesUpdateRunProvider), isNull, reason: 'gone once it ended');
  });

  testWidgets('the summary counts updated, files and failed, and offers deleting the ones failing for days', (
    tester,
  ) async {
    final c = container();
    final t = await c.read(translationsProvider.future);
    final strings = t.pages.profiles.updateAll;
    final run = c.read(profilesUpdateRunProvider.notifier)
      ..begin()
      ..plan([remote('fresh'), remote('broken'), remote('dead'), remote('ok1'), remote('ok2')], localCount: 4)
      ..step('ok1', ProfileUpdateStep.updated)
      ..step('ok2', ProfileUpdateStep.updated)
      ..step('fresh', ProfileUpdateStep.updated)
      ..step(
        'broken',
        ProfileUpdateStep.failed,
        error: const ProfileFailure.unexpected(),
        failingSince: now.subtract(const Duration(hours: 5)),
      )
      ..step(
        'dead',
        ProfileUpdateStep.failed,
        error: const ProfileFailure.unexpected(),
        failingSince: now.subtract(const Duration(days: 4)),
      )
      ..finish();
    expect(run.isRunning, isFalse);

    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: Scaffold(body: ProfilesUpdateDialog())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(strings.doneTitle), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'updated');
    expect(find.text('4'), findsOneWidget, reason: 'files');
    expect(find.text('2'), findsOneWidget, reason: 'failed');
    expect(find.text(strings.local(count: 4)), findsOneWidget);

    // only the one failing for over 3 days is offered for deleting, and the user checks it
    expect(find.text(strings.stale.title), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'dead'), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'broken'), findsNothing);
    expect(find.text('broken'), findsOneWidget, reason: 'listed with its error');
    expect(find.text(strings.stale.delete(count: 0)), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'dead'));
    await tester.pump();
    expect(find.text(strings.stale.delete(count: 1)), findsOneWidget);
  });

  // hiddify-app#3143
  testWidgets('a subscription its server says is gone is offered for deleting at once', (tester) async {
    final c = container();
    final t = await c.read(translationsProvider.future);
    final strings = t.pages.profiles.updateAll;
    ProfileFailure http(DownloadProblem problem, int code) => ProfileFailure.download(problem, statusCode: code);
    c.read(profilesUpdateRunProvider.notifier)
      ..begin()
      ..plan([remote('gone'), remote('down')], localCount: 0)
      ..step('gone', ProfileUpdateStep.failed, error: http(DownloadProblem.notFound, 404), failingSince: now)
      ..step('down', ProfileUpdateStep.failed, error: http(DownloadProblem.serverError, 503), failingSince: now)
      ..finish();

    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: Scaffold(body: ProfilesUpdateDialog())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(strings.gone.title), findsOneWidget);
    expect(find.text(strings.stale.title), findsNothing, reason: 'it has not failed for 3 days');
    final tile = find.widgetWithText(CheckboxListTile, 'gone');
    expect(tester.widget<CheckboxListTile>(tile).value, isFalse, reason: 'the user picks');
    expect(find.widgetWithText(CheckboxListTile, 'down'), findsNothing);

    await tester.tap(tile);
    await tester.pump();
    expect(find.text(strings.stale.delete(count: 1)), findsOneWidget);
  });
}
