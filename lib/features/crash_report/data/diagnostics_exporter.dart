import 'dart:convert';
import 'dart:io';

import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/logger/logger_setup.dart';
import 'package:hiddify/features/crash_report/data/app_diagnostics.dart';
import 'package:hiddify/features/crash_report/data/crash_excerpt.dart';
import 'package:hiddify/features/crash_report/data/readable_report.dart';
import 'package:hiddify/features/log/data/log_data_providers.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final _log = appLogger('Diagnostics');

/// The core keeps the request under its 4 MB receive limit: the app's logs, its log file on
/// desktop, the background core's zip and the rest together stay below [_maxRequestSize].
const _maxRequestSize = 3584 * 1024;
const _maxExtraFileSize = 1 << 20;
const _maxAppLogFileSize = 256 * 1024;
const _maxBackgroundZipSize = 2 << 20;

/// Of each log, its last lines, as the core cuts its own (hcore/diagnostics.go
/// maxDiagnosticsLogLines); the core keeps the whole zip under 10 MB.
const maxReportLogLines = 4000;
const _maxDescriptionLength = 4000;
const _maxAppCrashes = 5;
const _maxAppCrashSize = 128 * 1024;

final diagnosticsExporterProvider = Provider<DiagnosticsExporter>(DiagnosticsExporter.new);

/// A report the core wrote ([DiagnosticsExporter.export]), and whether its sensitive part (config,
/// logs, crashes) is encrypted to the key built into the core, so only the Hiddify team opens it.
typedef DiagnosticsReport = ({File file, bool encrypted});

/// Builds the zip the user sends after a crash or to report a problem: the app's own core gathers
/// its crash, OOM and power reports, stderr and core log files, the previous run's goroutine
/// snapshots and the sanitized config, and the app adds what the user wrote, what only the app
/// knows ([collectAppDiagnostics]), its in-memory logs, its log file, its own crashes and, when the
/// background core runs in another process with its own working directory, that core's own zip.
class DiagnosticsExporter {
  DiagnosticsExporter(this._ref);

  final Ref _ref;

  /// The report, made and encrypted by the core (hiddify-core/v2/hcore/diagnostics.go): its
  /// generic metadata readable, its sensitive part encrypted when the core has a key, unless
  /// [unencrypted] asks for it in the clear, for the user to look at.
  ///
  /// A core that cannot be set up writes nothing: the app then writes the readable part alone
  /// ([writeReadableReport]), with why the setup failed, the report a user most needs to send then.
  Future<DiagnosticsReport> export({String? description, bool unencrypted = false}) async {
    final coreService = _ref.read(hiddifyCoreServiceProvider);
    final core = coreService.core;
    // extraFiles go in the encrypted part; genericFiles stay readable: stack traces of the app's
    // own code, nothing of the user's
    final extraFiles = <String, List<int>>{};
    final genericFiles = <String, List<int>>{};

    final text = description?.trim() ?? '';
    if (text.isNotEmpty) {
      extraFiles['description.txt'] = utf8.encode(
        text.length > _maxDescriptionLength ? text.substring(0, _maxDescriptionLength) : text,
      );
    }

    Map<String, Object?> info = const {};
    try {
      info = await collectAppDiagnostics(_ref);
      extraFiles['app-info.json'] = utf8.encode(const JsonEncoder.withIndent('  ').convert(info));
    } catch (e, stack) {
      _log.warning('collecting the app diagnostics failed: $e', e, stack);
    }

    extraFiles['app-logs.txt'] = lastLogLines(
      utf8.encode(logRing.records.map(formatRecord).join('\n')),
      _maxExtraFileSize,
    );

    // the app's errors across runs, the one that crashed among them; the ring above holds this
    // run only
    final file = _ref.read(logPathResolverProvider).appFile();
    try {
      if (file.existsSync()) extraFiles['app.log'] = lastLogLines(await file.readAsBytes(), _maxAppLogFileSize);
    } catch (e) {
      _log.info('the app log file could not be read: $e');
    }

    // the app's own crashes, newest first: a Dart error with its stack, and on Android a Java or
    // Kotlin crash, a native one, an ANR or how Android says a run ended otherwise (crash_excerpt.dart)
    final crashes = appCrashFiles(_ref.read(appDirectoriesProvider).requireValue.workingDir).reversed;
    for (final crash in crashes.take(_maxAppCrashes)) {
      try {
        genericFiles['app-crash-${crash.uri.pathSegments.last}'] = _tail(await crash.readAsBytes(), _maxAppCrashSize);
      } catch (e) {
        _log.info('the app crash ${crash.path} could not be read: $e');
      }
    }

    // the background core may not run at all: a few seconds, then go on without it
    try {
      final content = await core.backgroundDiagnostics(
        // in the clear: it goes inside this report's sensitive part, which is encrypted itself
        ExportDiagnosticsRequest(inline: true, unencrypted: true),
      );
      if (content != null) {
        final room =
            _maxRequestSize -
            [...extraFiles.values, ...genericFiles.values].fold(0, (sum, content) => sum + content.length);
        if (content.length <= _maxBackgroundZipSize && content.length <= room) {
          extraFiles['background-core.zip'] = content;
        } else {
          _log.info('the background core zip is too large to include: ${content.length} bytes');
        }
      }
    } catch (e) {
      _log.info('no diagnostics from the background core: $e');
    }

    final ExportDiagnosticsResponse response;
    try {
      response = await coreService.exportDiagnostics(
        ExportDiagnosticsRequest(
          extraFiles: extraFiles.entries,
          genericFiles: genericFiles.entries,
          unencrypted: unencrypted,
        ),
      );
    } on CoreSetupFailure catch (failure) {
      _log.warning('the core cannot be set up, the report holds only what is readable: $failure');
      final file = await writeReadableReport(
        directory: _ref.read(appDirectoriesProvider).requireValue.tempDir,
        setupError: failure.message,
        appInfo: info,
        genericFiles: genericFiles,
      );
      return (file: file, encrypted: false);
    }
    _log.info('diagnostics written to ${response.path}, encrypted: ${response.encrypted}');
    return (file: File(response.path), encrypted: response.encrypted);
  }

  /// The newest [max] bytes: the end of a log is what led up to the problem.
  static List<int> _tail(List<int> content, int max) =>
      content.length > max ? content.sublist(content.length - max) : content;
}

/// The last [maxReportLogLines] lines of a log, and of those no more than its newest [maxSize]
/// bytes.
List<int> lastLogLines(List<int> content, int maxSize) {
  const newline = 0x0A;
  final oldest = content.length > maxSize ? content.length - maxSize : 0;
  // the newline a log ends with begins no line
  var lines = content.isNotEmpty && content.last == newline ? 0 : 1;
  for (var i = content.length - 1; i >= oldest; i--) {
    if (content[i] != newline) continue;
    if (lines == maxReportLogLines) return content.sublist(i + 1);
    lines++;
  }
  return oldest == 0 ? content : content.sublist(oldest);
}
