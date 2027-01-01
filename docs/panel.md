# Internal panel

Settings → Advanced → Internal panel, and, while it is on, an entry of its own in the side menu. It
shares this device's connection with people: each has a name, a strong password made for them, a
traffic count, and one link with every server. Its switch is the connection sharing switch
(`ConfigOptions.allowConnectionFromLan`); turning sharing on elsewhere in the app opens this page.

## Who can join

- **This network**, always.
- **The internet**, when asked for, at the address the user gives. The encrypted servers and the
  share pages then answer public addresses too; the router has to forward their ports. SOCKS and HTTP
  never do: the core refuses a public source as the connection is accepted
  (`private_source_only` of hiddify-sing-box). Without it no server answers a public address, TCP or UDP.
  People from the internet do not reach the other devices of the network, and nobody this device's own
  services: the route rules check each connection, and `v2/panel/guard.go` each packet of a UDP session.
- "Allowed addresses" and "trusted Wi-Fi" of the connection sharing count for all of it while the internet is off.

## Servers

| Server | Port | Notes |
|---|---|---|
| Hysteria2 | 12341 UDP | self-signed certificate, pinned by its links |
| VLESS | 12343 TCP | VLESS encryption (post-quantum) |
| Shadowsocks | 12344 TCP and UDP | `2022-blake3-aes-128-gcm` |
| IKEv2 | 500, 4500 UDP | off by default; needs VPN mode or administrator rights, not on Android or iOS |
| SOCKS and HTTP | the sharing port, 12338 | not encrypted, so each person has another password for it (`Certificates.SOCKSPassword`); takes the one shared password too |
| share pages | 12342 TCP | HTTPS |

Which of them run, and their ports, are on the page's inner page, `PanelProtocolsPage`.

SOCKS and HTTP are off until the user turns them on and agrees to a warning (`turnSocksOn`): they are not
encrypted, so they are for a network one trusts only. Who shared the connection before this keeps them on
(`PreferencesVersion7Migration`).

When another program has the port of the share pages, `PanelStatus` says so, with a free one. The page
then asks for another port once (`changePagePort`), and the person's sheet says why there is no QR code.
Every link has the port in it, so the ones given before stop working, which the prompt tells.

In VPN mode the Windows service opens the system firewall for these ports: for the local network's
addresses, and for everyone only those of the encrypted servers and the share pages while the internet
is on (`lan_sharing_windows.go`).

## How it works

1. The core keeps users, traffic and keys in `data/panel.db` (hiddify-core `v2/panel`).
2. The app reads the users (`PanelUsersNotifier`) and sends them in the options (`panel`,
   `SingboxPanelOption`), so a privileged service and a start without the app have them too. A
   change hot reloads the core.
   With them go the keys that links, server passwords and certificates are made of
   (`PanelUsersNotifier.keys`, hiddify-core `v2/panel/keys.go`). The VPN's core may be another program with
   a store of its own, as on a desktop; with the app's keys it serves the same links as proxy mode.
   They are as secret as the passwords: never in an export or a log. Each core counts
   what goes through it, and the app's has the whole count: `HiddifyCoreService.panelStatus` gives it what
   the engine counted (`PanelMergeTraffic`, hiddify-core `v2/panel/traffic_together.go`), also right before
   a stop. It adds only what is new since the last time, so nothing counts twice. A reset is the app's
   core's alone.
3. The core builds the servers (hiddify-core `v2/config/panel.go`) and counts each user's traffic.
   The app asks it with `PanelStatus`.
4. A person's QR code is the address of their share page. A browser gets one page, with help for IKEv2
   and SOCKS only; the Hiddify app gets a subscription with every server, and other apps get links. With
   the internet on, it has the servers at both addresses.
5. Nobody signs the page's certificate. Importing such a link, the app shows a security code, the same as on
   the QR code's sheet, and asks once whether to trust it (`TrustServerDialog`). It keeps the key
   (`TrustedServers`); another key from that address gets a warning in place of the question. Only a share link (`/share/<token>`) is
   asked about: a provider's wrong certificate stays an error.

6. IKEv2 needs an authority that the guest installs. It is made only when IKEv2 runs, and can sign for private addresses
   and the one internet host alone, so its key is of no use for a website. Another host makes another one, which guests
   install again.

`data/panel.db` has the passwords and keys, and the running config (`data/current-config.json`) too; Android's backups leave
both out. A damaged `panel.db` is put aside (`panel.db.damaged`) and made anew.

## Files

`lib/features/panel/`, `ConfigOptions.panel*`, `HiddifyCoreService.panel*`,
`RoutingConfigNotifier` (the side menu entry).
