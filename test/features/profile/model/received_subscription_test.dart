import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';

void main() {
  // hiddify-app#3156
  test('pasted text with no link or config is plain text', () {
    ReceivedKind pasted(String text) => ReceivedSubscription.text(text).kind;
    expect(pasted('hello'), ReceivedKind.text);
    expect(pasted('سلام، این یک متن است\nخط دوم'), ReceivedKind.text);
    expect(pasted(' \n'), ReceivedKind.empty);
    for (final config in [
      'vless://a@b:1#c',
      'see https://a.com/x',
      '{"outbounds": [',
      'proxies:\n  - name: a',
      '[Interface]\nPrivateKey = x',
      'client\nremote a.com 1194',
      'dmxlc3M6' * 20,
    ]) {
      expect(pasted(config), ReceivedKind.other, reason: config);
    }
    expect(ReceivedSubscription(body: utf8.encode('hello')).kind, ReceivedKind.other, reason: 'sent by a server');
  });

  ReceivedSubscription of(String body, [Map<String, dynamic> headers = const {}]) =>
      ReceivedSubscription(body: utf8.encode(body), headers: headers);

  test("tells an empty body and a web page from other content", () {
    expect(of('').kind, ReceivedKind.empty);
    expect(of(' \n\t').kind, ReceivedKind.empty);
    expect(of('<!DOCTYPE html><html></html>').kind, ReceivedKind.html);
    expect(of('﻿  <html lang="ru">').kind, ReceivedKind.html);
    expect(of('<div>login</div>', {'Content-Type': 'text/html; charset=utf-8'}).kind, ReceivedKind.html);
    expect(of('happ://crypt4/abc').kind, ReceivedKind.other);
    expect(of('vless://a@b:1#c').kind, ReceivedKind.other);
  });

  test("keeps the first 64 KiB of a big body and its size", () {
    final received = ReceivedSubscription(body: List.filled(ReceivedSubscription.maxShown + 10, 0x61));
    expect(received.truncated, true);
    expect(received.size, ReceivedSubscription.maxShown + 10);
    expect(received.text.length, ReceivedSubscription.maxShown);
  });

  test("its text, for the logs, tells no content", () {
    expect(of('vless://secret@host:1', {'a': 'b'}).toString(), 'ReceivedSubscription(21 bytes, 1 headers)');
  });
}
