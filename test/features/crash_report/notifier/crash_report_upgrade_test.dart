import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/crash_report/notifier/crash_report_notifier.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Updating the app while connected ends the old version's run without a stop, which the core
/// keeps as an unclean exit. It is no crash of the new version, at its first start or any later one.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late List<CrashReport> reports;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('crash-report-upgrade');
    reports = [];
    SharedPreferences.setMockInitialValues({'intro_completed': true, 'crash_reports_version': '6.1.1+60101'});
  });

  tearDown(() => dir.deleteSync(recursive: true));

  CrashReport endedAt(DateTime time) {
    final stamp = '${time.toUtc().toIso8601String().substring(0, 19)}Z';
    return CrashReport(
      name: stamp.replaceAll(':', '-').replaceAll('Z', ''),
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: stamp,
    );
  }

  /// One start of the app at version 6.2.1: the reports its dialog offered.
  Future<List<String>> start() async {
    final offered = <String>[];
    final container = ProviderContainer(
      overrides: [
        appInfoProvider.overrideWith(_Info.new),
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        dialogNotifierProvider.overrideWith(() => _Dialogs(offered)),
        hiddifyCoreServiceProvider.overrideWith((ref) => HiddifyCoreService(ref, core: _Core(reports))),
      ],
    );
    await container.read(appDirectoriesProvider.future);
    await container.read(sharedPreferencesProvider.future);
    expect(container.read(Preferences.introCompleted), isTrue);
    await container.read(crashReportNotifierProvider.notifier).checkOnStart();
    container.dispose();
    return offered;
  }

  test("the end of the old version's run is offered at no start of the new one (#3037)", () async {
    reports = [endedAt(DateTime.now().subtract(const Duration(seconds: 25)))];
    expect(await start(), isEmpty);
    expect(await start(), isEmpty);
  });

  test('the next beta of a version is a new version, even with the same build number', () async {
    SharedPreferences.setMockInitialValues({'intro_completed': true, 'crash_reports_version': '6.2.1.b1+60201'});
    reports = [endedAt(DateTime.now().subtract(const Duration(seconds: 25)))];
    expect(await start(), isEmpty);
    expect(await start(), isEmpty);
  });

  test('a crash after the first start of the new version is offered once', () async {
    reports = [endedAt(DateTime.now().subtract(const Duration(seconds: 25)))];
    expect(await start(), isEmpty);
    // the reports' times have whole seconds, and one ahead of the clock is no crash seen yet
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    final crash = endedAt(DateTime.now());
    reports.add(crash);
    expect(await start(), [crash.name]);
    expect(await start(), isEmpty);
  });

  group('the same version installed again while connected (#3024)', () {
    late CrashReport updated;
    late File exit;

    setUp(() {
      SharedPreferences.setMockInitialValues({'intro_completed': true, 'crash_reports_version': '6.2.1+60201'});
      final time = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
      updated = endedAt(time);
      reports = [updated];
      final name = time.add(const Duration(seconds: 1)).toIso8601String().substring(0, 19).replaceAll(':', '-');
      exit = File('${dir.path}/app_crashes/$name-088-exit.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync('Android ended the app to update it (app.hiddify.com)\n\nreason: 16\nstatus: 0\n');
    });

    test('is no crash, also once the record of it is gone', () async {
      expect(await start(), isEmpty);
      exit.deleteSync();
      expect(await start(), isEmpty);
    });

    test('hides no crash from before it', () async {
      final crash = endedAt(DateTime.now().subtract(const Duration(minutes: 5)));
      reports = [crash, updated];
      expect(await start(), [crash.name]);
      exit.deleteSync();
      expect(await start(), isEmpty);
    });
  });

  group('a run the device closed is no crash (#3051)', () {
    late CrashReport closed;
    late File exit;

    setUp(() {
      SharedPreferences.setMockInitialValues({'intro_completed': true, 'crash_reports_version': '6.2.1+60201'});
      final time = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
      closed = endedAt(time);
      reports = [closed];
      final name = time.add(const Duration(seconds: 1)).toIso8601String().substring(0, 19).replaceAll(':', '-');
      exit = File('${dir.path}/app_crashes/$name-088-exit.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync('The app was force stopped or cleared from recent apps\n\nreason: 10\nstatus: 0\n');
    });

    test('is not shown, also once the record of it is gone', () async {
      expect(await start(), isEmpty);
      expect(await start(), isEmpty);
      exit.deleteSync();
      expect(await start(), isEmpty);
    });

    group('with the kill switch on', () {
      void prefs({required bool hidden}) => SharedPreferences.setMockInitialValues({
        'intro_completed': true,
        'crash_reports_version': '6.2.1+60201',
        'kill-switch': true,
        'hide_closed_by_device': hidden,
      });

      test('is shown, once', () async {
        prefs(hidden: false);
        expect(await start(), [closed.name]);
        expect(await start(), isEmpty);
      });

      test('is not shown once the user wants no more of them', () async {
        prefs(hidden: true);
        expect(await start(), isEmpty);
      });
    });

    test('leaves how it ended in the log, once', () async {
      final logged = <String>[];
      final subscription = Logger.root.onRecord.listen((record) => logged.add(record.message));
      addTearDown(subscription.cancel);
      await start();
      await start();
      expect(logged.where((message) => message.contains('The app was force stopped')), hasLength(1));
    });

    test('hides no crash from before it', () async {
      final crash = endedAt(DateTime.now().subtract(const Duration(minutes: 5)));
      reports = [crash, closed];
      expect(await start(), [crash.name]);
      exit.deleteSync();
      expect(await start(), isEmpty);
    });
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
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

class _Dialogs extends DialogNotifier {
  _Dialogs(this.offered);

  final List<String> offered;

  @override
  Future<void> showCrashReport() async => offered.add(ref.read(crashReportNotifierProvider)!.name);
}

class _Core extends CoreInterface {
  _Core(List<CrashReport> reports) {
    fgClient = _Client(reports);
  }

  @override
  Stream<CoreStatus>? get managedStatus => const Stream.empty();
}

class _Client extends Fake implements CoreClient {
  _Client(this.reports);

  final List<CrashReport> reports;

  @override
  ResponseFuture<CrashReportList> listCrashReports(Empty request, {CallOptions? options}) =>
      _Response(CrashReportList(reports: reports));
}

class _Response extends Fake implements ResponseFuture<CrashReportList> {
  _Response(this.value);

  final CrashReportList value;

  @override
  Future<S> then<S>(FutureOr<S> Function(CrashReportList value) onValue, {Function? onError}) =>
      Future.value(value).then(onValue, onError: onError);
}
