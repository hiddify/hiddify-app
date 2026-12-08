import 'dart:io';

import 'package:hiddify/core/logger/crash/app_crash_store_io.dart' show appCrashDirectory;
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:path/path.dart' as p;

/// What crashed, short enough for an issue link or a mail body: [headline] is the exception's own
/// line, [text] the lines that follow it.
typedef CrashExcerpt = ({String headline, String text});

/// The kinds of app crash that ended the process (app_crash_store_io.dart, AppCrashRecorder.kt);
/// a `dart` one is an error the app went on after, and an `exit` one how Android says a run ended
/// otherwise (memory, a signal, the user), so they are sent along but offer no report.
const fatalAppCrashKinds = {'android', 'native', 'anr'};

/// How long after a run's last heartbeat its process may have ended: the core writes one every
/// 10 s (hcore heartbeat.go heartbeatEvery), and a sleeping device delays it a little.
const _exitAfterHeartbeat = Duration(minutes: 2);

/// Of a GitHub link's 8 KB, what is left for the crash once the rest is in.
const _maxText = 3000;
const _maxLines = 60;

/// Where a Go crash begins in what the core wrote to stderr, or the report of an operation that
/// hung (hcore/diagnostics.go crashMarker).
final _goCrash = RegExp(r'^(panic: |fatal error: |runtime: |SIG[A-Z]+: |\[signal |hang: )', multiLine: true);

/// The app's crash files, oldest first.
List<File> appCrashFiles(Directory workingDir) {
  final directory = Directory(p.join(workingDir.path, appCrashDirectory));
  if (!directory.existsSync()) return [];
  return directory.listSync().whereType<File>().where((f) => f.path.endsWith('.txt')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

/// The app's crashes that ended the process, as the core lists its own, so the dialog offers both.
List<CrashReport> appCrashReports(Directory workingDir) => [
  for (final file in appCrashFiles(workingDir))
    if (_kind(file) case final kind when fatalAppCrashKinds.contains(kind))
      CrashReport(name: p.basename(file.path), source: appCrashDirectory, isCrash: true, crashedAt: _time(file)),
];

/// What [report] says crashed, or null when its files are gone or say nothing.
CrashExcerpt? readCrashExcerpt(Directory workingDir, CrashReport report) {
  try {
    final String content;
    switch (report.source) {
      case appCrashDirectory:
        content = File(p.join(workingDir.path, appCrashDirectory, report.name)).readAsStringSync();
        return _excerpt(content, 0);
      case 'oom_reports':
        return (
          headline: 'The core ran out of memory',
          text: 'The core ran out of memory (oom_reports/${report.name}).',
        );
      case 'unclean_exits':
        // the core's heartbeat of a run that ended while it ran, with no stop (hcore heartbeat.go)
        final exit = _exitOf(workingDir, report);
        return (
          headline: 'The VPN service ended without stopping',
          text: exit != null
              ? '${exit.headline}\n(unclean_exits/${report.name}, $appCrashDirectory/${p.basename(exit.file.path)})'
              : 'The system ended the VPN service, or it crashed, while it ran (unclean_exits/${report.name}). '
                    'The report holds its last memory use.',
        );
      case 'crash_reports':
        content = File(p.join(workingDir.path, 'crash_reports', report.name, 'go.log')).readAsStringSync();
      default:
        // a live stderr file the core has not archived yet
        content = File(p.join(workingDir.path, report.name)).readAsStringSync();
    }
    final start = _goCrash.firstMatch(content)?.start ?? 0;
    return _excerpt(content, start);
  } catch (_) {
    return null;
  }
}

/// What Android recorded about how the run of an unclean_exits [report] ended (AppCrashRecorder.kt):
/// the first app crash file written at its last heartbeat or soon after. Null on Android 10 and
/// older, other systems, or when nothing was recorded.
({File file, String headline})? _exitOf(Directory workingDir, CrashReport report) {
  final seen = DateTime.tryParse(report.crashedAt);
  if (seen == null) return null;
  try {
    for (final file in appCrashFiles(workingDir)) {
      if (_kind(file) == 'dart') continue;
      final time = DateTime.tryParse(_time(file));
      // the file name has whole seconds, the heartbeat too
      if (time == null || time.isBefore(seen) || time.isAfter(seen.add(_exitAfterHeartbeat))) continue;
      final headline = _excerpt(file.readAsStringSync(), 0)?.headline;
      if (headline != null) return (file: file, headline: headline);
    }
  } catch (_) {
    // an app crash file that cannot be read: the unclean exit still says what the core knows
  }
  return null;
}

CrashExcerpt? _excerpt(String content, int start) {
  final lines = content.substring(start).split('\n');
  final headline = lines.firstWhere((line) => line.trim().isNotEmpty, orElse: () => '').trim();
  if (headline.isEmpty) return null;
  var text = lines.take(_maxLines).join('\n').trimRight();
  if (text.length > _maxText) text = '${text.substring(0, _maxText)}\n…';
  return (headline: headline.length > 200 ? '${headline.substring(0, 200)}…' : headline, text: text);
}

/// `2026-11-13T19-48-43[-2]-android.txt` → `android`.
String _kind(File file) {
  final name = p.basenameWithoutExtension(file.path);
  return name.substring(name.lastIndexOf('-') + 1);
}

/// The file name's time, as the core gives a report's: RFC 3339 in UTC.
String _time(File file) {
  final name = p.basename(file.path);
  if (name.length < 19) return '';
  final stamp = name.substring(0, 19);
  return '${stamp.substring(0, 10)}T${stamp.substring(11).replaceAll('-', ':')}Z';
}
