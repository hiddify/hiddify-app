# Connection

Connecting sends the current settings to the core, starts the active profile in the core that holds
the connection (a VPN service, a tunnel, an engine process or a privileged service), and follows the
core's status until it is connected or has failed. Disconnecting stops it. The UI shows only what the
status stream says.

## Files

| File | What it holds |
|---|---|
| `lib/features/connection/notifier/connection_notifier.dart` | `ConnectionNotifier` (the button's state, connect, disconnect, reconnect, restore at startup), `serviceRunningProvider` |
| `lib/features/connection/data/connection_repository.dart` | `ConnectionRepositoryImpl`: options, the desktop admin service, start and stop through the core |
| `lib/features/connection/model/connection_status.dart` | `ConnectionStatus`: `Disconnected(failure)`, `Connecting`, `Connected`, `Disconnecting`, … |
| `lib/features/connection/model/connection_failure.dart` | `ConnectionFailure` and `present(t)`, the text the user reads |
| `lib/features/connection/model/startup_connection.dart` | the retry policy at startup and after a lost desktop service |
| `lib/hiddifycore/hiddify_core_service.dart` | `start`, `stop`, `reload`, `restart`, `watchStatus` |
| `lib/singbox/model/core_status.dart` | `CoreStatus`, `CoreAlert` |

## Connect

Every entry point (the home button, the tray, the home-screen widget, the crash dialog) calls
`ConnectionNotifier.toggleConnection()`. The Android Quick Settings tile, shortcuts and always-on
start the service natively, without Dart ([platforms.md](platforms.md)).

1. `toggleConnection` sees `Disconnected`, sets `Preferences.startedByUser` and calls `_connect`.
2. `_connect` runs one connect at a time (`SingleCall`). A start stuck for more than 25 s, or one
   still running while the state already says Disconnected, is cancelled first. `_connectEpoch`
   keeps a superseded connect from writing the state.
3. `_connectThrottled` reads the active profile, shows `Connecting` at once, and calls
   `_ensureConfig`: if `configs/<id>.json` is gone, a remote profile is downloaded again; a local
   one fails with `missingConfig`.
4. `ConnectionRepositoryImpl.connect` runs `setup()` first, then `_connectOnce`. It runs
   `_connectOnce` again when the user refused the admin prompt after choosing VPN mode:
   1. `applyConfigOption(profile)`: merges the settings with the profile's overrides
      (`ConfigOptionRepository.fullOptionsOverrided`), asks for the WARP or Psiphon license when
      the hop the chain status turns on uses them (`SingboxConfigOption.chainModeInUse`: the other
      chain's mode is sent too but does not run; `DialogNotifier.askChainConsent`), keeps the result as `configOptionsSnapshot`, and sends it with
      `HiddifyCoreService.changeOptions`.
   2. `_prepareAdminBgService` on Windows and Linux: asks the core `NeedAdminBgService` and, when
      VPN mode needs the privileged service, shows the admin prompt or offers system proxy instead.
      On an unsigned macOS build it installs the tunnel service.
   3. `HiddifyCoreService.start(path, name, disableMemoryLimit)`:
      - a core that manages its own lifecycle (desktop, macOS) → `core.startManaged`;
      - mobile → `core.setupBackground` (starts the VPN service) and then `Start` on `bgClient`,
        waited for with `_startAndWait`.
5. A failure becomes `Disconnected(failure)`, an error dialog and `startedByUser = false`. A success
   is shown by the status stream, not by the return value.
   - `LocalPortUnavailable`: the system (Windows reserves ports for Hyper-V and WinNAT) or another
     program has the local proxy port or the sharing port. `LocalPortOffer` finds a free port and asks;
     when the user agrees it is saved in the settings, and the app connects again. It never moves the
     port silently: other apps and devices are set up with it.

## Disconnect

`_disconnect` bumps the epoch, shows `Disconnecting` at once, and calls
`HiddifyCoreService.stop()`. That counts the stop, so a start still waiting gives up as cancelled.
When the platform manages the core or reports its status (mobile, macOS, Windows and Linux), it
calls `core.stop()` for at most 12 s and then publishes Stopped itself. It does not wait for the
core to report it. Otherwise `_stopAndWait` sends `Stop` to `bgClient` and waits for Stopped, for
at most 8 s for the reply and 15 s for the status. A stop is always allowed, also in the middle of
a start.

## Status

`ConnectionNotifier.build()` yields `ConnectionRepository.watchConnectionStatus()`, which maps the
core's `CoreStatus` to `ConnectionStatus`. Its source is `HiddifyCoreService.watchStatus()`:

- on mobile, macOS and desktop TUN the platform reports the status (`core.managedStatus`); while it
  says started, `_followCoreWhilePlatformStarted` follows the core's own `CoreInfoListener` for
  Waiting, NoAvailableProxies and HotReloading;
- elsewhere it is `bgClient.coreInfoListener` directly.

`serviceRunningProvider` is true for Connected, Waiting, NoAvailableProxies and HotReloading. The
server list, the stats and the settings reconnect depend on it.

### IP forwarding on Windows

With IPv4 forwarding on for the network adapter (Mobile hotspot, internet sharing, Routing and Remote
Access), Windows sends the core's own connections back into the VPN and no server answers. The core
then reports `NO_AVAILABLE_PROXIES` with `EGRESS_FORWARDING_ON` and the adapter's name, which becomes
`NoAvailableProxies(forwardingAdapter)`. `ForwardingCard` on the home page says so, and its button calls
`HiddifyCoreService.disableEgressForwarding`: the core turns forwarding off on that adapter, tests the
servers again, and turns it back on when it stops, or at its next start if it was killed. The app never
turns it off without the button, since that can end the user's hotspot.

## Reconnect

- **Settings changed while connected:** see [settings.md](settings.md).
- **Active profile changed:** `ConnectionNotifier` listens to `activeProfileProvider` and calls
  `reconnect`, which hot-reloads when running and disconnects when there is no profile.
- **One at a time, the newest wins:** a connect or a reconnect runs alone (`SingleCall`). A change that comes
  meanwhile, also while the app still connects, waits for its end; when several wait, only the newest is made,
  with the settings as they are then. A disconnect waits for nothing and ends those that wait.
- **A change that needs a new start** (the service mode, combined connections) stops the core and connects
  again (`ConnectionRepositoryImpl._startAnew`). The connect knows how many stops there should be by then, the
  app's own among them: one more is the user's, and the VPN stays off.
- **One that is refused** before the core changed anything (terms not agreed, an invalid option) shows its
  dialog and leaves the status of the connection that still runs.
- **Desktop service lost:** `CoreInterfaceDesktopTun._watchService` checks the service every 2 s.
  A check without an answer asks the service's port (`ServiceWatch`): one that refuses connections
  twice in a row is a service that ended; one that takes them is a slow service, which is kept for
  10 checks (about a minute) before it counts as hung, since stopping it would end a VPN that works.
  A start is as patient: the engine is confirmed before the app asks the service where the system
  proxy goes, so beside a TUN an answer later than 5 s does not end the VPN. The first check with an
  answer then sets the system proxy (`_owedSystemProxy`, #3080). Without a TUN the start fails.
  A loss is `Stopped(alert: serviceLost)`, shown as "The VPN service stopped" (#2718). The app does
  not connect again by itself: a service that crashed or hung is a bug of the service or the core,
  and an automatic reconnect would hide it (see AGENTS.md). The user connects again.
- **Startup on desktop:** `restoreConnectionOnStartup` connects again when the user had connected
  (`startedByUser`): three tries, 0, 3 and 6 s apart, and only the last failure is shown.
- On mobile the VPN outlives the app; on the next launch `setup` reads its status from the platform.

## Pitfalls

- A connect that seems to do nothing is usually waiting on `_startAndWait` or `startAndConfirm`
  for an outcome the core never sent: read the core log before adding a timeout.
- The core's alerts reach Android Dart as enum ordinals through AIDL: do not reorder
  `android/app/src/main/kotlin/com/hiddify/hiddify/constant/Alert.kt`.
- The system's refusals of the TUN (Windows) and of the user's ports are recognised by their text in
  `ConnectionFailure.fromCoreMessage` (`MissingPrivilege`, `TunAddressInUse`, `LocalPortUnavailable`).
  The status stream (`CoreStatus.getCoreAlert`) and a failed start (`ConnectionFailure.fromError`,
  `_startFailure`) both go through it: a new text belongs there.
