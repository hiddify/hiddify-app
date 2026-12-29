# Core link

The app never builds a sing-box config and never routes traffic. It asks hiddify-core, over gRPC on
loopback, to parse profiles, take the settings, start, stop and reload, and it reads the core's
status, logs, server list and stats as gRPC streams. The RPCs are listed in
[hiddifyrpc.md](../hiddify-core/docs/hiddifyrpc.md); the `.proto` files are in
`hiddify-core/v2/**`, and their Dart stubs are committed in `lib/hiddifycore/generated/`.

## Two cores, two clients

| Client | What it talks to | Used for |
|---|---|---|
| `fgClient` (front) | the app's own core, in the app process or a helper process | `Parse`, `ChangeHiddifySettings`, `FetchUrl`, encodify and config encryption, `GetLANIP`, `GetCoreVersion` (the About page), `NetworkCheck` (a stream) |
| `bgClient` (background) | the core that holds the connection | `Start`, `Stop`, `HotReload`, `Restart`, status, logs, outbounds, stats, URL and speed tests; `ChangeHiddifySettings` too |

`bgClient` may be the same channel as `fgClient` (desktop proxy mode without an engine process),
an engine process, the Android or iOS VPN service, or a privileged service reached with an
`x-hiddify-secret` header. Never assume it is the front core.

Downloads (`FetchUrl`, `DownloadFile`) run in the front core, which does not hold the connection. While
the connection runs, `HiddifyCoreService.connectionRoute` (`connectionRouteOf` in
`connection_proxy.dart`) tells the core how to reach it, and the core tries that first, so a download
goes where the user's other apps go and its name is looked up by the connection, not by the device's
DNS (#2905):

- proxy and system proxy mode: `proxy`, the local SOCKS5 port, with its secret when it asks for one;
- VPN mode: `vpn`, no port (none is open there). The core dials through its engine when that runs in
  the same process (Android, whose VPN leaves the app out), else directly, the TUN carrying the
  connection, with the name asked of the TUN's DNS (`config.TunDNSAddress`);
- VPN mode with "Other traffic: Block", except on Android: `proxy`, the app's own port (`app-proxy-port`,
  `appProxyProvider`). The core refuses what no rule matches, the app inside the VPN too, but lets that port
  through (`appPortRule`).

The route is that of the options last sent to the core; when this run of the app sent none (the VPN was
started from the tile, a shortcut or the widget, or before the app was closed), that of the settings.
When that way gets no answer, the direct ways and their fallbacks follow.

| Port | Who listens |
|---|---|
| 17078 | front core (Android, iOS, Windows, Linux) |
| 17079 | background core: the mobile VPN service, or the desktop engine process |
| 17080 | the macOS app's front core |
| 18020 | the privileged desktop service `HiddifyAdminBG` (Windows, Linux, unsigned macOS) |
| 18021 | the Linux AppImage root service |

These are the usual ports. When another program already listens on one (another copy of Hiddify,
an app built on hiddify-core, anything), the app moves that core to a free port the system chooses,
instead of failing or talking to a core that is not its own (`CorePorts.pick` in `core_ports.dart`):

- Windows, Linux, macOS: the app's core (library or process), the engine process and the AppImage
  service each take their port when they start. A core process reports where it listens with a
  `HIDDIFY_CORE_LISTEN <address>` line before `HIDDIFY_CORE_READY`.
- Android, iOS: the two ports are kept in `<baseDir>/grpc_ports.json` (`MobileCorePorts`), because
  both cores outlive the Flutter engine. An open front port is the app's core only when this process
  set it up (`frontPid`) and it accepts the app's credentials. The VPN core moves, in a setup while
  stopped and before a start, when nothing can listen on its port and no server there accepts the
  app's credentials. Whether a port is taken is tried by listening on it, never by connecting:
  Android 17 drops loopback connections between apps and profiles, so a taken port looks closed.
  The native side gets the port with every `setup` and `start`; Android keeps the last one for the
  tile and always-on (`Settings.grpcServiceModePort`), and the iOS extension reads `back` from the
  file when the system starts it (On-Demand).
- Android, a start without the app (the tile, the widget, a shortcut, always-on): the service checks
  the port itself (`bg/CorePorts.kt`), since a copy of Hiddify in the work profile shares the
  loopback ports. A new port goes to `Settings`, to `grpc_ports.json`, and to the app with the
  `Started` status (`grpcPort` in the event), which then replaces its background client.
- The Clash API (16756 by default) moves to a free port too when its own is taken at a start; the
  core does that (`v2/hcore/clash_port.go`) and logs the port. The local proxy port (12334) is not
  moved by itself: the user sets it, and gives it to other programs. When it cannot be opened, the app
  offers another one (`LocalPortOffer`, [connection.md](connection.md)).
- The core moves its gRPC server when `Setup` asks for another address than it listens on (a core
  that outlived the app's Dart side). `hcore.GrpcListenAddress` tells the address; port 0 takes a
  free one.

The privileged service (18020) is one per machine and is not moved. The CLI takes
`HiddifyCli run --listen 127.0.0.1:0 --web-port <port>` to run several cores side by side.

The channels use mTLS: the app makes a client identity in `<baseDir>/grpc/`, the core trusts it, and
the app trusts the core's public key (`grpc_client_identity.dart`, `mtls_channel_cred.dart`). On
Android and iOS the existence of that folder is also how the native code knows which mode to use.

The privileged service (18020, the AppImage's 18021) shows a certificate of its own, and the app speaks
to no other (`service_credentials.dart`, hiddify-core `adminbgservice/certificate.go`): another program
that took the port while the service was down would get the control secret and the profile. The installed
service keeps it in its folder, `control.crt`, which only an administrator can write; the AppImage's
makes one at each run and prints it with its ready line. The secret (`x-hiddify-secret`) is what tells
the service that the app may use it. The macOS Network Extension's control port has the secret only.

## Files

| File | What it holds |
|---|---|
| `lib/hiddifycore/hiddify_core_service.dart` | `HiddifyCoreService`: every call, the status subject, start/stop/reload/restart, log listeners |
| `lib/hiddifycore/core_interface/core_interface.dart` | `CoreInterface`: the platform contract and its capability getters (`managesLifecycle`, `managedStatus`, `clientChanges`, `coreSharesProcess`, …); `startOnceStopped`, `startAndConfirm`, `restartAndConfirm` |
| `core_interface_wrapper.dart` | `getCoreInterface()`: Android and iOS → `CoreInterfaceMobile`, macOS → `CoreInterfaceMacOS`, Windows and Linux → `CoreInterfaceDesktopTun` |
| `core_interface_mobile.dart` | method and event channels, the two mobile ports |
| `core_ports.dart` | `CorePorts` (a usual port or a free one), `MobileCorePorts` (`grpc_ports.json`) |
| `core_interface_desktop.dart`, `core_process.dart` | the FFI library or core process, the engine process, crash restarts |
| `core_interface_desktop_tun.dart`, `appimage_service.dart` | the privileged service on Windows and Linux, the AppImage service, the service watchdog |
| `core_interface_macos.dart` | the macOS Network Extension or tunnel service |
| `vpn_config_snapshot.dart` | inlines the files a config references, for a privileged engine that cannot read the app's folders |
| `init_signal.dart` | `CoreRestartSignal`: bumped whenever the gRPC clients are replaced |
| `grpc_stream_cancel.dart` | `cancelOnUnsubscribe`, `cancelOnUnsubscribeKeeping` |
| `grpc_errors.dart` | `isCoreGoneError`: the errors expected while the core is down |

## Setup

`HiddifyCoreService.init()` runs at startup (`lib/bootstrap.dart`) and on every return from the
background (`lib/features/app/widget/app.dart`). It calls `setup()`, which runs in `_inFrontOrder`
so setups and `closeFront()` never interleave. `_setup` calls `core.setup(...)` and starts the log
and status listeners. On success `init()` (not `_setup`) bumps `coreRestartSignalProvider`, so every
stream provider subscribes again on the new channel; `start`, `reload` and a `clientChanges` event
bump it too. A failed setup does not stop the app: it logs the error and, except on iOS, publishes
STOPPED and shows an error toast.

A front call takes its client with `_front()`, which first sets the core up again if it was closed
(the app went to the background) or has gone (a desktop core process given up after crashes). That
setup goes straight to `_setup` and does not bump `coreRestartSignalProvider`.

## Rules

- **A lifecycle reply is not the outcome.** The core answers `Start`, `Restart` and `HotReload` at
  once and reports what happened on `CoreInfoListener`. Use `_startAndWait`, `startAndConfirm`
  or `restartAndConfirm`.
  A STOPPED seen before STARTING is the previous state, not a failure.
- **Wrap every stream** with `cancelOnUnsubscribe`. An unread or paused gRPC stream fills the
  HTTP/2 window and stalls every call on the same channel.
- **Subscribe again.** A stream provider watches `coreRestartSignalProvider` and
  `serviceRunningProvider` and subscribes again with a back-off when its stream ends (iOS suspend
  and Mac sleep end them). Copy the pattern of `MainOutboundsNotifier` or `StatsNotifier`.
- `listenSingle(key, …)` keeps one subscription per key; use it for long-lived listeners.
- A `.proto` change is made in hiddify-core and regenerated with `make protos`, which also updates
  the Dart and Kotlin stubs. Only additions are compatible with older cores.
- **Never hide a core bug** with retries or delays here (see [AGENTS.md](../AGENTS.md)). The waits
  above implement the core's documented contract; they are not a pattern for new workarounds.
