import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/gen/translations.g.dart';
import 'package:hiddify/singbox/model/core_status.dart';

void main() {
  test('macOS extension approval is an expected permission prompt with readable instructions', () {
    const message = 'Allow Hiddify in System Settings, then connect again.';
    final failure = ConnectionFailure.fromError(
      PlatformException(code: 'MACOS_VPN_APPROVAL_REQUIRED', message: message),
    );

    expect(failure, isA<ExpectedMeasuredFailure>());
    expect(failure, isA<MissingVpnPermission>());
    expect(failure.present(TranslationsEn()).type, 'Missing VPN permission');
    expect(failure.present(TranslationsEn()).message, message);
  });

  test('unclassified native failures remain errors without the platform wrapper', () {
    final failure = ConnectionFailure.fromError(
      PlatformException(code: 'MACOS_VPN', message: 'The packet tunnel failed to start.'),
    );

    expect(failure, isA<UnexpectedConnectionFailure>());
    expect(failure.present(TranslationsEn()).message, 'The packet tunnel failed to start.');
  });
  test('a VPN that ended with its service is a lost service, not a failed start (#2718)', () {
    const message = 'The VPN service stopped unexpectedly.';
    final failure = const CoreStatus.stopped(alert: CoreAlert.serviceLost, message: message).getCoreAlert();

    expect(failure, isA<ServiceLost>());
    expect(failure, isA<ExpectedMeasuredFailure>());
    expect(failure!.present(TranslationsEn()).type, 'The VPN service stopped');
    expect(failure.present(TranslationsEn()).message, message);
    expect(failure.toString(), isNot(contains('startFailed')));
  });
  test('a missing config that could not be downloaded again says why the download failed (#2811)', () {
    final t = TranslationsEn();
    final failure = ConnectionFailure.missingConfig(t, const ProfileFailure.download(DownloadProblem.reset));
    final message = failure.present(t).message!;

    expect(failure, isA<InvalidConfig>());
    expect(message, startsWith(t.errors.singbox.missingConfig));
    expect(message, contains(t.errors.download.reset.title));
    expect(message, contains(t.errors.download.reset.why));
    expect(message, contains('CONN_RESET'));
  });

  test('a missing config with no download behind it keeps the plain message', () {
    final t = TranslationsEn();
    expect(ConnectionFailure.missingConfig(t).present(t).message, t.errors.singbox.missingConfig);
  });
}
