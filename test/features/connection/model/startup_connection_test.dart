import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/connection/model/startup_connection.dart';

void main() {
  group("shouldRestoreConnectionOnStartup", () {
    test("restores on desktop when the user had it running and a profile is active", () {
      expect(shouldRestoreConnectionOnStartup(isDesktop: true, startedByUser: true, hasActiveProfile: true), isTrue);
    });

    test("does not restore when the user never started it", () {
      expect(shouldRestoreConnectionOnStartup(isDesktop: true, startedByUser: false, hasActiveProfile: true), isFalse);
    });

    test("does not restore without an active profile", () {
      expect(shouldRestoreConnectionOnStartup(isDesktop: true, startedByUser: true, hasActiveProfile: false), isFalse);
    });

    test("does not restore on mobile", () {
      expect(shouldRestoreConnectionOnStartup(isDesktop: false, startedByUser: true, hasActiveProfile: true), isFalse);
    });

    test("does not restart a tunnel already restored by the platform", () {
      expect(
        shouldRestoreConnectionOnStartup(
          isDesktop: true,
          startedByUser: true,
          hasActiveProfile: true,
          isAlreadyRunning: true,
        ),
        isFalse,
      );
    });
  });

  group("startup connect retries", () {
    test("tries at least three times", () {
      expect(startupConnectAttempts, greaterThanOrEqualTo(3));
    });

    test("the first attempt is immediate and later ones wait longer", () {
      expect(startupConnectRetryDelay(1), Duration.zero);
      for (var attempt = 2; attempt <= startupConnectAttempts; attempt++) {
        expect(startupConnectRetryDelay(attempt), greaterThan(startupConnectRetryDelay(attempt - 1)));
      }
    });
  });
  group("shouldReconnectAfterServiceLoss", () {
    final now = DateTime(2026, 12, 5, 12);
    bool reconnect({
      bool isDesktop = true,
      bool startedByUser = true,
      bool killSwitch = false,
      DateTime? lastReconnect,
    }) => shouldReconnectAfterServiceLoss(
      isDesktop: isDesktop,
      startedByUser: startedByUser,
      killSwitch: killSwitch,
      now: now,
      lastReconnect: lastReconnect,
    );

    test("connects again when the user started the VPN", () {
      expect(reconnect(), isTrue);
    });

    test("not when the user did not start it", () {
      expect(reconnect(startedByUser: false), isFalse);
    });

    test("not with the kill switch on", () {
      expect(reconnect(killSwitch: true), isFalse);
    });

    test("not on mobile", () {
      expect(reconnect(isDesktop: false), isFalse);
    });

    test("only once while the service keeps failing", () {
      expect(reconnect(lastReconnect: now.subtract(const Duration(minutes: 1))), isFalse);
      expect(reconnect(lastReconnect: now.subtract(serviceLossReconnectWindow)), isTrue);
    });
  });
}
