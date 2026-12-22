import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/hiddifycore/core_interface/service_watch.dart';

void main() {
  test('a service whose port refuses connections is gone after two checks', () {
    final watch = ServiceWatch();
    expect(watch.missed(portOpen: false), isNull);
    expect(watch.missed(portOpen: false), contains('stopped unexpectedly'));
  });

  test('a slow service is kept, however often it misses a check between answers', () {
    final watch = ServiceWatch();
    for (var round = 0; round < 5; round++) {
      for (var miss = 1; miss < ServiceWatch.hungAfter; miss++) {
        expect(watch.missed(portOpen: true), isNull);
      }
      watch.answered();
    }
  });

  test('a service that holds its port and never answers is hung', () {
    final watch = ServiceWatch();
    for (var miss = 1; miss < ServiceWatch.hungAfter; miss++) {
      expect(watch.missed(portOpen: true), isNull);
    }
    expect(watch.missed(portOpen: true), contains('stopped answering'));
  });

  test('the port tells a running process, even one that answers nothing, from one that ended', () async {
    final server = await ServerSocket.bind('127.0.0.1', 0);
    expect(await ServiceWatch.portOpen(server.port), isTrue);
    await server.close();
    expect(await ServiceWatch.portOpen(server.port), isFalse);
  });
}
