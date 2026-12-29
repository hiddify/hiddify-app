import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/settings/data/free_port.dart';

void main() {
  test('a taken port and one the app uses are passed over', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final freePort = free.port;
    await free.close();
    final next = [server.port, 20001, freePort].iterator;
    expect(await findFreePort(except: {20001}, nextPort: () => (next..moveNext()).current), freePort);
  });

  test('none free: null', () async {
    expect(await findFreePort(isFree: (_) async => false), isNull);
  });

  test('stays out of the ranges systems take outgoing ports from', () {
    for (var i = 0; i < 1000; i++) {
      expect(randomAppPort(), inInclusiveRange(20000, 32767));
    }
  });
}
