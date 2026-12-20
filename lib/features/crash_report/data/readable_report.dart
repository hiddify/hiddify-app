import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:hiddify/features/crash_report/data/report_scrub.dart';

/// The sections of the app's diagnostics that the core repeats in a report's readable
/// metadata.json (hiddify-core/v2/hcore/diagnostics.go appSummarySections).
const readableAppSections = ['app', 'system', 'connection', 'profiles', 'core', 'settings'];

/// Writes the report of an app whose core cannot be set up, into [directory], and returns it.
///
/// The core writes every other report and encrypts its sensitive part to the Hiddify team's key,
/// and with no core there is nothing to encrypt with: this one holds only what the core's own
/// report keeps readable. That is the build, the system, the state and the settings without
/// secrets ([readableAppSections] of [appInfo]), why the setup failed, and the app's own crashes
/// ([genericFiles], named as in the core's app/ folder). No log or config. Its text is scrubbed
/// as the core scrubs every report ([scrubReportText]).
Future<File> writeReadableReport({
  required Directory directory,
  required String setupError,
  required Map<String, Object?> appInfo,
  required Map<String, List<int>> genericFiles,
  DateTime? now,
}) async {
  final time = (now ?? DateTime.now()).toUtc();
  final stamp = time.toIso8601String().substring(0, 19).replaceAll(':', '-');
  final folder = 'diagnostics-$stamp';
  final metadata = <String, Object?>{
    'exportedAt': '${time.toIso8601String().substring(0, 19)}Z',
    'os': Platform.operatingSystem,
    'coreState': 'SETUP_FAILED',
    'coreSetupError': setupError,
    'encrypted': false,
    for (final section in readableAppSections)
      if (appInfo.containsKey(section)) section: appInfo[section],
  };
  final archive = Archive()
    ..add(ArchiveFile.string('$folder/README.txt', _readme))
    ..add(
      ArchiveFile.string(
        '$folder/metadata.json',
        scrubReportText(const JsonEncoder.withIndent('  ').convert(metadata)),
      ),
    );
  for (final MapEntry(key: name, value: content) in genericFiles.entries) {
    archive.add(ArchiveFile.string('$folder/app/$name', scrubReportText(utf8.decode(content, allowMalformed: true))));
  }
  await directory.create(recursive: true);
  final file = File('${directory.path}${Platform.pathSeparator}hiddify-$folder.zip');
  await file.writeAsBytes(ZipEncoder().encodeBytes(archive), flush: true);
  return file;
}

const _readme = '''
Hiddify diagnostics, written by the app: its core could not be set up.

The core writes every other report and encrypts its logs and config to the Hiddify team's key.
Without a core there is nothing to encrypt with, so this report holds only what is readable in
every report, scrubbed of addresses, links and secrets:

  metadata.json   the build, the system, the state, the settings without secrets, and why the
                  core could not be set up (coreSetupError)
  app/            the app's own crashes, with their stack traces

No log, no config.
''';
