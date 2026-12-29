import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a profile failing its updates for 3 days is no longer updated on its own', () {
    final now = DateTime(2026, 11, 4, 12);
    bool gaveUp(Duration? failing) =>
        ForegroundProfilesUpdateNotifier.gaveUp(failing == null ? null : now.subtract(failing), now);
    expect(gaveUp(null), isFalse);
    expect(gaveUp(const Duration(days: 2, hours: 23)), isFalse);
    expect(gaveUp(const Duration(days: 3)), isTrue);
    expect(gaveUp(const Duration(days: 10)), isTrue);
  });

  test('failures count from the first one, and only of a run of a device that is online', () {
    const after = ForegroundProfilesUpdateNotifier.failuresAfter;
    final day1 = DateTime(2026, 12);
    final day5 = DateTime(2026, 12, 5);

    // offline: every subscription fails, which says nothing about them
    expect(after({}, updated: {}, failed: {'a', 'b'}, now: day1, online: false), isEmpty);

    final first = after({}, updated: {'a'}, failed: {'b'}, now: day1, online: true);
    expect(first, {'b': (first: day1, last: day1)});
    // an offline run later neither counts nor forgets
    expect(after(first, updated: {}, failed: {'a', 'b'}, now: day5, online: false), first);
    expect(after(first, updated: {'a'}, failed: {'b'}, now: day5, online: true), {'b': (first: day1, last: day5)});
    expect(after(first, updated: {'b'}, failed: {'a'}, now: day5, online: true), {'a': (first: day5, last: day5)});
  });

  // a dead subscription that is the only one was asked for forever, unless its server said 404 or 410
  test('an answer of a server, whatever it says, tells that the device is online', () {
    const after = ForegroundProfilesUpdateNotifier.failuresAfter;
    final day1 = DateTime(2026, 12);
    expect(after({}, updated: {}, failed: {'a'}, now: day1, online: true), {'a': (first: day1, last: day1)});

    const isAnswer = ProfileFailure.isAnswer;
    const denied = ProfileFailure.download(DownloadProblem.denied, statusCode: 403);
    expect(isAnswer('https://example.com/sub', denied), isTrue);
    expect(isAnswer('http://example.com/sub', denied), isFalse, reason: 'maybe a page of the network');
    expect(isAnswer('https://example.com/sub', const ProfileFailure.download(DownloadProblem.dns)), isFalse);
  });

  test('a server says that a subscription is gone', () {
    const saysGone = ProfileFailure.saysGone;
    const notFound = ProfileFailure.download(DownloadProblem.notFound, statusCode: 404);
    expect(saysGone('https://example.com/sub', notFound), isTrue);
    expect(saysGone('http://example.com/sub', notFound), isFalse, reason: 'maybe a page of the network');
    expect(saysGone('https://example.com/sub', const ProfileFailure.download(DownloadProblem.noInternet)), isFalse);
    expect(saysGone('https://example.com/sub', const ProfileFailure.unexpected()), isFalse);
    // a panel that is down, busy or closed to this country may be well again
    for (final (problem, code) in [
      (DownloadProblem.serverError, 503),
      (DownloadProblem.tooManyRequests, 429),
      (DownloadProblem.denied, 403),
    ]) {
      final failure = ProfileFailure.download(problem, statusCode: code);
      expect(saysGone('https://example.com/sub', failure), isFalse, reason: '$code');
    }
  });

  test('one failure before the app was closed for days does not stop the updates', () async {
    Future<Map<String, DateTime>> read(String first, String last) async {
      SharedPreferences.setMockInitialValues({
        ForegroundProfilesUpdateNotifier.failingKey: '{"b":["$first","$last"]}',
      });
      return ForegroundProfilesUpdateNotifier.readFailingSince(await SharedPreferences.getInstance());
    }

    expect(await read('2026-01-01T00:00:00.000', '2026-01-01T00:00:00.000'), isEmpty);
    expect(await read('2026-01-01T00:00:00.000', '2026-01-04T00:00:00.000'), {'b': DateTime(2026)});
    expect(await read('x', 'y'), isEmpty);
  });
}
