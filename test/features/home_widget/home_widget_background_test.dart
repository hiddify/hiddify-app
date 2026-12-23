import 'dart:async';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/home_widget/home_widget_background.dart';
import 'package:hiddify/features/home_widget/home_widget_sync.dart';

void main() {
  final uri = Uri.parse('hiddify://widget/toggle/mode');
  const short = Duration(milliseconds: 100);
  late ReceivePort app;

  setUp(() {
    app = ReceivePort();
    IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    IsolateNameServer.registerPortWithName(app.sendPort, homeWidgetAppPortName);
  });

  tearDown(() {
    app.close();
    IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
  });

  // A busy UI isolate answered after the second the hand-off waited: the app's name was dropped for
  // good and every later tap ran in the background engine beside the running app.
  test('a running app gets the tap however long its isolate takes, and keeps its name', () async {
    final received = Completer<Object?>();
    // an app that never answers in time: nothing is read from it here
    app.listen(received.complete);
    expect(await handToApp(uri, appEngineRuns: () async => true, timeout: short), isTrue);
    expect(await received.future, [uri.toString(), isA<SendPort>()]);
    expect(IsolateNameServer.lookupPortByName(homeWidgetAppPortName), app.sendPort);
  });

  // The system keeps the app awake only for the tap: the hand-off lasts until the app is done.
  test('waiting for the app ends when the app says it is done', () async {
    var done = false;
    app.listen((message) async {
      final answer = (message as List<Object?>)[1]! as SendPort;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      done = true;
      answer.send(null);
    });
    expect(await handToApp(uri, appEngineRuns: () async => true, timeout: const Duration(seconds: 10)), isTrue);
    expect(done, isTrue);
  });

  test("an app whose engine is gone does not get it, and its dead name goes", () async {
    expect(await handToApp(uri, appEngineRuns: () async => false, timeout: short), isFalse);
    expect(IsolateNameServer.lookupPortByName(homeWidgetAppPortName), isNull);
  });

  // iOS starts the app with the process it starts for the tap: both acted on it, and the app's own
  // core stayed open as iOS suspended it.
  test('an app that is still starting gets the tap once it has its name', () async {
    IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    app.listen((message) => ((message as List<Object?>)[1]! as SendPort).send(null));
    Timer(short, () => IsolateNameServer.registerPortWithName(app.sendPort, homeWidgetAppPortName));
    const wait = Duration(seconds: 10);
    expect(await handToApp(uri, appEngineRuns: () async => true, timeout: wait, starting: wait), isTrue);
  });

  test('no app: the tap is done in the background', () async {
    IsolateNameServer.removePortNameMapping(homeWidgetAppPortName);
    expect(await handToApp(uri, appEngineRuns: () async => true, timeout: short), isFalse);
  });

  // Two quick taps: each read the options, changed its own and sent them, undoing the other's.
  test('changes run one at a time, also after one that failed', () async {
    final log = <String>[];
    Future<void> change(String name, {bool fails = false}) => oneAtATime(() async {
      log.add('$name starts');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      log.add('$name ends');
      if (fails) throw StateError(name);
    });
    final first = expectLater(change('a', fails: true), throwsStateError);
    await Future.wait([first, change('b')]);
    expect(log, ['a starts', 'a ends', 'b starts', 'b ends']);
  });
}
