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
| `lib/features/proxy/overview/proxies_overview_notifier.dart` | `ProxiesOverviewNotifier` (the full list, `changeProxy`), sort, ping style and flag preferences, and `ProxiesFilter` (the list's own filter: hide invalid; the rest of the filter is keep top's, see Filter below) |
| `lib/features/proxy/data/proxy_repository.dart` | `ProxyRepository`: the calls to `HiddifyCoreService` |
| `lib/features/proxy/deep_search/`, `service_check/`, `keep_top/` | WARP and Psiphon endpoint search, the services check, keep-top settings |
| `lib/features/connection/widget/connection_health_sheet.dart` | the health sheet of the active server |
| `lib/features/stats/notifier/stats_notifier.dart` | `StatsNotifier` over `GetSystemInfoStream` |
| `lib/core/model/constants.dart` | `ConnectionConst.isValidDelay` |

## The lists

- `MainOutboundsNotifier` reads `HiddifyCoreService.watchActiveGroups` (`MainOutboundsInfo`);
  `ProxiesOverviewNotifier` reads `watchGroups` (`OutboundsInfo`). That full list has each proxy once, in the group
  the user picks it from: the automatic groups tell only their selected proxy and `in_use`. The core writes it
  proxy by proxy (`appendFullList` in hiddify-core `v2/hcore/proxy_list.go`), as a VPN on iOS has little memory.
- Both watch `serviceRunningProvider` and `coreRestartSignalProvider`, give an empty list while not
  running, and subscribe again when the stream ends, with a back-off from 2 to 30 s.
- The active server is the chain hop under extra security, otherwise the first item of the first
  group (`_activeOf`).
- A delay is valid when `0 < d < 65000`: 0 means not tested, 65000 or more means a timeout.
- The core's error of a failed proxy is shown as it comes, in the proxy dialog. Two errors also get a translated line that says
  what to do, found by their text: a rejected REALITY client, and a server that the Psiphon unblocker does not reach
  (`OutboundInfoCard.refusedByPsiphon`), which the health sheet says too (`ConnectionHealth.refusedByPsiphon`).
- A proxy's flag: `ipinfo` is where it exits, `serverIpinfo` where its server is. The "Flag shows"
  menu (`ProxyFlagNotifier`, preference `proxies_flag`) picks one of these looks:
  - `bubble`, the default: the exit's flag, with the server's flag in a speech bubble on its corner
    when the countries differ (`BubbleCountryFlag`);
  - `both`: the two flags split along the diagonal (`SplitCountryFlag`);
  - `server` or `exit`: one country only.

  `OutboundInfoFlag.flagCountries` chooses the countries and `proxyCountryFlag` draws them, on the
  proxies page, the home card and the proxy dialog.
- The filled row is the user's pick. When that is an automatic mode, a small blinking green dot on the flag marks the proxies the
  traffic goes through now (`proxiesInUse`, `ProxyTile.inUse`): the core names them for each group in
  `OutboundGroup.in_use`, one for `lowest`, up to three for `balance` as it spreads, and none for a strategy
  that chooses among all of them for each connection. `selected` is not enough: of a mode that spreads,
  it is only the fastest one. A tap on a marked row picks that proxy, which then stays.
- A speedometer (`TransferCheckBadge`) marks the proxies the core's automatic transfer check went through,
  green when they passed and red when not; its tooltip and the proxy dialog say how long the transfer took and
  when (`OutboundInfo.transfer_check`). Only the fastest few proxies and the one in use are checked, after each
  round of URL tests, so the others have no mark. When none passed, the core takes the test site for down and
  marks none.

## Actions

- **Select:** `ProxiesOverviewNotifier.changeProxy(group, outbound)` → `SelectOutbound`. The row shows
  as selected at the tap, before the core answers, and stays until the next list arrives; a
  refused selection puts the previous one back unless a list sent meanwhile already says what runs.
  A pick the core took is also kept in `Preferences.selectedProxies`, by group. On the desktop the
  VPN service and the proxy engine are separate cores that each remember only their own picks, so
  `MainOutboundsNotifier._applyPicks` selects the kept ones on the first list of each connection:
  a pick holds in every service mode. One the profile does not have is skipped, and stays kept.
- **Auto mode:** `DefaultProxy` (`lowest`, `stable`, …) is sent as the `default-proxy` option.
  `chooseAutoMode` also selects the `lowest` or `balance` group on the next list
  (`_applyPendingAutoMode`), because the core keeps the last manual selection across restarts.
  The `speed` goal ("Highest speed", #2939) makes the core turn its transfer check on (a download
  of at least 512 KB through the fastest servers by ping, one at a time, with the line left to the
  user for a while after each, #3178) and pick the server whose transfers took least; the "Check
  servers with a real transfer" switch only drops servers that fail it, and its sizes, when larger,
  are the ones the goal uses.
- **URL test:** `ActiveProxyNotifier.urlTest` (once a second at most) → `UrlTest(tag)`. The core answers
  before the tests end: the proxies page's test button turns until each proxy's `url_test_time` has
  changed, or no new result came for 30 seconds. It shows only while there is a list.
- **Speed test:** upload and download with an empty tag; the core picks the server. Of a group,
  the core measures as many proxies at once as `SpeedTestRequest.parallel` says and connects to two
  more meanwhile. It is `ConfigOptions.speedTestParallel` (`speed-test-parallel`, 1 by default,
  chosen in `SpeedTestDialog`) for a test of the list, and 1 for a test of one proxy: more end
  sooner, but share the device's link, so each shows a lower speed. The core runs one
  proxy's two tests in turn: each row's `OutboundInfo` says `upload_queued` / `download_queued` while its test waits (an hourglass,
  `SpeedTestQueuedIcon` in `upload_speed.dart`) and `upload_testing` / `download_testing` once it is
  connected to or measured (a spinner). A queued test counts as busy: a tap does not ask for it
  again, and the keep-tags dialog waits for it to end. Once some proxies have a result in the
  direction chosen, `SpeedTestDialog` offers to test only the others (`SpeedTestTarget.untested`,
  `withoutSpeed`): with a limit of 20, the next 20 fastest. Clearing the results starts over.
- **Keep top:** `KeepTopNotifier.choose` shows `KeepTopDialog` (see Filter) and saves the choice in the
  profile's `UserOverride`; `ProfileParser.profileOverride` sends it as `keep-top`,
  `keep-top-quick` (on unless turned off), `keep-top-first-found` (off unless turned on: the pick
  ends once `firstFoundCount(keep)` = max(2 × keep, min(20, 4 × keep)) proxies answer and keeps the
  fastest of them, for a big subscription of which few work; the core sends sing-box that count) and
  `keep-top-countries`. A subscription can set only `keep-top`. The core keeps the fastest in use
  and remembers the pings across restarts (hiddify-sing-box `keep_top`).
  The keep top footer shows for a profile of more than `bigProfileProxies` (50) proxies, or one
  whose keep top or filter was chosen; its button and its chips open the same dialog. A chip names
  at most 2 kinds or 4 regions, then how many more ("VLESS · XHTTP +3"); how many proxies work and
  fail has its own line under the figure.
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

Which proxies of a profile run is set in one dialog, `KeepTopDialog` (`keep_top/keep_top_dialog.dart`):
how many (keep top) and every filter together. Do not add another place that sets one of them. It opens
from the proxies page (`ProxiesFilterAction`, the keep top card), the profile page
(`ProfileFilterSection`, one tile with `keepTopSummary`) and the profile's menu
(`ProfileActionsMenu`), so also for a profile that is not the active one: it reads the profile's
config, and only the active profile has pings and looked-up countries.

The dialog changes nothing until OK, then pops the profile's `UserOverride` with only what the user
touched changed (a count from the subscription's header is not made the user's own).
`KeepTopNotifier.choose` saves it in one change and a connected profile reconnects (a hot reload);
`KeepTopNotifier.edit` only returns it, for the profile page, which saves it with its Save button.

**The filter of a chain hop.** While extra security or the unblocker takes its proxies from another profile, which
of them run is a filter of its own, `UserOverride.hopFilter`, kept on that other profile: the same fields, for the hop
alone. The profile's own filter does not count in the hop, and the main profile's does not either; until the user
chose, it is as a filter never touched (the subscription's `keep-top`, else 5). It is set in the same `KeepTopDialog`,
which then says whose it is (`hopNote`): from the proxies page while the hop's group is shown (`shownFilterProvider`
tells which filter the button and the card are for), and from the chain settings, connected or not (`HopFilterTile`). In
code the profile is then `ProfileEntity.asHop`, with a `hop` beside it, and must not be saved as it is:
`KeepTopNotifier` writes the answer into `hopFilter`. `ChainHopFilters` gives it to the core as `profile.filter` of the hop
(hiddify-core `config.ChainProfileFilter`), with the profile's config. A hop's proxies run under other tags than in
their profile: `ProxiesOverviewNotifier.running(hop)` has them by the profile's.

- How many: `keepTop`, or `keepTags` picked by hand (`KeepTagsDialog`). With picks by hand the ping,
  protocol, transport, security, port and region sections are hidden: the core does not look at them then. The picker
  runs every proxy of the active profile while it is open (`wakeAll`) and what is saved again after it
  (`restore`): only the connection has that, never the profile, which the system may end the app before; saves run one after the other. Its title, search and buttons stay in place, and
  its filters and notes scroll with the list, so a phone has room for the rows. On a narrow screen the
  "not connected" note is one short line, and the tray of chosen proxies shows only while the filters
  hide some of them. For a profile that is not the active one the note says so, and its button makes it
  the active one and connects (`ConnectionNotifier.connectWith`): the core runs only the active
  profile's proxies, so no connection of another one brings these a ping.
- "Working" (`keepTop` -2) goes with a number or alone. With a number (`keepTopMax`, sent as `keep-top-max`)
  the core keeps the first so many that answer and stops the test there; in a profile with no more proxies
  than that, every one that answers. A number alone is the fastest so many. A line under the title says what
  the choice does. The hourly test still gives a place to a faster one.
- Highest ping: `keepTopMaxPing`, sent as `keep-top-max-ping` (ms); the core sets sing-box
  `keep_top.max_delay`. A slower proxy rests like one that does not answer, and another takes its
  place. The limits offered are five steps around the ping of the proxy in use (`pingLimits`), fixed
  while the dialog is open; the limit saved is always among them. The saved limit never moves by itself.
- Protocol and region: only the ticked ones (`keepTopProtocols`, `keepTopCountries`) or all but them
  (`dropProtocols`, `dropCountries`). `keepProtocols` and `keepCountries` of older versions are still
  read, and move to the keep top ones when the user changes them.
- A proxy the filters leave out but a kept one connects through (its detour) still runs, only for that: the
  core puts it in no group (`config.HelperProxies`), so neither the list nor the automatic modes have it.
- A row that is only a message of the panel (traffic or days left, on port 1 or 0.0.0.0) is in the list, but in no
  automatic group. With one real server beside it there is no automatic group either, as in a profile of one server.
- Region and highest ping rest only the proxies the core can start when needed. Psiphon, Tor and the DNS
  tunnels run all the time and stay in the automatic modes whatever their region.
- Exit in the server's country: `keepTopSameCountry`, sent as `keep-top-same-country`; the core sets sing-box
  `keep_top.same_country`. A proxy whose server and exit are in different countries rests, so the automatic
  modes do not choose it. Both countries are looked up after a proxy's test, so the first pick takes longer, and
  a proxy behind a CDN may be left out. When none fits, the core keeps a few in use anyway. A pinned or selected
  proxy, and the ones a routing rule keeps for itself, run wherever they are. It is the user's alone: a
  subscription can not set it.
- Transports: `keepTopTransports`. Security: `keepTopSecurity`, `reality` and `tls`, a section of its own. Port:
  `keepTopPorts` (sent as `keep-top-ports`), the ports of the servers, the ones of the most proxies first and the rest
  behind "Show more". A proxy must be of what is ticked in every section. One with no single port (WARP, port
  hopping, a WireGuard of several peers) counts as having none (`proxyPort`, the core's `config.ProxyPort`).
  A protocol with no transport or security of its own (Shadowsocks, Hysteria2, WireGuard, ...), or a proxy with
  no port, runs when its protocol is ticked, whatever the other sections say, and not when only those are ticked. The rule is the core's `config.KindProxies`; `isOfKinds` in
  `keep_top.dart` is the app's one copy of it, for the counts and the config editor.
- Beside each protocol, transport, security and port is how many proxies it brings with what is ticked in the other
  sections (`countKinds`): `VMess 0` with gRPC ticked means the profile has no VMess over gRPC. The figure
  in the title follows them too; pings, regions and names are not counted in it.
- Hide: insecure (`dropInsecure`), duplicates (`dropDuplicates`), and invalid, the list's own
  (`ProxiesFilter`, preference `proxies_filter_hide_invalid`, for every profile): a config the core could
  not read never answers, and keep top rests it already. Groups and the selected proxy always stay.
- More options: name patterns (`keepNames`, `dropNames`), quick test, stop at the first working.
- The filter button is lit while any of these, or keep top, leaves proxies out.
