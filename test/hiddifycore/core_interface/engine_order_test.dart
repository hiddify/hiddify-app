@TestOn('mac-os || linux')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface_desktop.dart';
import 'package:hiddify/hiddifycore/core_interface/core_process.dart';

/// The engine's process starts and stops one at a time: two of them raced for the engine's port and
/// the connect failed with "bind: Only one usage of each socket address" (hiddify-app#2721).
void main() {
  late Directory dir;
  late File log;
  late CoreInterfaceDesktop core;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('engine_order_test');
    log = File('${dir.path}/log');
    // a core that takes a while to be ready and to exit once its stdin closes, as a real one does
    final script = File('${dir.path}/core.sh')
      ..writeAsStringSync('''
#!/bin/sh
echo start >> "${log.path}"
sleep 0.3
echo "HIDDIFY_CORE_READY "
cat > /dev/null
sleep 0.5
echo exit >> "${log.path}"
''');
    await Process.run('chmod', ['+x', script.path]);
    core = CoreInterfaceDesktop()
      ..engineStarter = () => CoreProcess.start(
        executable: script.path,
        baseDir: dir.path,
        workingDir: dir.path,
        tempDir: dir.path,
        listen: '127.0.0.1:0',
        mode: 1,
        secret: '',
        debug: false,
      );
  });

  tearDown(() async {
    await core.stopEngine();
    await dir.delete(recursive: true);
  });

  List<String> events() => log.existsSync() ? log.readAsLinesSync() : [];

  test('two starts at once start one process', () async {
    final both = await Future.wait([core.startEngine(), core.startEngine()]);
    expect(both[0], isNotNull);
    expect(identical(both[0], both[1]), isTrue);
    expect(events(), ['start']);
  });

  test('a start right after a stop waits until the stopped process has exited', () async {
    await core.startEngine();
    final stop = core.stopEngine();
    final client = await core.startEngine();
    await stop;
    expect(client, isNotNull);
    expect(events(), ['start', 'exit', 'start']);
  });

  test('a stop during a start stops the process being started', () async {
    final start = core.startEngine();
    expect(core.engineActive, isTrue);
    await core.stopEngine();
    await start;
    expect(core.engineClient, isNull);
    expect(core.engineActive, isFalse);
    expect(events(), ['start', 'exit']);
  });

  test("a port taken is told in the core's words and in Windows' words", () {
    expect(CoreInterfaceDesktop.portTaken('port 17079 is already in use'), isTrue);
    expect(
      CoreInterfaceDesktop.portTaken(
        'listen tcp 127.0.0.1:17079: bind: Only one usage of each socket address '
        '(protocol/network address/port) is normally permitted.',
      ),
      isTrue,
    );
    expect(CoreInterfaceDesktop.portTaken('mTLS setup failed'), isFalse);
  });
}
