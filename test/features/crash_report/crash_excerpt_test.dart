import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/logger/crash/app_crash_store_io.dart';
import 'package:hiddify/features/crash_report/data/crash_excerpt.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory working;

  setUp(() => working = Directory.systemTemp.createTempSync('crash_excerpt'));
  tearDown(() => working.deleteSync(recursive: true));

  test('a core crash starts at the panic, not at what the core wrote before it', () {
    final report = Directory(p.join(working.path, 'crash_reports', '2026-11-13T19-48-43'))..createSync(recursive: true);
    File(p.join(report.path, 'go.log')).writeAsStringSync(
      'some warning a library printed\n'
      'panic: runtime error: invalid memory address or nil pointer dereference\n'
      '[signal SIGSEGV: segmentation violation code=0x1 addr=0x0 pc=0x1234]\n\n'
      'goroutine 42 [running]:\n'
      'github.com/sagernet/sing-box/outbound.(*URLTest).loop(...)\n',
    );
    final excerpt = readCrashExcerpt(
      working,
      CrashReport(name: '2026-11-13T19-48-43', source: 'crash_reports', isCrash: true),
    )!;
    expect(excerpt.headline, 'panic: runtime error: invalid memory address or nil pointer dereference');
    expect(excerpt.text, isNot(contains('some warning')));
    expect(excerpt.text, contains('goroutine 42 [running]'));
  });

  test('a hang report reads as the operation that hung, with its own goroutines first', () {
    final report = Directory(p.join(working.path, 'crash_reports', '2026-12-05T12-00-00-hang'))
      ..createSync(recursive: true);
    File(p.join(report.path, 'go.log')).writeAsStringSync(
      "hang: the core's start is stuck: it has run for 15s\n\n"
      'operation: start, began 2026-12-05T11:59:45Z\n'
      'the goroutines that run the operation:\n\n'
      '1 @ 0x1\n#\t0x1\tgithub.com/sagernet/sing-box/protocol/warp.(*WARPEndpoint).Start+0x1\t/endpoint_warp.go:1\n',
    );
    final excerpt = readCrashExcerpt(
      working,
      CrashReport(name: '2026-12-05T12-00-00-hang', source: 'crash_reports', isCrash: true),
    )!;
    expect(excerpt.headline, "hang: the core's start is stuck: it has run for 15s");
    expect(excerpt.text, contains('WARPEndpoint).Start'));
  });

  test('a long crash is cut to what a link can carry', () {
    File(p.join(working.path, 'stderr.log')).writeAsStringSync('fatal error: concurrent map writes\n${'x' * 9000}\n');
    final excerpt = readCrashExcerpt(working, CrashReport(name: 'stderr.log', source: 'stderr.log'))!;
    expect(excerpt.headline, 'fatal error: concurrent map writes');
    expect(excerpt.text.length, lessThan(3100));
  });

  test('only the app crashes that ended the process are offered', () {
    final directory = Directory(p.join(working.path, appCrashDirectory))..createSync();
    File(p.join(directory.path, '2026-11-13T10-00-00-000-dart.txt')).writeAsStringSync('Flutter error\n');
    File(
      p.join(directory.path, '2026-11-13T11-00-00-000-android.txt'),
    ).writeAsStringSync('Uncaught java.lang.IllegalStateException: boom\n\nthread: main\n');
    File(p.join(directory.path, '2026-11-13T12-00-00-000-native.txt')).writeAsStringSync('Native crash in x\n');

    final reports = appCrashReports(working);
    expect(reports.map((r) => r.name), ['2026-11-13T11-00-00-000-android.txt', '2026-11-13T12-00-00-000-native.txt']);
    expect(reports.first.crashedAt, '2026-11-13T11:00:00Z');
    expect(readCrashExcerpt(working, reports.first)!.headline, 'Uncaught java.lang.IllegalStateException: boom');
    // every one goes in the zip, the dart one too
    expect(appCrashFiles(working), hasLength(3));
  });

  test('an unclean exit says how Android ended that run, and the exit is no report of its own', () {
    final directory = Directory(p.join(working.path, appCrashDirectory))..createSync();
    // an earlier run's exit, and the one of the run that ended without a stop
    File(
      p.join(directory.path, '2026-12-06T08-00-00-000-exit.txt'),
    ).writeAsStringSync('The app was stopped by the user (force stop, or cleared from recent apps) (x)\n');
    File(p.join(directory.path, '2026-12-06T09-32-51-123-exit.txt')).writeAsStringSync(
      'Android ended the app because the device was low on memory (app.hiddify.com)\n\n'
      'time: 2026-12-06T09:32:51Z\nreason: 3\n',
    );
    final report = CrashReport(
      name: '2026-12-06T09-32-47',
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: '2026-12-06T09:32:47Z',
    );

    final excerpt = readCrashExcerpt(working, report)!;
    expect(
      excerpt.headline,
      'The VPN service ended without stopping: Android ended the app because the device was low on memory (app.hiddify.com)',
    );
    // the whole record of the end, not only its first line
    expect(excerpt.text, startsWith('Android ended the app because the device was low on memory'));
    expect(excerpt.text, contains('reason: 3'));
    expect(appCrashReports(working), isEmpty);

    // nothing recorded at that time (Android 10, another system): the general words
    final other = CrashReport(name: '2026-12-07T10-00-00', source: 'unclean_exits', crashedAt: '2026-12-07T10:00:00Z');
    expect(readCrashExcerpt(working, other)!.text, startsWith('The system ended the VPN service, or it crashed'));
  });

  test("an unclean exit takes the end Android recorded before the next run's start, however late", () {
    final directory = Directory(p.join(working.path, appCrashDirectory))..createSync();
    // the device slept: the last heartbeat 09:00, the kill at 12:00, the next run 12:05
    File(
      p.join(directory.path, '2026-12-06T12-00-00-000-exit.txt'),
    ).writeAsStringSync('The app was killed by signal 9, by the system or a battery or memory manager (x)\n');
    final archived = File(p.join(working.path, 'unclean_exits', '2026-12-06T09-00-00', 'heartbeat.json'))
      ..createSync(recursive: true)
      ..setLastModifiedSync(DateTime.utc(2026, 12, 6, 12, 5));
    final slept = CrashReport(
      name: '2026-12-06T09-00-00',
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: '2026-12-06T09:00:00Z',
    );
    expect(readCrashExcerpt(working, slept)!.text, startsWith('The app was killed by signal 9'));

    // a run that left no exit (a reboot), then a later run force stopped within a minute after
    // the next start: that stop is not this run's end
    archived.setLastModifiedSync(DateTime.utc(2026, 12, 6, 11, 59, 30));
    expect(readCrashExcerpt(working, slept)!.text, startsWith('The system ended the VPN service, or it crashed'));

    // a clock set back at the next start put the archive before the last heartbeat: the fixed window
    File(
      p.join(directory.path, '2026-12-06T09-01-00-000-exit.txt'),
    ).writeAsStringSync('Android ended the app because the device was low on memory (x)\n');
    archived.setLastModifiedSync(DateTime.utc(2026, 12, 6, 8));
    expect(readCrashExcerpt(working, slept)!.text, startsWith('Android ended the app because the device was low'));
  });

  test("a later run's unclean exit bounds the end of an earlier one archived late", () {
    final directory = Directory(p.join(working.path, appCrashDirectory))..createSync();
    // the run's own exit is gone; a later run, with its own heartbeat at 11:00, ended at 11:30
    File(
      p.join(directory.path, '2026-12-06T11-30-00-000-exit.txt'),
    ).writeAsStringSync('The app was killed by signal 9, by the system or a battery or memory manager (x)\n');
    File(p.join(working.path, 'unclean_exits', '2026-12-06T09-00-00', 'heartbeat.json'))
      ..createSync(recursive: true)
      ..setLastModifiedSync(DateTime.utc(2026, 12, 6, 12));
    Directory(p.join(working.path, 'unclean_exits', '2026-12-06T11-00-00')).createSync();
    final early = CrashReport(
      name: '2026-12-06T09-00-00',
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: '2026-12-06T09:00:00Z',
    );
    expect(readCrashExcerpt(working, early)!.text, startsWith('The system ended the VPN service, or it crashed'));
  });

  test('an end for memory on iOS says so, with the last numbers', () {
    CrashReport ended(String name, String heartbeat) {
      File(p.join(working.path, 'unclean_exits', name, 'heartbeat.json'))
        ..createSync(recursive: true)
        ..writeAsStringSync(heartbeat);
      return CrashReport(name: name, source: 'unclean_exits', isCrash: true, crashedAt: '2026-12-25T06:34:59Z');
    }

    final memory = ended(
      '2026-12-25T06-34-59',
      '{"up_seconds":97,"footprint_mb":48.1,"left_mb":1.8,"go_total_mb":37.9,"out_of_memory":true}',
    );
    expect(endedForMemory(working, memory), isTrue);
    expect(
      readCrashExcerpt(working, memory)!.headline,
      'iOS ended the VPN for its memory (48.1 MB used, 1.8 MB left)',
    );
    final other = ended('2026-12-25T09-41-19', '{"up_seconds":3099,"footprint_mb":38.6,"left_mb":11.3}');
    expect(endedForMemory(working, other), isFalse);
    expect(readCrashExcerpt(working, other)!.headline, 'The VPN service ended without stopping');
  });

  test("an unclean exit carries the run's last heartbeat", () {
    File(p.join(working.path, 'unclean_exits', '2026-12-06T09-00-00', 'heartbeat.json'))
      ..createSync(recursive: true)
      ..writeAsStringSync('{\n  "started_at": "2026-12-06T01:00:00Z",\n  "up_seconds": 28800,\n  "connections": 12\n}\n');
    final report = CrashReport(
      name: '2026-12-06T09-00-00',
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: '2026-12-06T09:00:00Z',
    );
    final excerpt = readCrashExcerpt(working, report)!;
    expect(excerpt.headline, 'The VPN service ended without stopping');
    expect(
      excerpt.text,
      endsWith('last heartbeat: { "started_at": "2026-12-06T01:00:00Z", "up_seconds": 28800, "connections": 12 }'),
    );
  });

  test('records each error once and keeps the newest ten', () {
    openAppCrashStore(working.path);
    recordAppCrash('dart', 'same error');
    recordAppCrash('dart', 'same error');
    expect(appCrashFiles(working), hasLength(1));
    for (var i = 0; i < 15; i++) {
      recordAppCrash('dart', 'error $i');
    }
    expect(appCrashFiles(working), hasLength(10));
    expect(appCrashFiles(working).last.readAsStringSync(), 'error 14');
  });

  test('a run the device ended to save memory or battery is no crash (#3009)', () {
    final directory = Directory(p.join(working.path, appCrashDirectory))..createSync();
    final report = CrashReport(
      name: '2026-12-21T12-18-29',
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: '2026-12-21T12:18:29Z',
    );
    // nothing recorded (Android 10 and older, desktop): it may have crashed
    expect(closedByDevice(working, report), isFalse);

    final exit = File(p.join(directory.path, '2026-12-21T12-18-37-756-exit.txt'));
    bool closed(int reason, [int status = 0]) {
      exit.writeAsStringSync('Android ended the app\n\nreason: $reason\nstatus: $status\n');
      return closedByDevice(working, report);
    }

    expect(closed(13), isTrue); // OneKeyClean
    expect(closed(10), isTrue); // force stop, or cleared from recent apps
    expect(closed(3), isTrue); // low memory
    expect(closed(2, 9), isTrue); // SIGKILL
    expect(closed(2, 6), isFalse); // SIGABRT
    expect(closed(1, 2), isFalse); // the app ended itself: a Go panic
    expect(closed(16), isFalse); // updated: battery settings are not the cause

    exit.renameSync(p.join(directory.path, '2026-12-21T12-18-37-756-native.txt'));
    expect(closedByDevice(working, report), isFalse);
  });

  test('a run ended by an update of the app or another change made on purpose (#3024)', () {
    final directory = Directory(p.join(working.path, appCrashDirectory))..createSync();
    final report = CrashReport(
      name: '2026-12-23T00-29-56',
      source: 'unclean_exits',
      isCrash: true,
      crashedAt: '2026-12-23T00:29:56Z',
    );
    expect(endedOnPurpose(working, report), isFalse);

    final exit = File(p.join(directory.path, '2026-12-23T00-30-06-088-exit.txt'));
    bool ended(int reason, [String description = 'x']) {
      exit.writeAsStringSync('Android ended the app (app.hiddify.com: $description)\n\nreason: $reason\nstatus: 0\n');
      return endedOnPurpose(working, report);
    }

    expect(ended(16, 'stop app.hiddify.com due to killDueToPackageUpdate'), isTrue);
    expect(ended(10, 'stop app.hiddify.com due to installPackageLI'), isTrue); // Android 11 to 13
    expect(ended(8), isTrue); // a permission changed
    expect(ended(11), isTrue); // the Android user stopped
    expect(ended(15), isTrue); // the app disabled
    expect(ended(10, 'stop app.hiddify.com due to from pid 1234'), isFalse); // force stopped
    expect(ended(3), isFalse); // low memory
    expect(ended(1), isFalse); // the app ended itself: a Go panic

    ended(16);
    exit.renameSync(p.join(directory.path, '2026-12-23T00-30-06-088-native.txt'));
    expect(endedOnPurpose(working, report), isFalse);
  });
}
