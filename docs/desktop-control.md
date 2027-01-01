# Desktop control: tray menu, command line, sleep and wake

What a desktop user can do without opening the window, and how the VPN comes back after the
computer sleeps. The global hotkeys are on their own page ([hotkeys](hotkeys.md)); they run the
same actions.

## What it does

- **Tray menu** (Windows, macOS, Linux): connect or disconnect; a **Profile** submenu (each
  profile, the active one checked); while connected, a **Proxy** submenu (the main group's proxies,
  as the proxies page shows them, the selected one checked, at most 40, then "All proxies…");
  the service mode; **Copy terminal proxy command** (on Windows a submenu: PowerShell, Command
  Prompt, Bash/Zsh); quit.
- **Command line**: `HiddifyCli app <command>` (on macOS
  `Hiddify.app/Contents/MacOS/Hiddify app <command>`) controls the running app of the same user:
  `status`, `connect`, `disconnect`, `toggle`, `profiles`, `profile <name or id>`, `proxies`,
  `proxy <name>`, `mode <proxy|system-proxy|vpn>`. It prints what happened and exits with 1 when
  it was refused. A name matches by id, by full name in any case, or as the only name that contains
  it. Bound to a desktop shortcut, it is also the hotkey on Wayland, where an app can not grab keys.
- **Sleep and wake**: after the computer wakes, the core drops the connections the sleep left
  behind and tests every proxy again, so the VPN does not stall until each dead connection times
  out. Network changes (Wi-Fi to cable and back) were already handled by the core.
- **LAN sharing guard**: the shared ports can be limited to some addresses of the local network,
  and to some Wi-Fi networks (Windows and Linux), so sharing left on at home does not stay open on
  a public network. See [settings](settings.md) and hiddify-core `v2/config/lan_sharing_guard.go`.

## How it works

### Actions

`lib/features/desktop_control/desktop_actions.dart` holds what the tray, the hotkeys and the command
line do, each as the app's own button does it:

- `toggleConnectionFromDesktop`, `connectFromDesktop`, `disconnectFromDesktop`: with the kill
  switch's hold to stop, a disconnect only shows the window and the hint, and is refused.
- `setServiceModeFromDesktop`, `cycleServiceModeFromDesktop`: the kill switch keeps VPN mode.
- `selectProxyFromDesktop`: `ProxyRepository.selectProxy` on the main group.
- `localProxyEndpoint`, `terminalProxyCommand`: the local port is open in proxy and system proxy
  mode, and in VPN mode only with "Keep open in VPN mode" (hiddify-core `localPortOpen`); with
  "Require password" (not as the system proxy), or when LAN sharing has the same port number, the
  command carries `hiddify:<secret>@` (`localPortSecretProvider`, the rule of `connectionRouteOf`).

Each returns null when done, or why it was refused (`DesktopRefusal`), which the command line prints.

### Tray

`SystemTrayNotifier` (`lib/features/system_tray/notifier/system_tray_notifier.dart`) listens to the
connection and the profiles (`profilesNotifierProvider`). The proxies (`proxiesOverviewNotifierProvider`,
the whole list, decoded and sorted on each update of the core) are listened to all the time only on
Linux, whose tray shows a menu set beforehand. While the menu is open there is no new one (its items
would get new ids, and a click in the open menu find none). On Windows and macOS the app opens the menu itself
(`onTrayIconRightMouseDown`) and loads the proxies just before (`_loadProxies`, at most 2 s), so the
list is not kept while the window is hidden and the proxies page closed. The menu is set again only when its text changes, so a new ping
does not rebuild it. Menu keys carry a prefix (`profile:`, `proxy:`, `mode:`, `copy:`): a profile
or a proxy named like a fixed key can not be taken for it.

The icon's color tells the state (`DesktopBadgeStatus.of`): blue when disconnected, amber on the way
or while no proxy answers, green once connected, and red when the connection failed, until the next
one starts. The taskbar button and the Dock icon have the same colors; on Windows a pinned button can
not change color, so only the head of the logo's "i" does ([platforms.md](platforms.md), "Desktop window").

With "Show mode on the tray icon" in Settings > General (`Preferences.trayModeLetter`, key
`tray_mode_letter`, off by default) the connected icon also has the mode's small letter at the top
left, each in its own color: V (VPN), P (proxy), S (system proxy), R (router)
(`SystemTrayNotifier.connectedIconPath`, icons
`assets/images/tray_icon_connected_<vpn|proxy|system_proxy|router>.{ico,png}`). The kill switch
connects in VPN mode whatever the mode setting says, so it shows V (`effectiveServiceMode`). The
tooltip (not on Linux) always adds the mode's short name and the ping.

`go run tool/icons/main.go .` draws the tray and window icons from the logo, each size on its own with
the edges on whole pixels, so they are sharp at every scale, and what the pinned taskbar button gets. Change a color or a letter there, not in
the files.

### Command line

1. hiddify-core has three RPCs (`hcore_service.proto`): the app listens with
   `AppControlListener`, the command line calls `AppControl`, the app answers with
   `AppControlReply`. The core only relays (`v2/hcore/app_control.go`); a newer listener replaces
   the older one, and a request waits at most two minutes for the answer.
2. `AppControlNotifier` (`lib/features/desktop_control/app_control_notifier.dart`, started in
   `bootstrap.dart` on desktop) asks `CoreInterface.appControlEndpoint` for the front core's address
   and certificate, writes them to `<base>/grpc/app-control.json`, and listens on `fgClient`. It
   listens again on `coreRestartSignalProvider` and when the stream ends.
3. `appControlEndpoint` (desktop) makes sure the client identity on disk
   (`<base>/grpc/client.crt|key`, `GrpcClientIdentity.loadOrCreate`) is trusted: the core's process
   and the engine trust it when they start; the library is told with `AddGrpcClientPublicKey`.
4. `HiddifyCli app` (hiddify-core `cmd/cmd_app.go`) finds the base folder (Linux
   `~/.local/share/app.hiddify.com`, Windows `%APPDATA%\Hiddify\*` or the portable `data` folder,
   macOS `~/Library/Application Support/*`; or `--app-dir`, `HIDDIFY_APP_DIR`), reads the file and
   connects with mTLS, trusting only that certificate and presenting the app's client identity.

### Sleep and wake

- Windows: hiddify-sing-box reads the power events itself (`route/network.go`).
- Linux: hiddify-sing-box listens to logind's `PrepareForSleep` on the system bus, in the engine
  (the privileged service in VPN mode), and does the same as on Windows.
- macOS: the packet tunnel's `wake()` calls hiddify-core `Wake`, which resets the network
  (`resetNetworkAfterWake` in `v2/hcore/pause.go`).

## Files

- `lib/features/desktop_control/desktop_actions.dart`, `app_control_notifier.dart`
- `lib/features/system_tray/notifier/system_tray_notifier.dart`
- `lib/hiddifycore/core_interface/core_interface_desktop.dart` (`appControlEndpoint`)
- `macos/Runner/AppDelegate.swift` (`Hiddify app …` runs the core's command line)
- hiddify-core: `cmd/cmd_app.go`, `v2/hcore/app_control.go`, `v2/hcore/pause.go`,
  `v2/config/lan_sharing_guard.go`

## Rules and pitfalls

- Whoever holds `client.key` controls the app: on Linux and macOS it is made readable by its user
  alone before the key is written into it (`GrpcClientIdentity`, `restrictToOwner`), and an older
  key is restricted before `app-control.json` is written; when that fails nothing is written and
  the command line control stays off. The command line never asks the core directly to start or stop: the
  app decides, so the admin prompt, the kill switch and the profile options stay as with a tap.
- The relay is not on the privileged service's port (18020): only the front core has it.
- Add a tray item with a new key prefix, handled before the others in `onTrayMenuItemClick`.
- A command's answer is plain English for the terminal, not a translated UI text.
