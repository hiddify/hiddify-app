# Network check

A page that tests, from the device and without the VPN, what the network lets through, and
suggests the kind of proxy that can get out. It is for when nothing connects: it tells a blocked
TLS from a captive Wi-Fi from a network where only DNS gets out. It is reached from the leak test
page (`LeakTestPage`, the "Check the network" card shown while disconnected), route `networkCheck`
(`/home/network-check`).

## Files

| File | What it holds |
|---|---|
| `lib/features/network_check/widget/network_check_page.dart` | `NetworkCheckPage`: the start button, the suggestion card, one tile per check with its servers |
| `lib/features/network_check/notifier/network_check_provider.dart` | `networkCheckProvider`, the core's stream while the page shows it |
| `lib/hiddifycore/hiddify_core_service.dart` | `HiddifyCoreService.networkCheck`: the `NetworkCheck` RPC on the front core |
| `hiddify-core/v2/hcore/network_check.go` | the checks, the statuses and the suggestion |
| `assets/translations/*.i18n.json` | `pages.networkCheck` |

## How it works

1. The user taps "Check". The page watches `networkCheckProvider` only from then on and only
   while the connection is `Disconnected`: with the VPN on, the probes could go through it and
   would say nothing about the network. Leaving the page, or connecting, cancels the stream and
   the core stops the checks.
2. `HiddifyCoreService.networkCheck` calls `NetworkCheck` on `fgClient` (the front core, set up
   with `_front()`), wrapped with `cancelOnUnsubscribe`.
3. The core runs every check and each check's servers side by side, each server bounded by 6 s,
   with no proxy and no outbound:
   - `NETWORK_CHECK_HTTP`: `generate_204` from two connectivity servers; another answer is a login
     page or a filter (PARTIAL).
   - `NETWORK_CHECK_SYSTEM_DNS`: `www.google.com` and a random `*.sslip.io` name with the device's
     resolver; the random name has to reach sslip.io's own servers, as a DNS tunnel's queries do.
   - `NETWORK_CHECK_UDP_DNS`: one UDP query to 1.1.1.1, 8.8.8.8 and 9.9.9.9; the first answer is
     read, and one in 10.10.34.0/24 (or private) is an injected one (PARTIAL).
   - `NETWORK_CHECK_TLS`: a TLS handshake with the ClientHello of Chrome to three sites; a
     certificate that is not the site's is PARTIAL.
   - `NETWORK_CHECK_QUIC`: a QUIC handshake (h3) to two sites.
   - `NETWORK_CHECK_IPV6`: a TCP connection to two public IPv6 addresses.
4. The whole `NetworkCheckReport` comes at the start (all CHECKING) and again after each server
   answers. A check is OK when all its servers answered as they should, FAILED when none answered,
   PARTIAL between.
5. With the last one, `done` is set and `suggestion` is filled, in this order: TLS to every site
   → OPEN; to some → TLS; HTTP got a page of the network → CAPTIVE; QUIC → UDP; plain HTTP →
   PLAIN; any DNS → DNS_TUNNEL; else OFFLINE. With OPEN and the QUIC check FAILED, the page says that
   UDP looks blocked and to use proxies over TLS (`_SuggestionCard`).

## Rules and pitfalls

- The checks run only when the user asks; there is no background scan. A run is about a dozen
  connections and ends within about 6 s.
- The suggestion is a hint about the kind of protocol, not a choice of server: the app does not
  change profiles or settings from it.
- A new check or suggestion in the core shows with its proto name until the app knows it; add its
  strings under `pages.networkCheck` and a case in `NetworkCheckPage`.
- The check ids, statuses and suggestions are proto enums shared with the core
  (`hiddify-core/v2/hcore/hcore.proto`); add values, never renumber.
