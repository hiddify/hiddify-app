import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/crash_report/data/diagnostics_exporter.dart';
import 'package:hiddify/features/crash_report/notifier/crash_report_notifier.dart';
import 'package:hiddify/features/crash_report/widget/crash_report_dialog.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The page that sends the report: on a phone, from its share sheet; on a desktop, which has none to
/// speak of, the file is saved and attached by hand.
void main() {
  late Translations t;
  late SharedPreferences preferences;

  setUp(() async {
    t = await AppLocale.en.build();
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  Future<void> showSendPage(WidgetTester tester, {bool canShare = false, List<File>? shared}) async {
    tester.view
      ..physicalSize = const Size(412, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        sharedPreferencesProvider.overrideWith((ref) => preferences),
        appDirectoriesProvider.overrideWith(_Directories.new),
        crashReportNotifierProvider.overrideWith(_NoCrash.new),
        diagnosticsExporterProvider.overrideWith(_Exporter.new),
        appInfoProvider.overrideWith(_Info.new),
        isAndroidTvProvider.overrideWith((ref) async => false),
        reportCanShareProvider.overrideWithValue(canShare),
        reportShareProvider.overrideWithValue((file) async {
          shared?.add(file);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appDirectoriesProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: CrashReportDialog())),
      ),
    );
    await tester.tap(find.text(t.common.kContinue));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
  }

  ButtonStyleButton button(WidgetTester tester, String label) => tester.widget(
    find.ancestor(of: find.text(label), matching: find.bySubtype<ButtonStyleButton>()).first,
  );

  testWidgets('on a phone the bot is started first, then the report is sent or downloaded (#3024)', (tester) async {
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(launcher, (_) async => true);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(launcher, null));
    final shared = <File>[];
    await showSendPage(tester, canShare: true, shared: shared);
    final s = t.dialogs.crashReport.steps;
    expect(button(tester, s.openBotButton).enabled, isTrue);
    expect(button(tester, s.sendTelegram).enabled, isFalse);
    // the file can be downloaded whatever comes of Telegram
    expect(button(tester, s.download).enabled, isTrue);
    expect(find.text(s.save), findsNothing);

    // the link's package lookup runs a process, which takes as long as the machine needs
    await tester.tap(find.text(s.openBotButton));
    for (var i = 0; i < 100 && !button(tester, s.sendTelegram).enabled; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
    expect(button(tester, s.sendTelegram).enabled, isTrue);
    await tester.tap(find.text(s.sendTelegram));
    await tester.pumpAndSettle();
    expect(shared.single.path, endsWith('hiddify-001.zip'));
  });

  testWidgets('on a phone every other way offers both download and share', (tester) async {
    await showSendPage(tester, canShare: true);
    final r = t.dialogs.crashReport;
    await tester.tap(find.text(r.email));
    await tester.pumpAndSettle();
    expect(find.text(t.common.share), findsOneWidget);
    expect(button(tester, t.common.share).enabled, isTrue);
  });

  testWidgets('on a desktop Telegram opens the bot before the report is saved (#3024)', (tester) async {
    await showSendPage(tester);
    final s = t.dialogs.crashReport.steps;
    // a bot takes a file only once it was started
    expect(button(tester, s.openBotButton).enabled, isTrue);
    expect(tester.getTopLeft(find.text(s.openBot)).dy, lessThan(tester.getTopLeft(find.text(s.save)).dy));
    expect(tester.getTopLeft(find.text(s.save)).dy, lessThan(tester.getTopLeft(find.text(s.attachInChat)).dy));
    expect(button(tester, t.common.save).enabled, isTrue);
  });

  testWidgets('email saves the report first, to have it at hand for the new message', (tester) async {
    await showSendPage(tester);
    final r = t.dialogs.crashReport;
    await tester.tap(find.text(r.email));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(r.steps.save)).dy, lessThan(tester.getTopLeft(find.text(r.steps.openMail)).dy));
    expect(button(tester, r.steps.openMailButton).enabled, isFalse);
  });

  testWidgets('the recommended pill is no wider than its tile', (tester) async {
    await showSendPage(tester);
    final tile = tester.getRect(
      find.ancestor(of: find.text('Telegram'), matching: find.byType(AnimatedContainer)).first,
    );
    final pill = tester.getRect(find.byIcon(Icons.auto_awesome_rounded));
    expect(pill.left, greaterThanOrEqualTo(tile.left));
    expect(tester.getRect(find.text(t.dialogs.crashReport.recommended)).right, lessThanOrEqualTo(tile.right));
  });
}

class _Info extends AppInfo {
  @override
  Future<AppInfoEntity> build() async => const AppInfoEntity(
    name: 'Hiddify',
    version: '6.2.1',
    buildNumber: '60201',
    release: Release.general,
    operatingSystem: 'android',
    operatingSystemVersion: '13',
    environment: Environment.prod,
  );
}

class _Directories extends AppDirectories {
  @override
  Future<Directories> build() async =>
      (baseDir: Directory.systemTemp, workingDir: Directory.systemTemp, tempDir: Directory.systemTemp);
}

class _NoCrash extends CrashReportNotifier {
  @override
  CrashReport? build() => null;
}

class _Exporter extends DiagnosticsExporter {
  _Exporter(super.ref);

  @override
  Future<DiagnosticsReport> export({String? description, bool unencrypted = false}) async =>
      (file: File('/tmp/hiddify-001.zip'), encrypted: true);
}
