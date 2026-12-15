import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/crash_report/notifier/crash_report_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:protobuf/protobuf.dart';

CrashReport _exit(String time) => CrashReport(
  name: time.replaceAll(':', '-').replaceAll('Z', ''),
  source: 'unclean_exits',
  isCrash: true,
  crashedAt: time,
);

void main() {
  final now = DateTime.utc(2026, 12, 6, 12);

  test('offers the newest crash not offered yet', () {
    final older = _exit('2026-12-06T08:00:00Z');
    final newer = _exit('2026-12-06T09:00:00Z');
    final offered = CrashReportNotifier.crashToOffer([older, newer], now: now, seenKey: '', seenAt: '');
    expect(offered, newer);
    expect(
      CrashReportNotifier.crashToOffer([older, newer], now: now, seenKey: newer.name, seenAt: newer.crashedAt),
      isNull,
    );
  });

  test('an older crash is not offered again once the newer one offered is gone (#2852)', () {
    final older = _exit('2026-12-06T08:00:00Z');
    final newer = _exit('2026-12-06T09:00:00Z');
    // the newer report was offered, then pruned: only the older one is listed
    expect(CrashReportNotifier.crashToOffer([older], now: now, seenKey: newer.name, seenAt: newer.crashedAt), isNull);
    // a crash after the one offered is
    final later = _exit('2026-12-06T10:00:00Z');
    expect(
      CrashReportNotifier.crashToOffer([older, later], now: now, seenKey: newer.name, seenAt: newer.crashedAt),
      later,
    );
  });

  test('a live stderr file is offered again only for a new crash in it', () {
    final live = CrashReport(name: 'data/stderr.log', source: 'data/stderr.log', isCrash: true, crashedAt: '2026-12-06T09:00:00Z');
    const seenKey = 'data/stderr.log@2026-12-06T09:00:00Z';
    expect(
      CrashReportNotifier.crashToOffer([live], now: now, seenKey: seenKey, seenAt: '2026-12-06T09:00:00Z'),
      isNull,
    );
    final again = live.deepCopy()..crashedAt = '2026-12-06T11:00:00Z';
    expect(
      CrashReportNotifier.crashToOffer([again], now: now, seenKey: seenKey, seenAt: '2026-12-06T09:00:00Z'),
      again,
    );
  });

  test('a crash more than a day old, or no crash, is not offered', () {
    expect(CrashReportNotifier.crashToOffer([_exit('2026-12-05T08:00:00Z')], now: now, seenKey: '', seenAt: ''), isNull);
    final notCrash = _exit('2026-12-06T09:00:00Z')..isCrash = false;
    expect(CrashReportNotifier.crashToOffer([notCrash], now: now, seenKey: '', seenAt: ''), isNull);
  });

  test('a crash offered at a time ahead of the clock does not hide the later ones', () {
    final ahead = _exit('2027-01-01T00:00:00Z');
    final crash = _exit('2026-12-06T11:00:00Z');
    expect(
      CrashReportNotifier.crashToOffer([crash], now: now, seenKey: ahead.name, seenAt: ahead.crashedAt),
      crash,
    );
  });
}
