import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/hiddifycore/core_interface/core_ports.dart';

/// A core's usual port taken by another program moves the core to a free port: the second copy of
/// Hiddify (or any program on 17078) made the core fail, or the app used the other one's core
/// (hiddify-app#2625).
void main() {
  group('CorePorts.pick', () {
    test('keeps the usual port while it is free', () async {
      final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final free = probe.port;
      await probe.close();
      expect(await CorePorts.pick(free), free);
    });

    test('takes a free port when another program listens on the usual one', () async {
      final other = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(other.close);
      final port = await CorePorts.pick(other.port);
      expect(port, isNot(other.port));
      expect(await CorePorts.isFree(port), isTrue);
    });
  });

  test('portOf reads the port of an address', () {
    expect(CorePorts.portOf('127.0.0.1:17078'), 17078);
    expect(CorePorts.portOf('[::1]:41000'), 41000);
    expect(CorePorts.portOf('localhost'), isNull);
  });

  group('MobileCorePorts', () {
    late Directory dir;
    setUp(() async => dir = await Directory.systemTemp.createTemp('core_ports_test'));
    tearDown(() => dir.delete(recursive: true));

    test('starts from the usual ports', () async {
      final ports = await MobileCorePorts.load(dir);
      expect(ports.front, MobileCorePorts.defaultFront);
      expect(ports.back, MobileCorePorts.defaultBack);
      expect(ports.frontIsOurs, isFalse, reason: 'no process set the core up yet');
    });

    test('keeps the ports for the next launch and the platform side', () async {
      final ports = await MobileCorePorts.load(dir)
        ..front = 40001
        ..frontPid = pid
        ..back = 40002;
      await ports.save();

      final again = await MobileCorePorts.load(dir);
      expect(again.front, 40001);
      expect(again.back, 40002);
      expect(again.frontIsOurs, isTrue);
      // the iOS extension reads this key itself (ExtensionProvider.savedGrpcServiceModePort)
      expect(File('${dir.path}/${MobileCorePorts.fileName}').readAsStringSync(), contains('"back":40002'));
    });

    test('an app core set up by another process is not this one', () async {
      await (await MobileCorePorts.load(dir)
            ..frontPid = pid + 1)
          .save();
      expect((await MobileCorePorts.load(dir)).frontIsOurs, isFalse);
    });

    test('a broken file gives the usual ports', () async {
      File('${dir.path}/${MobileCorePorts.fileName}').writeAsStringSync('{"front": "x", "back": 99999');
      final ports = await MobileCorePorts.load(dir);
      expect(ports.front, MobileCorePorts.defaultFront);
      expect(ports.back, MobileCorePorts.defaultBack);
    });
  });
}
