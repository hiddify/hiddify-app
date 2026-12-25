import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/crash_report/data/crash_excerpt.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

final _log = appLogger('CrashReport');

final crashReportNotifierProvider = NotifierProvider<CrashReportNotifier, CrashReport?>(CrashReportNotifier.new);

/// After a crash, the next run offers to send a report: the core archives what the crashed
/// process wrote to stderr, the app keeps its own crashes in app_crashes/ (crash_excerpt.dart),
/// and this shows the dialog once for the newest of them all. The name of the newest report the
/// user has seen is kept, so a crash is offered once, whether the user sent it or not. A run the
/// device ended instead of the app (memory, a cleaner, the user swiping it away) is no crash: it is shown
/// only with the kill switch on, when the user counts on the VPN to stay on.
/// On desktop the app starts the core's process again when it crashes, so a crash there is also
/// offered as soon as the core has come back, without waiting for the next run.
class CrashReportNotifier extends Notifier<CrashReport?> {
  @override
  CrashReport? build() {
    final crashes = ref.read(hiddifyCoreServiceProvider).core.coreCrashes.listen((_) => unawaited(_checkAfterCrash()));
    ref.onDispose(crashes.cancel);
    return null;
  }

  bool _checked = false;
  bool _offering = false;

  Future<void> _checkAfterCrash() async {
    if (!ref.read(Preferences.introCompleted)) return;
    try {
      final reports = await ref.read(hiddifyCoreServiceProvider).core.fgClient.listCrashReports(Empty());
      await _offer(reports.reports);
    } catch (e) {
      _log.debug('crash reports not available after the crash: $e');
    }
  }

  /// Called once the first frame is up. The core may still be setting up, so the list is asked
  /// for a few times before giving up for this run.
  Future<void> checkOnStart() async {
    if (_checked) return;
    _checked = true;
    if (!ref.read(Preferences.introCompleted)) return;
    final workingDir = ref.read(appDirectoriesProvider).requireValue.workingDir;
    if (PlatformUtils.isAndroid) await _androidExitsRecorded();
    await _dropStaleCrashes(workingDir);
    final app = appCrashReports(workingDir);
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final reports = await ref.read(hiddifyCoreServiceProvider).core.fgClient.listCrashReports(Empty());
        await _offer([...reports.reports, ...app]);
        return;
      } catch (e) {
        _log.debug('crash reports not available yet: $e');
        await Future<void>.delayed(const Duration(seconds: 3));
      }
    }
    // the core never answered: the app's own crashes are still worth offering
    await _offer(app);
  }

  /// Android writes how earlier runs ended (a native crash, an ANR) to the crash files on a thread
  /// of its own as the process starts (AppCrashRecorder.install), not to hold up the main thread:
  /// waited for here, or the newest crash would be offered only at the next start.
  Future<void> _androidExitsRecorded() async {
    try {
      final recorded = await const MethodChannel('com.hiddify.app/platform').invokeMethod<bool>('app_crashes_recorded');
      if (recorded != true) _log.warning('the exit reasons of earlier runs were not written in time');
    } on PlatformException catch (e) {
      _log.warning('waiting for the exit reasons of earlier runs failed', e);
    }
  }

  /// A crash from an older version, or more than a day old, is not offered: the cause is likely
  /// fixed, and the user would be asked about it again after every upgrade. The app's own crash
  /// files are deleted; the core's are only skipped, as _offer ignores what is old.
  Future<void> _dropStaleCrashes(Directory workingDir) async {
    final info = await ref.read(appInfoProvider.future);
    // with its beta: two betas of a version may have the same build number
    final version = '${info.fullVersion}+${info.buildNumber}';
    final upgraded = ref.read(Preferences.crashReportsVersion) != version;
    final now = DateTime.now().toUtc();
    for (final file in appCrashFiles(workingDir)) {
      final time = DateTime.tryParse(
        appCrashReports(workingDir).where((r) => r.name == p.basename(file.path)).firstOrNull?.crashedAt ?? '',
      );
      if (upgraded || (time != null && _isOld(time, now))) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
    }
    if (upgraded) {
      // What the core archived before this version is stale as well, at this start and at every later
      // one: the end of the old version's run, which updating while connected causes, was offered at
      // the second start (#3037). Written before the version, so an app closed in between does it again.
      await ref.read(Preferences.lastSeenCrashAt.notifier).update(now.toIso8601String());
      await ref.read(Preferences.crashReportsVersion.notifier).update(version);
    }
  }

  static bool _isOld(DateTime time, DateTime now) => now.difference(time) > const Duration(days: 1);

  Future<void> _offer(List<CrashReport> reports) async {
    // one dialog at a time: a crash while it is open is offered after it, by the next check
    if (_offering) return;
    // What the device ended is no crash: neither an update of the app nor a run it closed is shown (#3051).
    // With the kill switch on the user must know the VPN went off, unless they wanted no more of it.
    // A real crash from before either still is offered.
    final workingDir = ref.read(appDirectoriesProvider).requireValue.workingDir;
    final hideClosed = !ref.read(ConfigOptions.killSwitch) || ref.read(Preferences.hideClosedByDevice);
    final skipped = reports
        .where((report) => endedOnPurpose(workingDir, report) || (hideClosed && closedByDevice(workingDir, report)))
        .toSet();
    final newest = crashToOffer(
      reports.where((report) => !skipped.contains(report)).toList(),
      now: DateTime.now().toUtc(),
      seenKey: ref.read(Preferences.lastSeenCrashReport),
      seenAt: ref.read(Preferences.lastSeenCrashAt),
    );
    if (newest == null) return _markSeen(skipped);
    _log.info('new crash report ${newest.name} (${newest.source}), asking to send it');
    _logExcerpt(newest);
    _offering = true;
    try {
      state = newest;
      // Seen once it is shown, not once the dialog closes: a dialog left open, the app sent to
      // the background (to send the report through Telegram) and its process ended there, never
      // closed, and the same crash was offered at every start (#2852).
      await ref.read(Preferences.lastSeenCrashReport.notifier).update(_seenKey(newest));
      await ref.read(Preferences.lastSeenCrashAt.notifier).update(newest.crashedAt);
      await _markSeen(skipped);
      await ref.read(dialogNotifierProvider.notifier).showCrashReport();
    } finally {
      state = null;
      _offering = false;
    }
  }

  /// Moves [Preferences.lastSeenCrashAt] on to the newest of [reports], never back: only the last few of
  /// Android's records are kept, and once the one that tells how a run ended is gone, its
  /// report would look like a crash. Nothing is shown for them, so the log says how they ended.
  Future<void> _markSeen(Iterable<CrashReport> reports) async {
    for (final report in reports) {
      final time = DateTime.tryParse(report.crashedAt);
      final seen = DateTime.tryParse(ref.read(Preferences.lastSeenCrashAt));
      if (time == null || (seen != null && !time.isAfter(seen))) continue;
      await ref.read(Preferences.lastSeenCrashAt.notifier).update(report.crashedAt);
      _logExcerpt(report);
    }
  }

  /// What [report] says, in the app's log too: the log goes with any later report, also when this one
  /// is not sent or not offered, and tells what ended the run (#2852).
  void _logExcerpt(CrashReport report) {
    try {
      final workingDir = ref.read(appDirectoriesProvider).requireValue.workingDir;
      final excerpt = readCrashExcerpt(workingDir, report);
      if (excerpt == null) return;
      _log.warning('${report.source}/${report.name}: ${excerpt.headline}\n${excerpt.text}');
    } catch (e) {
      _log.debug('reading crash report ${report.name} failed: $e');
    }
  }

  /// The crash of [reports] to offer: the newest one that is a crash, no more than a day old, and
  /// newer than the one offered last ([seenKey], crashed at [seenAt]); null when there is none. The
  /// first start of a new version moves [seenAt] to its own time (_dropStaleCrashes). Only what
  /// crashed after the last offer counts: an older report left when the newer one is pruned (the
  /// core and the app keep a few of each) is not offered again.
  @visibleForTesting
  static CrashReport? crashToOffer(
    List<CrashReport> reports, {
    required DateTime now,
    required String seenKey,
    required String seenAt,
  }) {
    var seen = DateTime.tryParse(seenAt)?.toUtc();
    // a time ahead of the clock (the clock was set back since) would hide every later crash
    if (seen != null && seen.isAfter(now)) seen = null;
    final crashes = reports.where((report) {
      if (!report.isCrash) return false;
      final time = DateTime.tryParse(report.crashedAt)?.toUtc();
      if (time == null) return true;
      if (seen != null && !time.isAfter(seen)) return false;
      return !_isOld(time, now);
    }).toList()..sort((a, b) => a.crashedAt.compareTo(b.crashedAt));
    if (crashes.isEmpty) return null;
    final newest = crashes.last;
    return _seenKey(newest) == seenKey ? null : newest;
  }

  /// An archived report is named by its time, but a live stderr file (an engine that crashed and
  /// has not started again) keeps its name from one crash to the next, so its time tells them apart.
  static String _seenKey(CrashReport report) =>
      report.source == report.name ? '${report.name}@${report.crashedAt}' : report.name;
}
