import 'dart:convert';

/// What the provider's server sent for a subscription that could not be read: its body and its
/// headers, for the user to see why in the failure's details.
///
/// It holds the user's servers and passwords: [toString] tells only its size, so a failure that
/// carries it can be logged and put in a report.
class ReceivedSubscription {
  ReceivedSubscription({required List<int> body, this.headers = const {}})
    : size = body.length,
      text = utf8.decode(body.length > maxShown ? body.sublist(0, maxShown) : body, allowMalformed: true);

  /// Pasted or opened content, with no headers.
  factory ReceivedSubscription.text(String content) => ReceivedSubscription(body: utf8.encode(content));

  /// The most of the body kept and shown: a subscription is seldom bigger, and a dialog shows no more.
  static const maxShown = 64 * 1024;

  /// The body's size in bytes.
  final int size;

  /// The body as text, its first [maxShown] bytes.
  final String text;

  /// The response's headers, a value as a string or a list of strings; empty for pasted content.
  final Map<String, dynamic> headers;

  bool get truncated => size > maxShown;

  /// What the body is when it is not a config the app can tell: empty, or a web page.
  ReceivedKind get kind {
    final start = text.replaceFirst('﻿', '').trimLeft();
    if (start.isEmpty) return ReceivedKind.empty;
    final head = start.substring(0, start.length < 512 ? start.length : 512).toLowerCase();
    final contentType = headers.entries
        .where((e) => e.key.toLowerCase() == 'content-type')
        .map((e) => '${e.value}'.toLowerCase())
        .firstOrNull;
    if (head.startsWith('<!doctype html') ||
        head.startsWith('<html') ||
        (head.startsWith('<') && head.contains('<html')) ||
        (contentType != null && contentType.contains('text/html') && head.startsWith('<'))) {
      return ReceivedKind.html;
    }
    return ReceivedKind.other;
  }

  /// The headers one per line, "name: value", in their order.
  String get headerLines => [
    for (final MapEntry(:key, :value) in headers.entries)
      if (value is List)
        for (final v in value) '$key: $v'
      else
        '$key: $value',
  ].join('\n');

  @override
  String toString() => 'ReceivedSubscription($size bytes, ${headers.length} headers)';
}

enum ReceivedKind { empty, html, other }
