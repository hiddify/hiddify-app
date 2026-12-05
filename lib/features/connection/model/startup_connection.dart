/// Decides whether the tunnel should be brought back up when the desktop app starts.
///
/// Only desktop restores the previous session: mobile relies on the platform VPN
/// service and the quick-settings tile, which bring their own lifecycle.
bool shouldRestoreConnectionOnStartup({
  required bool isDesktop,
  required bool startedByUser,
  required bool hasActiveProfile,
  bool isAlreadyRunning = false,
}) => isDesktop && startedByUser && hasActiveProfile && !isAlreadyRunning;

/// The VPN service that ran a connection the user started went away (#2718): the app connects
/// again once, so a service crash or restart costs a short drop instead of the VPN. Not with the
/// kill switch on, which keeps the traffic blocked until the user connects again; and not again
/// after a reconnect within [serviceLossReconnectWindow], so a service that keeps failing ends
/// with the error.
bool shouldReconnectAfterServiceLoss({
  required bool isDesktop,
  required bool startedByUser,
  required bool killSwitch,
  required DateTime now,
  DateTime? lastReconnect,
}) =>
    isDesktop &&
    startedByUser &&
    !killSwitch &&
    (lastReconnect == null || now.difference(lastReconnect) >= serviceLossReconnectWindow);

const serviceLossReconnectWindow = Duration(minutes: 10);

/// The wait before that reconnect: a crashed service is started again by the system (Windows
/// service recovery, systemd) in a few seconds; the connect starts it itself when it is not.
const serviceLossReconnectDelay = Duration(seconds: 3);

/// How many times the desktop app tries to restore the tunnel on startup. Right after a
/// login autostart the network, the service or the core is often not ready yet, and one
/// failed try left the user disconnected with an error (#2482).
const startupConnectAttempts = 3;

/// The wait before startup attempt [attempt] (1-based); it grows so a slow network
/// or service has time to come up.
Duration startupConnectRetryDelay(int attempt) => Duration(seconds: 3 * (attempt - 1));
