import 'dart:io';

import 'package:dio/dio.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/crash_report/data/report_scrub.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sentry/sentry.dart';

FutureOr<SentryEvent?> sentryBeforeSend(SentryEvent event, Hint hint) {
  if (!canSendEvent(event.throwable)) return null;
  if (event.message case final message?) event.message = SentryMessage(scrubReportText(message.formatted));
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    if (exception.value case final value?) exception.value = scrubReportText(value);
  }
  // ignore: deprecated_member_use
  if (event.extra case final extra?) event.extra = _scrubValues(extra);
  return event..user = SentryUser(email: "", username: "", ipAddress: "0.0.0.0");
}

/// The trail before an event goes with it, so it is scrubbed of addresses, links and secrets too.
Breadcrumb? sentryBeforeBreadcrumb(Breadcrumb? breadcrumb, Hint hint) {
  if (breadcrumb == null) return null;
  if (breadcrumb.message case final message?) breadcrumb.message = scrubReportText(message);
  if (breadcrumb.data case final data?) breadcrumb.data = _scrubValues(data);
  return breadcrumb;
}

/// An object (an error, a stack trace) is sent as its text, so it is scrubbed as text.
Map<String, dynamic> _scrubValues(Map<String, dynamic> values) => {
  for (final MapEntry(:key, :value) in values.entries)
    key: value is num || value is bool || value == null ? value : scrubReportText('$value'),
};

bool canSendEvent(dynamic throwable) {
  return switch (throwable) {
    UnexpectedFailure(:final error) => canSendEvent(error),
    DioException _ => false,
    SocketException _ => false,
    HttpException _ => false,
    HandshakeException _ => false,
    ExpectedFailure _ => false,
    ExpectedMeasuredFailure _ => false,
    _ => true,
  };
}

bool canLogEvent(dynamic throwable) => switch (throwable) {
  ExpectedMeasuredFailure _ => true,
  _ => canSendEvent(throwable),
};
