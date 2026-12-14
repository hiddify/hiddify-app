@TestOn('mac-os || linux')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/hiddifycore/core_interface/core_process.dart';

/// The port a core process listens on is the one it reports, else the one it was given: the app
/// reaches its core and engine where they are, also when they were moved off a taken port
/// (hiddify-app#2625).
void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('core_process_port_test'));
  tearDown(() => dir.delete(recursive: true));

  Future<CoreProcess> start(String lines, {String listen = '127.0.0.1:17079'}) async {
    final script = File('${dir.path}/core.sh')..writeAsStringSync('#!/bin/sh\n$lines\ncat > /dev/null\n');
    await Process.run('chmod', ['+x', script.path]);
    final process = await CoreProcess.start(
      executable: script.path,
      baseDir: dir.path,
      workingDir: dir.path,
      tempDir: dir.path,
      listen: listen,
      mode: 1,
      secret: '',
      debug: false,
    );
    addTearDown(process.stop);
    return process;
  }

  test('the port the core reports', () async {
    final process = await start('echo "HIDDIFY_CORE_LISTEN 127.0.0.1:41234"\necho "HIDDIFY_CORE_READY "');
    expect(process.port, 41234);
  });

  test('the port it was given, from a core that reports none', () async {
    final process = await start('echo "HIDDIFY_CORE_READY "', listen: '127.0.0.1:40999');
    expect(process.port, 40999);
  });
}
