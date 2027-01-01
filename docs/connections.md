# Connections and route test

While connected, the connections page lists every connection the core carries, with the rule and
the proxies each went through, its program and its traffic, and closes one or all of them. Its
route test tells where a connection to a site would go, without opening it. All of it goes through
`bgClient` ([core-link.md](core-link.md)); the list and the test themselves are in hiddify-core
(`v2/hcore/connections.go`, `route_probe.go`) and hiddify-sing-box
([route probe](../hiddify-core/hiddify-sing-box/docs/hiddify/features/route-probe.en.md)).

## Files

| File | What it holds |
|---|---|
| `lib/features/connections/notifier/connections_notifier.dart` | `ConnectionsNotifier` (the list), `RouteTestNotifier` (the test's fields and result), the filter and name helpers |
| `lib/features/connections/model/route_test_query.dart` | `RouteTestQuery`: the fields of a route test |
| `lib/features/connections/widget/connections_page.dart` | `ConnectionsPage`: one box that searches the list and names a site to test, the "show program names" switch, the list |
| `lib/features/connections/widget/route_test_card.dart` | `RouteTestCard`: the fields of the test, its result and its close button |
| `lib/features/connections/widget/app_picker_dialog.dart` | `AppPickerDialog`: the apps to pick the app field from, with a search |
| `lib/hiddifycore/hiddify_core_service.dart` | `watchConnections`, `closeConnection`, `testRoute` |
| `lib/features/settings/data/config_option_repository.dart` | `ConfigOptions.findProcess` (`find-process`) |

On a phone the page is the route `connections` under `/home`, and the home page shows its button
while connected. Wider (desktop, TV) it is a branch of the side menu, `/connections`, between
Profiles and Settings, and the home page has no button for it. "Test route" in the menu of the
routing options page opens the same page as the route `routeTest`, under that page at any width,
with the fields of the test open.

## The list

- `ConnectionsNotifier` reads `HiddifyCoreService.watchConnections` (`ConnectionsListener`, a list
  every second). It watches `serviceRunningProvider` and `coreRestartSignalProvider`, gives null
  while not connected, and subscribes again when the stream ends, with a back-off from 2 to 30 s,
  as `StatsNotifier` does.
- Each `Connection` has the host (sniffed, or mapped back from a fake IP), the destination, the
  sniffed protocol, the rule (`"rule => action"`, empty for the final outbound), the chain from the
  outbound the route chose down to the one that dials, the bytes and the speed since the previous
  list, and the program.
- The core keeps the list in the Clash API's traffic manager: with `enable-clash-api` off the
  stream fails with `FAILED_PRECONDITION`, and the page shows the error.
- **Close:** `CloseConnection` with an id, or `all`. A connection that closed meanwhile is not an
  error.

## Program names

`find-process` (off by default, not on iOS, which cannot tell) makes the core's route look up the
program of each connection: a path on Windows, Linux and macOS, a package name on Android. It costs
a lookup per connection. It is a route option the core cannot hot reload, so changing it while
connected restarts the core ([settings.md](settings.md)).

## Route test

The route button in the page's search box, or Enter, tests the site it holds; with an empty box the
button opens the card with empty fields. An IP address goes in the IP address field, anything else in
the site field. The port of `domain:port`, `IPv4:port` or `[IPv6]:port` goes in the port field, so the
same site can be tested with another port there; a link stays whole in the site field. A search that
matches no connection offers the test ("No connection to X right now"). The card (`RouteTestCard`) is
above the list. Its fields:

| Field | `RouteTestRequest` | Meaning |
|---|---|---|
| Site | `target` | a domain, an IP address, host:port or a link |
| IP address | `address` | with a site, the address the program connects to: DNS is not asked. Without one, what is tested |
| App | `process` | the program the connection comes from: a process name or path (`chrome`, `chrome.exe`) or an Android package (`com.android.chrome`). The core sets it as the connection's program, so the rules by app (`process_name`, `process_path`, `package_name`) match |
| Port | `port` | used when the site names none; empty is 443 (80 for `http://`) |
| TCP or UDP | `network` | for the rules by network |

The app button lists the installed apps on Android; elsewhere the programs of the current
connections, so it shows only while "Show program names" is on and found some. An app that App-based
routing keeps out of the VPN has a mark: the rules never see it.

The fields are in `RouteTestNotifier` (`RouteTestState.query`), not in the card, so a test from the
search box (`testSite`) keeps the app, the port and the network; it replaces the site and the IP
address of the test before. A port from the search box is of that search only: the next one without a
port gets back the port from before, unless the user changed the field meanwhile. A change of a field
drops the result, also one still to come: what is shown is always of the fields shown. `test()` → `TestRoute`. The core:

1. picks the inbound a program's connection comes in on: the TUN, else the local proxy;
2. for a domain with no address given, on the TUN, asks DNS for A and AAAA as a hijacked query would (fake IP allowed),
   and records the DNS rules that matched and the servers asked;
3. walks the route rules for that address with the domain, and the protocol usual for the port and
   network (TLS, HTTP, QUIC, DNS), set as the sniffer would find them, without opening anything, and returns the rule, the outbound and what each group selects.

### Before connecting

While not connected, the test runs on what a connect would start: `RouteTestNotifier` gives the active
profile's config file and the options (`fullOptionsOverrided`), and `HiddifyCoreService.testRoute` asks
the app's own core (`fgClient`, `config_path` and `hiddify_settings_json`; the settings are not kept). The
core (`route_probe_offline.go`) builds the config and starts only its router: nothing listens, no proxy
is dialed or tested, and no DNS is asked, so the tested name does not leave the device.

- A site with no address is matched by its name only; the card says to give the address to check the
  rules by IP too (`offlineNote`).
- Rule sets the route rules use and the cache file lacks are downloaded directly, as the app's own
  files are, and kept for the next connect. The ones that did not come are named (`missingRuleSets`),
  and are tried again after 2 minutes.
- The chain ends at what the main selector selects: an automatic group has no pick before its tests.
  Where a separate service runs the VPN (Windows, Linux, macOS), it has a cache file of its own, so the
  selection shown may not be the one the VPN will use.
- Connecting or disconnecting drops the result, as something else answers the test then.

A test that cannot run (no profile, a bad target) comes back with `error` set and no rule. A
reject rule also sets `error`, with the rule: the page shows it as blocked. A rule with
no text is the core's last one, "Other traffic" set to Block (`default-outbound`), and is shown by
that name.

## Pitfalls

- The test assumes the sniffer finds the domain. A connection whose name the core cannot read
  (no TLS SNI, an app pinned to an address) is routed by its address only.
- The protocol is a guess from the port: UDP to a site or to port 443 is taken as QUIC, so Block QUIC
  shows. Rules on other protocols (`bittorrent`) match only sniffed traffic; the test does not see them.
- A `resolve` rule makes a real DNS query, as a connection would.
- The tags in the chain may carry `§`-marked parts (`direct §hide§`); `displayTag` cuts them.
