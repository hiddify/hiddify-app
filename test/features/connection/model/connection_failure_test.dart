import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/gen/translations.g.dart';
import 'package:hiddify/hiddifycore/core_interface/admin_permission_refused.dart';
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
  group('Windows refuses the TUN (#3088)', () {
    const step = 'start background core: start inbound: start inbound/tun[tun-in]: configure tun interface: ';
    const named =
        'VPN service failed to start the background core: rpc error: code = Unknown desc = ${step}set ipv4 address: '
        '172.19.0.1 is in use by the interface other-vpn; another VPN or a Hiddify core that is still running '
        'holds it: The object already exists.';
    const unnamed = '${step}set ipv4 address: The object already exists.';

    // the status stream and the start itself both report the failure
    ConnectionFailure? ofStatus(String message) =>
        CoreStatus.stopped(alert: CoreAlert.startFailed, message: message).getCoreAlert();
    ConnectionFailure ofStart(String message) => ConnectionFailure.fromError(VpnServiceFailure(message));

    test('an address another VPN holds says so, whether or not the core names its interface', () {
      final t = TranslationsEn();
      for (final message in [named, unnamed, 'connect: Start took 1s\n$named']) {
        for (final failure in [ofStatus(message)!, ofStart(message)]) {
          expect(failure, isA<TunAddressInUse>());
          expect(failure.present(t).type, t.errors.singbox.tunAddressInUse);
          expect(failure.present(t).message, t.errors.singbox.tunAddressInUseMsg);
        }
      }
      // the log keeps which interface it was
      expect(ofStatus(named).toString(), contains('other-vpn'));
    });

    test('an adapter refused to a process without the rights is a missing privilege', () {
      const message = '${step}Access is denied.';
      expect(ofStatus(message), isA<MissingPrivilege>());
      expect(ofStart(message), isA<MissingPrivilege>());
    });

    test('any other error stays as it is', () {
      for (final message in [
        '${step}set ipv4 address: Element not found.',
        'open the service: The object already exists.',
        '${step}set ipv4 address: Element not found.\nlater: The object already exists.',
      ]) {
        expect(ofStatus(message), isA<UnexpectedConnectionFailure>());
        expect(ofStart(message), isA<UnexpectedConnectionFailure>());
        expect(ofStart(message).present(TranslationsEn()).message, message);
      }
    });
  });

  group('a port the core cannot listen on (#3134)', () {
    const step = 'START_SERVICE: start inbound: start inbound/';
    const reserved =
        'bind: An attempt was made to access a socket in a way forbidden by its access permissions.';
    ConnectionFailure? ofStatus(String message) =>
        CoreStatus.stopped(alert: CoreAlert.startService, message: message).getCoreAlert();
    ConnectionFailure ofStart(String message) => ConnectionFailure.fromError(StateError(message));

    test('says which port, for the local proxy and the shared one', () {
      final t = TranslationsEn();
      for (final (message, port) in [
        ('${step}mixed[mixed-in127.0.0.1]: listen tcp 127.0.0.1:12334: $reserved', 12334),
        ('${step}mixed[mixed-in::1]: listen tcp [::1]:12334: $reserved', 12334),
        (
          '${step}mixed[lan-sharing-in0.0.0.0]: listen tcp4 0.0.0.0:12338: bind: Only one usage of each socket '
              'address (protocol/network address/port) is normally permitted.',
          12338,
        ),
        ('${step}mixed[mixed-in127.0.0.1]: listen tcp 127.0.0.1:12334: bind: address already in use', 12334),
        ('${step}mixed[mixed-in127.0.0.1]: listen tcp 127.0.0.1:80: bind: permission denied', 80),
      ]) {
        for (final failure in [ofStatus(message)!, ofStart(message)]) {
          expect(failure, isA<LocalPortUnavailable>().having((f) => f.port, 'port', port), reason: message);
          expect(failure, isA<ExpectedMeasuredFailure>());
          expect(failure.present(t).type, 'Port $port is unavailable');
          expect(failure.toString(), contains('bind:'), reason: 'the log keeps the text of the core');
        }
      }
    });

    test('any other port or error stays as it is', () {
      for (final message in [
        '${step}mixed[app-in]: listen tcp 127.0.0.1:28080: $reserved',
        '${step}direct[dns-in]: listen tcp 127.0.0.1:12337: $reserved',
        '${step}mixed[mixed-in10.0.0.1]: listen tcp 10.0.0.1:12334: bind: The requested address is not valid in its '
            'context.',
      ]) {
        expect(ofStatus(message), isA<UnexpectedConnectionFailure>());
        expect(ofStart(message), isA<UnexpectedConnectionFailure>());
      }
    });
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
