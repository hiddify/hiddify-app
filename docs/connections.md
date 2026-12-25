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
| `lib/features/connections/notifier/connections_notifier.dart` | `ConnectionsNotifier` (the list), `RouteTestNotifier` (the last test), the filter and name helpers |
| `lib/features/connections/widget/connections_page.dart` | `ConnectionsPage`: one box that searches the list and names a site to test, the "show program names" switch, the list |
| `lib/features/connections/widget/route_test_card.dart` | `RouteTestCard`: the result of the test, its app field and its close button |
| `lib/hiddifycore/hiddify_core_service.dart` | `watchConnections`, `closeConnection`, `testRoute` |
| `lib/features/settings/data/config_option_repository.dart` | `ConfigOptions.findProcess` (`find-process`) |

On a phone the page is the route `connections` under `/home`, and the home page shows its button
while connected. Wider (desktop, TV) it is a branch of the side menu, `/connections`, between
Profiles and Settings, and the home page has no button for it. "Test route" in the menu of the
routing options page opens the same page as the route `routeTest`, under that page at any width.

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

The page's search box also names the site to test: the route button in the box, or Enter, tests what
it holds. A search that matches no connection offers the test ("No connection to X right now").
The result is a card above the list (`RouteTestCard`), with a close button; its app field tests the
same site again as that program's connection.

`RouteTestNotifier.test(target, process:)` → `TestRoute`. The target is a domain, an IP address, host:port or
a link; the port is 443 unless the target names one (80 for `http://`). The optional app field
(`RouteTestRequest.process`) names the program the connection comes from: a process name or path
(`chrome`, `chrome.exe`) or an Android package (`com.android.chrome`); the core sets it as the
connection's program, so the rules by app (`process_name`, `process_path`, `package_name`) match. The core:

1. picks the inbound a program's connection comes in on: the TUN, else the local proxy;
2. for a domain on the TUN, asks DNS for A and AAAA as a hijacked query would (fake IP allowed),
   and records the DNS rules that matched and the servers asked;
3. walks the route rules for the answer's address with the domain set as the sniffer would find
   it, without opening anything, and returns the rule, the outbound and what each group selects.

A test that cannot run (not connected, a bad target) comes back with `error` set and no rule. A
reject rule also sets `error`, with the rule: the page shows it as blocked. A rule with
no text is the core's last one, "Other traffic" set to Block (`default-outbound`), and is shown by
that name.

## Pitfalls

- The test assumes the sniffer finds the domain. A connection whose name the core cannot read
  (no TLS SNI, an app pinned to an address) is routed by its address only.
- Rules on the protocol (`protocol: quic`, `bittorrent`) match only sniffed traffic, so the test
  does not see them.
- A `resolve` rule makes a real DNS query, as a connection would.
- The tags in the chain may carry `§`-marked parts (`direct §hide§`); `displayTag` cuts them.
