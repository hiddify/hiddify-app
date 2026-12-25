import 'dart:io';

import 'package:flutter/foundation.dart';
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

/// How long after a run's last heartbeat its process may have ended, when the time the next run
/// archived it is not known or cannot be right: the core writes one every 10 s (hcore heartbeat.go heartbeatEvery).
const _exitAfterHeartbeat = Duration(minutes: 2);

/// Of a GitHub link's 8 KB, what is left for the crash once the rest is in.
const _maxText = 3000;
const _maxLines = 60;

/// Where a Go crash begins in what the core wrote to stderr, or the report of an operation that
/// hung (hcore/diagnostics.go crashMarker).
final _goCrash = RegExp(r'^(panic: |fatal error: |runtime: |SIG[A-Z]+: |\[signal |hang: )', multiLine: true);

/// The app's crash files, oldest first. The browser has no files of its own: none there.
List<File> appCrashFiles(Directory workingDir) {
  if (kIsWeb) return [];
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
        // Android's reason goes in the headline, the whole record of the end and the last
        // heartbeat in the text: they are what tells a system kill from a crash (#2852).
        final exit = _exitOf(workingDir, report);
        final heartbeat = _heartbeatOf(workingDir, report);
        // iOS says nothing when it ends the VPN for its memory: the core tells it by what was left
        final forMemory = endedForMemory(workingDir, report);
        final memory = _memoryOf(heartbeat);
        final text = [
          if (exit != null) ...[
            exit.text,
            '($appCrashDirectory/${p.basename(exit.file.path)}, unclean_exits/${report.name})',
          ] else
            'The system ended the VPN service, or it crashed, while it ran (unclean_exits/${report.name}).',
          if (heartbeat != null) 'last heartbeat: $heartbeat',
        ].join('\n');
        return (
          headline: exit != null
              ? 'The VPN service ended without stopping: ${exit.headline}'
              : forMemory
              ? 'iOS ended the VPN for its memory$memory'
              : 'The VPN service ended without stopping',
          text: text.length > _maxText ? '${text.substring(0, _maxText)}\n…' : text,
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

/// Whether iOS most likely ended the run of an unclean_exits [report] for its memory (hcore heartbeat.go
/// endedForMemory). It is a fault of ours, unlike [closedByDevice], so a report is asked for.
bool endedForMemory(Directory workingDir, CrashReport report) {
  if (report.source != 'unclean_exits') return false;
  return _heartbeatOf(workingDir, report)?.contains('"out_of_memory":true') ?? false;
}

/// ` (48.1 MB used, 1.8 MB left)` of a [heartbeat], or ''.
String _memoryOf(String? heartbeat) {
  String? field(String name) => RegExp('"$name":([0-9.]+)').firstMatch(heartbeat ?? '')?.group(1);
  final used = field('footprint_mb');
  final left = field('left_mb');
  return used == null || left == null ? '' : ' ($used MB used, $left MB left)';
}

/// Android's reasons (ApplicationExitInfo) for a process the device ended to save memory or
/// battery, or that was cleared from recent apps: low memory, excessive resource use, a force stop,
/// a phone maker's cleaner (other), the freezer. A kill by signal counts with SIGKILL only.
const _deviceKillReasons = {3, 9, 10, 13, 14};
const _signaled = 2;
const _sigKill = 9;

/// Android's reasons for a process it ended because of something done to the app or the device: a
/// permission changed, the Android user stopped, the app disabled, the app updated (Android 14 on).
const _endedOnPurposeReasons = {8, 11, 15, 16};

/// Android 11 to 13 record an update as a force stop, told apart by the description only.
const _forceStopped = 10;
final _updateDescription = RegExp(r'due to installPackageLI\b');

/// Whether the run of an unclean_exits [report] ended because the device closed the app, which is no
/// crash of it: the report is worded for that (#3009). False when Android recorded nothing.
bool closedByDevice(Directory workingDir, CrashReport report) {
  if (report.source != 'unclean_exits') return false;
  final exit = _exitOf(workingDir, report);
  if (exit == null || _kind(exit.file) != 'exit') return false;
  final reason = _field(exit.text, 'reason');
  return _deviceKillReasons.contains(reason) || (reason == _signaled && _field(exit.text, 'status') == _sigKill);
}

/// Whether the run of an unclean_exits [report] ended by an update of the app, or by another change
/// the user or an administrator made that Android ends the process for. Nothing went wrong, so it is not
/// offered as a report at all. The version cannot tell it: the same one may be installed again (#3024).
bool endedOnPurpose(Directory workingDir, CrashReport report) {
  if (report.source != 'unclean_exits') return false;
  final exit = _exitOf(workingDir, report);
  if (exit == null || _kind(exit.file) != 'exit') return false;
  final reason = _field(exit.text, 'reason');
  return _endedOnPurposeReasons.contains(reason) ||
      (reason == _forceStopped && _updateDescription.hasMatch(exit.headline));
}

/// The number of a `name: number` line of an exit file (AppCrashRecorder.kt describe).
int? _field(String text, String name) =>
    int.tryParse(RegExp('^$name: (\\d+)\$', multiLine: true).firstMatch(text)?.group(1) ?? '');

/// What Android recorded about how the run of an unclean_exits [report] ended (AppCrashRecorder.kt):
/// the first app crash file written between its last heartbeat and the next run's start. The
/// process ended once in between, so what Android recorded there is that end. Null on Android 10
/// and older, other systems, or when nothing was recorded.
({File file, String headline, String text})? _exitOf(Directory workingDir, CrashReport report) {
  final seen = DateTime.tryParse(report.crashedAt);
  if (seen == null) return null;
  try {
    // The next run's core archived the heartbeat at its setup (heartbeat.go archiveUncleanExit),
    // so the file's time bounds the end. A device asleep stops the heartbeat, and a kill hours
    // after the last one is still this run's; a fixed window missed it, and could take the end of
    // a later run that left no heartbeat (a reboot) for this one.
    final heartbeat = File(p.join(workingDir.path, 'unclean_exits', report.name, 'heartbeat.json'));
    final archived = heartbeat.existsSync() ? heartbeat.lastModifiedSync().toUtc() : null;
    // a clock set back (a reboot before the time is synced) can put the archive before the last
    // heartbeat: the fixed window is used then.
    var end = archived != null && !archived.isBefore(seen) ? archived : seen.add(_exitAfterHeartbeat);
    // The heartbeat file is per setup mode, so a run whose first setup had another mode leaves it
    // for a later one, and runs in between end in the window too. A later run's last heartbeat
    // came after this run had ended: it bounds the end as well.
    final exits = Directory(p.join(workingDir.path, 'unclean_exits'));
    if (exits.existsSync()) {
      for (final directory in exits.listSync().whereType<Directory>()) {
        final later = DateTime.tryParse(_stamp(p.basename(directory.path)));
        if (later != null && later.isAfter(seen) && later.isBefore(end)) end = later;
      }
    }
    for (final file in appCrashFiles(workingDir)) {
      if (_kind(file) == 'dart') continue;
      final time = DateTime.tryParse(_time(file));
      // the file name has whole seconds, the heartbeat's directory too
      if (time == null || time.isBefore(seen) || time.isAfter(end)) continue;
      final excerpt = _excerpt(file.readAsStringSync(), 0);
      if (excerpt != null) return (file: file, headline: excerpt.headline, text: excerpt.text);
    }
  } catch (_) {
    // an app crash file that cannot be read: the unclean exit still says what the core knows
  }
  return null;
}

/// The core's last heartbeat of an unclean_exits [report] (hcore heartbeat.go heartbeatRecord): when
/// the service started and was last seen, its memory and connections, on one line. Null when gone.
String? _heartbeatOf(Directory workingDir, CrashReport report) {
  try {
    final file = File(p.join(workingDir.path, 'unclean_exits', report.name, 'heartbeat.json'));
    final content = file.readAsStringSync().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (content.isEmpty) return null;
    return content.length > 500 ? '${content.substring(0, 500)}…' : content;
  } catch (_) {
    return null;
  }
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
String _time(File file) => _stamp(p.basename(file.path));

/// A report or crash file name's leading `2026-11-13T19-48-43` as RFC 3339 in UTC, or ''.
String _stamp(String name) {
  if (name.length < 19) return '';
  final stamp = name.substring(0, 19);
  return '${stamp.substring(0, 10)}T${stamp.substring(11).replaceAll('-', ':')}Z';
}
