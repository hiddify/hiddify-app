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

## How it works

1. The core keeps users, traffic and keys in `data/panel.db` (hiddify-core `v2/panel`).
2. The app reads the users (`PanelUsersNotifier`) and sends them in the options (`panel`,
   `SingboxPanelOption`), so a privileged service and a start without the app have them too. A
   change hot reloads the core.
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

`data/panel.db` has the passwords and keys; Android's backups leave it out.

## Files

`lib/features/panel/`, `ConfigOptions.panel*`, `HiddifyCoreService.panel*`,
`RoutingConfigNotifier` (the side menu entry).
