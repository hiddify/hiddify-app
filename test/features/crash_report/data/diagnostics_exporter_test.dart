import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/db/provider/db_providers.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/logger/crash/app_crash_store_io.dart';
import 'package:hiddify/features/crash_report/data/app_diagnostics.dart';
import 'package:hiddify/features/crash_report/data/diagnostics_exporter.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/core_status.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A core that cannot be set up (a store it cannot open, hiddify-app#2707) writes no report, and
/// the app read its client, which a failed setup never made: "LateInitializationError: Field
/// 'fgClient' has not been initialized", and no report could be sent when one was most needed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late ProviderContainer container;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('diagnostics-exporter');
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer(
      overrides: [
        appDirectoriesProvider.overrideWith(() => _Directories(dir)),
        dbProvider.overrideWith((ref) => Db(NativeDatabase.memory())),
        hiddifyCoreServiceProvider.overrideWith((ref) => HiddifyCoreService(ref, core: _CoreThatCannotStart())),
      ],
    );
    await container.read(appDirectoriesProvider.future);
    await container.read(sharedPreferencesProvider.future);
  });

  tearDown(() {
    container.dispose();
    dir.deleteSync(recursive: true);
  });

  test("the settings in a report do not name the user's Wi-Fi networks or servers", () async {
    final preferences = container.read(sharedPreferencesProvider).requireValue;
    await preferences.setString('lan-sharing-trusted-wifi', 'Smith Family;ACME-Office');
    await preferences.setString('github-proxy', 'https://me:pw@ghproxy.example');
    await preferences.setBool('lan-sharing-trust-wired', true);
    await preferences.setString('selected_proxies', '{"select":"Smith DE 1"}');
    final info = await collectAppDiagnostics(container.read(Provider((ref) => ref)));
    final settings = info['settings']! as Map<String, Object?>;
    expect(settings['lan-sharing-trusted-wifi'], '<set>');
    expect(settings['github-proxy'], '<set>');
    expect(settings['selected_proxies'], '<set>');
    expect(settings['lan-sharing-trust-wired'], isTrue);
  });

  test('the settings in a report hold no key, also under a name the app does not know (#3023)', () async {
    const key = 'QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVphYmNkZWY=';
    final preferences = container.read(sharedPreferencesProvider).requireValue;
    await preferences.setString('warp-wireguard-config', '{"private-key":"$key","client-id":"Ab1c"}');
    await preferences.setString('extra-security-warp-license-key', 'abcd');
    await preferences.setString('some-old-setting', '{"privateKey":"short"}');
    await preferences.setString('another-old-setting', key);
    await preferences.setStringList('an-old-list', ['x', key]);
    await preferences.setString('a-long-setting', 'QUJD' * 10000); // took 19 seconds
    await preferences.setString('service-mode', 'vpn');
    await preferences.setString('hotkeys', '{"key":"F5"}');
    await preferences.setString('tls-fragment-size', '5-10');
    final watch = Stopwatch()..start();
    final info = await collectAppDiagnostics(container.read(Provider((ref) => ref)));
    expect(watch.elapsed, lessThan(const Duration(seconds: 12)));
    final settings = info['settings']! as Map<String, Object?>;
    expect(jsonEncode(settings), isNot(anyOf(contains(key), contains('Ab1c'), contains('abcd'), contains('short'))));
    expect(settings['warp-wireguard-config'], '<set>');
    expect(settings['an-old-list'], '<2 entries>');
    expect(settings['service-mode'], 'vpn');
    expect(settings['hotkeys'], '{"key":"F5"}');
    expect(settings['tls-fragment-size'], '5-10');
  });

  test('a core that cannot be set up gives a readable report with why, not an error', () async {
    File('${dir.path}/$appCrashDirectory/2026-12-13T23-14-00-000-dart.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'Bad state: lookup of sub.example.com from 192.0.2.7 failed\n#0 main (package:hiddify/main.dart:1)',
      );

    final report = await container.read(diagnosticsExporterProvider).export(description: 'my secret words');

    expect(report.encrypted, isFalse);
    final files = {
      for (final file in ZipDecoder().decodeBytes(report.file.readAsBytesSync()))
        if (file.isFile) file.name.split('/').skip(1).join('/'): utf8.decode(file.content as List<int>),
    };
    expect(files.keys, containsAll(['README.txt', 'metadata.json']));
    final metadata = jsonDecode(files['metadata.json']!) as Map<String, Object?>;
    expect(metadata['coreState'], 'SETUP_FAILED');
    expect(metadata['coreSetupError'], contains('database entry point either missing or corrupted'));
    expect(metadata['encrypted'], isFalse);
    expect(metadata, contains('app'), reason: 'the build, as in every report');
    // nothing that is only in the encrypted part of a core's report
    expect(files.keys.where((name) => name.startsWith('sensitive')), isEmpty);
    expect(files.values.join(), isNot(contains('my secret words')));
    // the app's own crash, scrubbed as the core scrubs it
    final crash = files.entries.singleWhere((e) => e.key.startsWith('app/app-crash-')).value;
    expect(crash, contains('lookup of <domain>.com from <ipv4> failed'));
  });
}

class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

/// A core whose setup fails, as on the phone of the report: its clients are never made.
class _CoreThatCannotStart extends CoreInterface {
  @override
  Stream<CoreStatus>? get managedStatus => const Stream.empty();

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async =>
      'core setup failed: read the gRPC server certificate: failed to open database AppSettings, error: database entry point either missing or corrupted';
}
