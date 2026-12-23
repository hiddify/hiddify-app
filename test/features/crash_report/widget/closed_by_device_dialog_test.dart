import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/crash_report/notifier/crash_report_notifier.dart';
import 'package:hiddify/features/crash_report/widget/closed_by_device_dialog.dart';
import 'package:hiddify/features/crash_report/widget/crash_report_dialog.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The device closed the app (#3051): what to do about it comes first, the report only when asked for.
void main() {
  const platform = MethodChannel('com.hiddify.app/platform');
  late Directory dir;
  late List<String> calls;
  late bool ignoring;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('closed-by-device');
    calls = [];
    ignoring = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<(ProviderContainer, Translations)> show(
    WidgetTester tester, {
    int reason = 10,
    AppLocale locale = AppLocale.en,
    Size size = const Size(412, 915),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    File('${dir.path}/app_crashes/2026-12-06T09-00-01-088-exit.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync('The app was ended\n\nreason: $reason\nstatus: 0\n');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(platform, (call) async {
      calls.add(call.method);
      if (call.method == 'request_ignore_battery_optimizations') ignoring = true;
      return call.method != 'is_ignoring_battery_optimizations' || ignoring;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(platform, null));
    final t = (await tester.runAsync(locale.build))!;
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        crashReportNotifierProvider.overrideWith(_Crash.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appDirectoriesProvider.future);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(),
          routes: [GoRoute(path: 'crash', builder: (_, _) => const Scaffold(body: CrashReportDialog()))],
        ),
      ],
      initialLocation: '/crash',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => Directionality(
            textDirection: locale == AppLocale.fa ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, t);
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('says what to do; the report opens only when asked for', (tester) async {
    final (_, t) = await show(tester);
    expect(find.byType(ClosedByDeviceDialog), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('The app was ended'), findsNothing);
    await tap(tester, t.dialogs.crashReport.closedByDeviceSteps.sendReport);
    expect(find.byType(ClosedByDeviceDialog), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a crash opens the report at once', (tester) async {
    await show(tester, reason: 5);
    expect(find.byType(ClosedByDeviceDialog), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('the battery button goes once the optimization is off', (tester) async {
    final (_, t) = await show(tester);
    final label = t.dialogs.crashReport.closedByDeviceSteps.batteryButton;
    await tap(tester, label);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, contains('request_ignore_battery_optimizations'));
    expect(find.text(label), findsNothing);
  });

  testWidgets('turned off on the settings page, it is gone when the user is back', (tester) async {
    final (_, t) = await show(tester);
    final s = t.dialogs.crashReport.closedByDeviceSteps;
    await tap(tester, s.appSettings);
    expect(calls, contains('open_app_settings'));
    ignoring = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text(s.batteryButton), findsNothing);
  });

  testWidgets('only "Don\'t show again" is kept', (tester) async {
    var (container, t) = await show(tester);
    await tap(tester, t.dialogs.crashReport.trace.gotIt);
    expect(find.byType(CrashReportDialog), findsNothing);
    expect(container.read(Preferences.hideClosedByDevice), isFalse);
    await tester.pumpWidget(const SizedBox());
    (container, t) = await show(tester);
    await tap(tester, t.dialogs.crashReport.closedByDeviceSteps.dontShowAgain);
    expect(find.byType(CrashReportDialog), findsNothing);
    expect(container.read(Preferences.hideClosedByDevice), isTrue);
  });

  for (final locale in [AppLocale.en, AppLocale.fa, AppLocale.fr, AppLocale.ru]) {
    testWidgets('fits a small phone in ${locale.languageCode}', (tester) async {
      await show(tester, locale: locale, size: const Size(320, 568));
      expect(tester.takeException(), isNull);
    });
  }
}

class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

class _Crash extends CrashReportNotifier {
  @override
  CrashReport? build() => CrashReport(
    name: '2026-12-06T09-00-00',
    source: 'unclean_exits',
    isCrash: true,
    crashedAt: '2026-12-06T09:00:00Z',
  );
}
