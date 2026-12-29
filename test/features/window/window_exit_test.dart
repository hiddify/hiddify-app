import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _Window extends WindowNotifier {
  @override
  Future<void> build() async {}
}

class _Connection extends ConnectionNotifier {
  _Connection(this.log);
  final List<String> log;

  @override
  Stream<ConnectionStatus> build() => Stream.value(const Connected());

  @override
  Future<void> abortConnection() async => log.add('disconnect');
}

class _Core extends Fake implements CoreInterface {
  _Core(this.log, this.stopped);
  final List<String> log;
  final Future<void> stopped;

  @override
  bool get persistsAfterAppExit => false;

  @override
  Future<void> shutdown() {
    log.add('core');
    return stopped;
  }
}

class _Service extends Fake implements HiddifyCoreService {
  _Service(this.core);
  @override
  final CoreInterface core;
}

// #3145: the window stood there, as if frozen, until the VPN service and the core had stopped.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<String>> quit({required bool hides}) async {
    WindowNotifier.hidesOnExit = hides;
    addTearDown(() => WindowNotifier.hidesOnExit = PlatformUtils.isWindows);
    final log = <String>[];
    for (final name in ['window_manager', 'tray_manager']) {
      final channel = MethodChannel(name);
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        log.add('$name ${call.method}');
        if (name == 'tray_manager') throw PlatformException(code: 'no tray');
        return null;
      });
      addTearDown(() => binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    }
    final stopped = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        windowNotifierProvider.overrideWith(_Window.new),
        connectionNotifierProvider.overrideWith(() => _Connection(log)),
        hiddifyCoreServiceProvider.overrideWithValue(_Service(_Core(log, stopped.future))),
      ],
    );
    addTearDown(container.dispose);
    final window = container.read(windowNotifierProvider.notifier);

    final exits = [window.exit(), window.exit()];
    await pumpEventQueue();
    log.add('the core has stopped');
    stopped.complete();
    await Future.wait(exits);
    return log;
  }

  const stop = ['disconnect', 'core', 'the core has stopped', 'tray_manager destroy', 'window_manager destroy'];

  test('on Windows the window goes before anything is waited for, and the app quits once', () async {
    expect(await quit(hides: true), ['window_manager setTitle', 'window_manager hide', ...stop]);
  });

  // Flutter for Linux aborts when a window is destroyed just after it was hidden
  test('elsewhere the window is not hidden just before it is destroyed', () async {
    expect(await quit(hides: false), stop);
  });
}
