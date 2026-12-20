# Proxies and stats

While connected, the core streams its groups and servers (with pings, IP info, errors and speeds)
and its system stats. The app shows them, sends the user's selection back, and asks for URL tests,
speed tests, deep search and service checks. All of it goes through `bgClient`
([core-link.md](core-link.md)); groups, testing and monitoring themselves are in hiddify-core and
hiddify-sing-box.

## Files

| File | What it holds |
|---|---|
| `lib/features/proxy/active/active_proxy_notifier.dart` | `MainOutboundsNotifier` (the main groups), `ActiveProxyNotifier` (URL test, speed tests, `switchToLowest`), `ActiveProxyCard`, `chooseAutoMode` |
| `lib/features/proxy/overview/proxies_overview_notifier.dart` | `ProxiesOverviewNotifier` (the full list, `changeProxy`), sort, ping style and flag preferences, and `ProxiesFilter` (the page's filter: highest ping, protocol incl. REALITY, hide insecure or invalid; see Filter below) |
| `lib/features/proxy/data/proxy_repository.dart` | `ProxyRepository`: the calls to `HiddifyCoreService` |
| `lib/features/proxy/deep_search/`, `service_check/`, `keep_top/` | WARP and Psiphon endpoint search, the services check, keep-top settings |
| `lib/features/connection/widget/connection_health_sheet.dart` | the health sheet of the active server |
| `lib/features/stats/notifier/stats_notifier.dart` | `StatsNotifier` over `GetSystemInfoStream` |
| `lib/core/model/constants.dart` | `ConnectionConst.isValidDelay` |

## The lists

- `MainOutboundsNotifier` reads `HiddifyCoreService.watchActiveGroups` (`MainOutboundsInfo`);
  `ProxiesOverviewNotifier` reads `watchGroups` (`OutboundsInfo`).
- Both watch `serviceRunningProvider` and `coreRestartSignalProvider`, give an empty list while not
  running, and subscribe again when the stream ends, with a back-off from 2 to 30 s.
- The active server is the chain hop under extra security, otherwise the first item of the first
  group (`_activeOf`).
- A delay is valid when `0 < d < 65000`: 0 means not tested, 65000 or more means a timeout.
- A proxy's flag: `ipinfo` is where it exits, `serverIpinfo` where its server is. The "Flag shows"
  menu (`ProxyFlagNotifier`, preference `proxies_flag`) picks one of these looks:
  - `bubble`, the default: the exit's flag, with the server's flag in a speech bubble on its corner
    when the countries differ (`BubbleCountryFlag`);
  - `both`: the two flags split along the diagonal (`SplitCountryFlag`);
  - `server` or `exit`: one country only.

  `OutboundInfoFlag.flagCountries` chooses the countries and `proxyCountryFlag` draws them, on the
  proxies page, the home card and the proxy dialog.

## Actions

- **Select:** `ProxiesOverviewNotifier.changeProxy(group, outbound)` → `SelectOutbound`. The row shows
  as selected at the tap, before the core answers, and stays until the next list arrives; a
  refused selection puts the previous one back unless a list sent meanwhile already says what runs.
- **Auto mode:** `DefaultProxy` (`lowest`, `stable`, …) is sent as the `default-proxy` option.
  `chooseAutoMode` also selects the `lowest` or `balance` group on the next list
  (`_applyPendingAutoMode`), because the core keeps the last manual selection across restarts.
  The `speed` goal ("Highest speed", #2939) makes the core turn its transfer check on (a download
  of at least 512 KB through the fastest servers by ping, one at a time) and pick the server whose
  transfers took least; the "Check servers with a real transfer" switch only drops servers that
  fail it, and its sizes, when larger, are the ones the goal uses.
- **URL test:** `ActiveProxyNotifier.urlTest` (once a second at most) → `UrlTest(tag)`.
- **Speed test:** upload and download with an empty tag; the core picks the server. Of a group,
  the core measures a few proxies at once and one proxy's two tests in turn: each row's
  `OutboundInfo` says `upload_queued` / `download_queued` while its test waits (an hourglass,
  `SpeedTestQueuedIcon` in `upload_speed.dart`) and `upload_testing` / `download_testing` once it is
  measured (a spinner). A queued test counts as busy: a tap does not ask for it again, and the
  keep-tags dialog waits for it to end.
- **Keep top:** `KeepTopNotifier.choose` shows `KeepTopDialog` and saves the choice in the
  profile's `UserOverride`; `ProfileParser.profileOverride` sends it as `keep-top`,
  `keep-top-quick` (on unless turned off), `keep-top-first-found` (off unless turned on: the pick
  ends once `firstFoundCount(keep)` = max(2 × keep, min(20, 4 × keep)) proxies answer and keeps the
  fastest of them, for a big subscription of which few work; the core sends sing-box that count) and
  `keep-top-countries`. A subscription can set only `keep-top`. The core keeps the fastest in use
  and remembers the pings across restarts (hiddify-sing-box `keep_top`).
  The keep top button and footer show for a profile of more than `bigProfileProxies` (50) proxies, or
  one whose keep top was chosen.
- **Deep search, service check, clear speed tests:** `StartDeepSearch`, `CheckServices` (a stream),
  `ClearSpeedTests`.

## Stats

`StatsNotifier` follows the same pattern as the lists over `GetSystemInfoStream`: memory,
goroutines, connections, up and down speed and totals, the current outbound and profile. The stats
cards and the side bar show it.

## Pitfalls

- A list that stops updating after sleep or resume is a stream that ended without being followed
  again: check the watched providers and the back-off, not the core first.
- Tags with `§hide§` are hidden by the core; display names are cut at `§`.

## Filter

The filter button of the proxies page (`_FilterDialog`) leaves proxies out of the list. It is
saved in the preferences `proxies_filter_max_ping`, `proxies_filter_protocol`, `proxies_filter_hide_insecure`, `proxies_filter_hide_invalid` (`ProxiesFilterNotifier`) and applied in the page (`ProxiesFilter.apply`),
not in the notifier, because the notifier sorts the list the core sent in place and a looser filter
must bring the proxies back.

- Highest ping: hides a proxy whose ping is over the limit, a timeout too. A proxy not tested yet
  (ping 0) stays.
- Protocol: the first part of the proxy's display type (`VLESS` in `VLESS · XHTTP · REALITY`). `REALITY` is one of the choices, beside the protocols: it matches every proxy whose display type has a `REALITY` part (the core writes it, `ProxyDetail`, so no core field is needed).
- Hide insecure: leaves out a proxy whose `insecure_reason` the core filled (the same one that shows the "Insecure" badge).
- Hide invalid: leaves out a config the core could not read (`OutboundInfoCard.isInvalid`, its display type starts with `Invalid:`). The row of such a config also shows a red error mark (`_InvalidBadge` in `proxy_tile.dart`).
- Duplicates are not filtered here: the core sends no server or key per proxy. The config editor's "Clean up" finds them (see profiles.md).
- Groups and the selected proxy always stay.
