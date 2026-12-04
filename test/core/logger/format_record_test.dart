import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/logger/logger_setup.dart';
import 'package:logging/logging.dart';

void main() {
  LogRecord record(String message, [Object? error]) => LogRecord(Level.WARNING, message, 'app', error);

  test('the error is on the line, so a shared log says what failed', () {
    final line = formatRecord(record('failed to update profile', Exception('subscription returned 403')));
    expect(line, endsWith('[WARN] [app] failed to update profile: Exception: subscription returned 403'));
  });

  test('a multi-line error stays on one line', () {
    expect(formatRecord(record('failed', 'first\nsecond')), endsWith('failed: first second'));
  });

  test('a message that already quotes its error does not repeat it', () {
    final error = Exception('timed out');
    expect(formatRecord(record('reading failed: $error', error)), endsWith('reading failed: Exception: timed out'));
  });

  test('a record without an error is unchanged', () {
    expect(formatRecord(record('connected')), endsWith('[WARN] [app] connected'));
  });
}
