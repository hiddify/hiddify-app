import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/logger/sinks/file_sink_io.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hiddify_log_sink');
    file = File('${dir.path}/app.log');
  });

  tearDown(() async {
    await closeLogFile();
    await dir.delete(recursive: true);
  });

  test('a line is on disk before anything else runs', () {
    openLogFile(file.path);
    writeLogLine('SEVERE something broke');

    // No flush, no await: the point of the file is to survive a crash that
    // happens on the very next line.
    expect(file.readAsStringSync(), 'SEVERE something broke\n');
  });

  test('a second run appends rather than starting over', () async {
    openLogFile(file.path);
    writeLogLine('first run');
    await closeLogFile();

    openLogFile(file.path);
    writeLogLine('second run');

    expect(file.readAsStringSync(), 'first run\nsecond run\n');
  });

  test('a missing folder is created rather than refused', () {
    openLogFile('${dir.path}/nested/deeper/app.log');
    writeLogLine('made it');

    expect(File('${dir.path}/nested/deeper/app.log').readAsStringSync(), 'made it\n');
  });

  test('an unwritable path leaves the sink closed instead of throwing', () {
    // A file where a folder should be: the only way to make a path unusable
    // that behaves the same on Windows and POSIX.
    final blocker = File('${dir.path}/blocker')..writeAsStringSync('x');

    expect(() => openLogFile('${blocker.path}/app.log'), returnsNormally);
    expect(isLogFileOpen, isFalse);
    expect(() => writeLogLine('dropped'), returnsNormally);
  });

  test('a run that logs without end keeps the file under 1 MiB, with its newest lines', () {
    openLogFile(file.path);
    final text = 'é' * 5000;
    var largest = 0;
    for (var i = 0; i < 400; i++) {
      writeLogLine('$i $text');
      largest = max(largest, file.lengthSync());
    }
    expect(largest, lessThanOrEqualTo(1024 * 1024));

    final lines = file.readAsLinesSync();
    expect(lines.last, '399 $text');
    expect(lines.first, endsWith(' $text'), reason: 'it begins at a whole line');
    expect(lines.length, greaterThan(20));
  });

  test('a file from an earlier version that is too large is cut when it opens', () {
    file.writeAsStringSync('an old line\n' * 200000);
    openLogFile(file.path);
    expect(file.lengthSync(), lessThanOrEqualTo(256 * 1024));
    expect(file.readAsStringSync(), startsWith('an old line\n'));
  });

  test("a burst of the core's lines does not write on the UI isolate", () async {
    openLogFile(file.path);
    for (var i = 0; i < 1000; i++) {
      writeLogLineLater('core $i');
    }
    expect(file.lengthSync(), 0, reason: 'nothing is written while the lines come (#3145)');

    await Future<void>.delayed(const Duration(milliseconds: 800));
    final lines = file.readAsLinesSync();
    expect(lines.first, 'core 0');
    expect(lines[199], 'core 199');
    expect(lines.last, contains('800 more lines'));

    writeLogLineLater('later');
    await Future<void>.delayed(const Duration(milliseconds: 800));
    expect(file.readAsLinesSync().last, 'later');
  });

  test("an error of the app takes the core's lines before it along", () {
    openLogFile(file.path);
    writeLogLineLater('core');
    writeLogLine('app');
    expect(file.readAsStringSync(), 'core\napp\n');
  });

  test('closing writes what waits', () async {
    openLogFile(file.path);
    writeLogLineLater('core');
    await closeLogFile();
    expect(file.readAsStringSync(), 'core\n');
  });

  test('writing before opening does nothing', () {
    writeLogLine('dropped');
    writeLogLineLater('dropped');
    expect(file.existsSync(), isFalse);
  });
}
