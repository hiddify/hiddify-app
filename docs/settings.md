# Settings

The settings the core uses are kept as preferences in the app, built into one object,
`SingboxConfigOption`, and sent to the core as JSON with `ChangeHiddifySettings`. The core reads that
JSON into its `HiddifyOptions` (kebab-case keys, `hiddify-core/v2/config/hiddify_option.go`) and builds
the sing-box config from it. App-only preferences (window, language, intro, …) never reach the core.

## Files

| File | What it holds |
|---|---|
| `lib/features/settings/data/config_option_repository.dart` | `ConfigOptions` (one `PreferencesNotifier` per setting, the `preferences` map, `singboxConfigOptions`); `ConfigOptionRepository` (`fullOptionsOverrided`, `withKillSwitch`, `keepOwn*`) |
| `lib/singbox/model/singbox_config_option.dart` | `SingboxConfigOption`: the JSON the core gets, `FieldRename.kebab` |
| `lib/singbox/model/singbox_config_enum.dart` | the enums of those options; each has a `key`, the string in the JSON |
| `lib/features/settings/notifier/config_option/config_option_notifier.dart` | `ConfigOptionNotifier`: applies a change to a running core; options export and import |
| `lib/features/settings/overview/settings_page.dart`, `overview/sections/*` | the settings pages |
| `lib/features/settings/widget/preference_tile.dart` | the common tiles |
| `lib/core/preferences/general_preferences.dart` | `Preferences`: the app's own preferences, not sent to the core |
| `lib/core/utils/preferences_utils.dart` | `PreferencesNotifier.create`, `PreferencesEntry` (key, default, validator) |

## From preferences to the core

1. Each setting is a `PreferencesNotifier` in `ConfigOptions`, stored in SharedPreferences under its
   kebab-case key (`resolve-destination`, `mixed-port`, …).
2. `ConfigOptions.singboxConfigOptions` watches all of them and builds a `SingboxConfigOption`
   (`_singboxConfigOptions`). With the kill switch on, the result goes through `withKillSwitch`
   (VPN mode, strict route, no system proxy; without "Custom routing" also no region bypass, no
   direct `default-outbound` and no `unowned-tun` bypass).
3. At connect, `ConfigOptionRepository.fullOptionsOverrided(profile.profileOverride())` puts the
   profile's overrides on top. A profile cannot change the kill switch or the user's own block-QUIC
   choice, and keeps the user's DNS behind extra security.
4. `HiddifyCoreService.changeOptions` sends the JSON. On mobile it goes to the front core and then
   to `bgClient`. Where the core manages its own lifecycle (Windows, Linux, macOS), it goes through
   `core.setOptions` instead. That call keeps the options for the start and sends them to the front
   core with `enable-tun` off when the privileged service or the extension owns the TUN. On Windows
   and Linux it also sends them to a running proxy engine. The privileged service and the macOS
   extension get the options only when they are started.
5. `unowned-tun` (`off`, `block` or `bypass`; Android only, off by default, `ConfigOptions.unownedTun`, routing options
   page): the core adds a rule after `hijack-dns` (reject, or route to direct) for TCP/UDP that enter `tun-in` with no
   owning app (an app left out of the VPN that binds its socket to the VPN network, #2927). A
   profile cannot change it.
6. `default-outbound` (`proxy`, `direct` or `block`; `proxy` by default, `ConfigOptions.defaultOutbound`, the
   "Other traffic" choice under the rule list on the routing options page): the core's `route.final`.
   `direct` sends what no rule matches out directly, so only the rules' traffic uses the proxy, e.g.
   a rule "process names → Proxy" for a few apps on a desktop (#2979). The core then also drops its
   catch-all block-QUIC reject (a proxy rule keeps its own), and keeps the remote DNS as the DNS
   default. `block` refuses what no rule matches (#3079): the core adds a last route rule with no
   condition that rejects at once, and `route.final` stays the proxy, for the core's own requests.
   Where the engine runs in another process than the app (all but Android), the app's downloads would be
   refused too: they go by the app's own port (`app-proxy-port`, `appProxyProvider`), which the core lets out.
   Names are still resolved. A profile cannot change it.
7. `network-bonding` (off by default, `ConfigOptions.combineNetworks`, "Combine internet connections" on the
   routing options page): the core spreads the TCP connections to the proxies over all the networks of
   the device (hiddify-sing-box `default_network_strategy: spread`); direct traffic and UDP proxies
   (Hysteria2, WARP, …) stay on the default network. A profile cannot change it, as it spends mobile
   data. On Android `CombinedNetworks` keeps mobile data up while Wi-Fi is on. The user can add its
   switch to the quick settings sheet ("Customize" there, key `combine` of
   `Preferences.quickSettingsItems`); it is not there by default.
8. `remote-dns-only` (off by default, `ConfigOptions.remoteDnsOnly`, "Use only your remote DNS" on the DNS
   page and the kill switch page, one setting): the core's remote DNS group has only the server of
   `remote-dns-address`. Without it the core adds fallbacks (the same host over TCP, UDP and TLS, a
   public resolver, three DoH servers) and stays on the one that answers, so a filtering DNS such as
   NextDNS over DoH can stop being used after one failure (#3058). With it, names do not resolve while
   that server does not answer. The direct DNS keeps its fallbacks. A profile cannot change it, and its own
   `remote-dns-address` is not applied while it is on.
9. `suggest-exit-time-zone` (off by default, `ConfigOptions.suggestExitTimeZone`, on the kill switch page;
   app only, the core has no such option): the leak test names the time zone of the exit when the
   device's differs, and runs again when the exit changes while its page is open. It works with the kill
   switch off too, and an imported options file never turns it on. The app never changes the time zone.
10. `tls-tricks` (the TLS tricks page): the fragment (`enable-fragment`, with `fragment-packets`: `tlshello` for the
   ClientHello alone, `sni` for its part up to the end of the server name, with the rest in one write and at most 150 ms of
   pauses together (`fragment-max-delay` in the core, which the app does not set), or `1-1` to `1-5` for the first packets of a connection, `fragment-size`, `fragment-sleep`)
   and the mixed-case SNI go on every proxy with TLS over TCP, with or without a transport. QUIC proxies and
   VLESS REALITY are left out, and a fragment in a proxy's own link wins. The SNI spoof is left out of a
   fragmented proxy. Its methods (`ConfigOptions.tlsSpoofMethods`): `wrong-*` need administrator/root rights and are for
   desktop systems only, `fake-ttl` needs none on Linux and Android, and `embed` (the fake is inside the real ClientHello)
   needs none and is the only one iOS can send. Android always sends `fake-ttl` and iOS always `embed`, whatever is stored. A subscription's `fragment` header always fragments the ClientHello alone.

## Routing rules

A rule whose outbound is the proxy can say which proxies it uses (`ProxyFilterEditor`, sent as the
rule's `proxy_filter`, one regular expression that `ProxyFilter` writes and reads back). "Name contains"
and "Name is" take any number of texts, each a chip: a tap puts it back in the field to edit, and a
text still in the field counts too. They are written as alternatives (`de\.1|fr`, `^DE 1$|^FR$`), and
an expression of that form opens as chips; any other opens as "Regex". The proxies page names the
rule's group by the texts (`ProxyFilter.shortName`), as the core names it by the expression.

"Choose proxies" (`RuleProxiesDialog`, opened by `DialogNotifier.showRuleProxies`) ticks names from
`ruleProxiesProvider`: the proxies of the active profile's config or, when the app cannot read it (an
encrypted profile), those of the running core. Proxies that share a name are one entry, as the core
matches the text before the first `§` without regard to case. The rules serve every profile, so a text
can match nothing in the active one: its chip has a warning, and when none matches the core uses the
main proxy, and the editor says so.

`strict-proxy-filter` (off by default, `ConfigOptions.strictProxyFilter`, "Block rules without a matching proxy" on the
routing page) blocks such a rule instead, also behind extra security, where no filter applies. A subscription cannot set it.

A rule with a proxy filter can have a DNS server of its own (`RuleDnsField`, sent as `proxy_dns`): it alone looks up the
rule's domains, through the rule's proxies, and the rule is blocked when there are none, whatever the switch says. The
core refuses to start when it cannot hold: an address without an IP, no filter, no domain, any other condition,
or Fake DNS. So the user never meets that refusal without its reason, `ruleDnsProblem` (`model/rule_dns.dart`) judges a rule as the core does:

- the editor shows the reason under the field and does not save the rule;
- the rule list shows it under a rule that came in another way (an import), and does not turn the rule on;
- the DNS page does not turn Fake DNS on while an enabled rule has a DNS server, and names the rule;
- a connect or reload checks the options as they are sent, as a profile may turn Fake DNS on, and fails with
  `ConnectionFailure.ruleDns`, which names the rule and the reason.

A change of the core's `appRouteRules.proxyDNS` needs the same change here. A rule that does not go through the proxy
loses its DNS server when it is saved or read.

## Inbound page

`InboundOptionsPage` shows the TUN's own settings (strict route, auto redirect on Linux, excluded
ranges, TUN implementation, the local port in VPN mode) only in VPN and router mode. The excluded
ranges (`ConfigOptions.tunExcludeRanges`, key `tun-exclude-ranges`, `TunExcludedRangesTile`) are the
user's IPs and CIDR ranges the TUN leaves out of its routes, each turned on or off; a turned off one
is stored with `!` before it (`TunExcludedRange`). Tailscale's ranges are offered, off. The turned
on ones go to the core as `route-exclude-address`, which ignores them behind the kill switch and on
a Linux TUN without auto redirect.

In router mode the page also has the "Start at login" switch of the General page (`AutoStartTile`): a
device that serves a network has to come back by itself. At start the app connects again when it was
connected as it quit (`ConnectionNotifier.restoreConnectionOnStartup`). Login here is the desktop's: a
device nobody logs in to runs the core's command line as a service instead (hiddify-core
`docs/router-mode.md`). In an AppImage the login entry starts the AppImage file, not the program in its
temporary mount (`appImageExec`), and an old entry is rewritten once. An installed copy that another AppImage
started, such as an editor, inherits `APPIMAGE`: it counts only for a program inside its `APPDIR` (`runningAppImage`).

Under Apple's kill switch (`CoreInterface.killSwitchBySystem`: iOS, and macOS with a VPN profile) the
System and Mixed TUN implementations cannot run. `TunImplementationTile` then offers only the other
two and says why; a stored System or Mixed stays stored and comes back when the kill switch is off.
The core runs its default stack in their place (hiddify-core `fitAppleKillSwitch`), also for a start
from the widget or On-Demand.

## A change while connected

`ConfigOptionNotifier` listens to `singboxConfigOptions`. It acts only while the service runs, and
only when the new options differ from the previous ones and from what was last sent
(`ConnectionRepository.configOptionsSnapshot`).

A connection the app did not start (the iOS widget or Control Center, On-Demand, a VPN that outlived the
app) has no snapshot. The new options are then compared with the ones before the change, so only what the
user just changed decides between the two ways below. A setting changed while disconnected may not run yet
there, as on iOS such a start uses what the core was last sent. The reload sends all the options, so it is
applied then too; when it changes the TUN the core refuses the hot reload and is restarted.

Changes that come while one is applied (an options file sets many) are applied together after it, also when that one
failed; the failed one alone is not tried again. On Android
App-based routing is followed too: its switch, its mode and its list restart the core, which reads them as it opens the TUN.

- A change of `enable-tun`, `router-mode` or `network-bonding`: a full stop, wait for Disconnected (at most 15 s),
  and start again. The kill switch stays closed in between, unless the new mode has none.
- Anything else: `ConnectionNotifier.reconnect` → `HiddifyCoreService.reload`, a hot reload, with a
  restart when the core cannot hot-reload it. In the iOS VPN, which has 50 MB, that is also the case for
  another profile and for one of 128 KB or more, unless neither the profile nor the settings changed: a
  hot reload keeps the old and the new config in memory at once. A hot reload that builds the running config changes nothing. A macOS Network Extension is reloaded over its control port, and the new config is then
  saved in the VPN profile (`CoreInterfaceMacOS.reloadManaged`).
- While disconnected nothing happens; the next connect sends the current options.

## Adding a setting

1. **hiddify-core first.** The field exists in `HiddifyOptions` with its JSON key and a default in
   `DefaultHiddifyOptions()`, and the builder uses it. Without that, the app's value is ignored.
2. A `PreferencesNotifier.create<T, S>("the-key", default)` in `ConfigOptions`, with a validator
   when the value is typed by the user.
3. The same key in the `ConfigOptions.preferences` map, so options import and reset know it; in
   `privatePreferencesKeys` too when it is a secret, so export leaves it out.
4. A field in `SingboxConfigOption` whose kebab-case name is the core's key, and its value in
   `_singboxConfigOptions`.
5. A tile on the right page under `lib/features/settings/overview/sections/`, with its title and
   hint in `assets/translations/en.i18n.json`.
6. If profiles may set it, add the key to `ProfileParser.allowedOverrideConfigs`.
7. `make gen translate`, and a test in `test/features/settings/`.

## Pitfalls

- Two changes within 100 ms: the second is dropped, not delayed. The next change or connect sends it.
- Native code also reads some preference keys: on Android, `service-mode`, `kill-switch`,
  `kill-switch-allow-lan`, `kill-switch-hold`, `per_app_proxy_*`, `started_by_user`,
  `network-bonding`, `disable_memory_limit`, `dynamic_notification` and others (`constant/SettingsKey.kt`); on iOS,
  `kill-switch`, `kill-switch-allow-lan` and
  `kill-switch-apple-push` (`VPNManager.swift`). Renaming such a key breaks the
  native side.
- An options file is `SingboxConfigOption.toJson()` of the user's own options (`ownSingboxConfigOptions`,
  before the kill switch changes any), plus every key of the `preferences` map the core has no field for
  (`service-mode`, `github-proxy`, …). Import walks the `preferences` map, then takes the routing rules
  (`RulesNotifier.importOptions`). The routing policy is checked before anything is saved: a file whose
  `route-rule`, `default-outbound`, `strict-proxy-filter` or `enable-fake-dns` has the wrong type or can not be
  read is refused whole, so old rules never run with a new policy. Any other bad value skips its setting alone.
  A core option missing from `preferences` does not come back: the kill switch's on purpose. Profiles, the app
  lists and the general settings (`Preferences`) are not in the file.
- Per-app proxy on Android does not go through the core: `VPNService` reads its preference lists.
- An exported value is what the core gets, not always what is stored: a list kept as JSON text
  (`mapFrom: decodeStringList, mapTo: jsonEncode`) is a list there, `block-quic` a boolean.
  `PreferencesNotifier.importValue` takes both. A plain `List<String>` preference is stored joined by
  `;`, which an SSID may contain.
- In the desktop VPN modes the privileged service opens the LAN sharing port, and only with a proxy secret
  set (hiddify-core `adminbg.SharedPorts`): without one `LanSharingPreferenceWidget` says so. The ports with no
  password (tproxy, redirect, direct) never reach the network there. On Windows the service keeps an inbound
  firewall rule, "Hiddify LAN sharing", for the shared ports (and one for UDP) while it shares. On Linux the kill switch's firewall
  stops the answers to the devices unless it allows the local network; the tile says so.
- The LAN sharing guard (allowed devices, trusted Wi-Fi networks) is checked by the core for each
  connection on the shared ports: a change of network needs no reconnect. The Wi-Fi network is
  known on Windows and Linux only, so the setting shows there only ([desktop control](desktop-control.md)).

## A chain per subscription

A profile can have its own chain, over the settings' one (`ConfigOptions.chainStatus`):

- what the user chose in its details (`ProfileChainSection`, saved as `UserOverride.chain`): off, extra
  security or the unblocker;
- while they chose nothing, the extra security mode it asks for (`ProfileParser.askedExtraSecurity`: the
  `extra-security` header, or the mode a free profile was added with). A subscription can not ask for the
  unblocker or for off.

`ProfileParser.profileOverride` sends it to the core as `chain-status`. A chain the user chose takes its mode
(WARP, Psiphon, a profile) and that mode's options from the settings, unless the user also picked a profile for
its hop there (`OwnHopProfileTile`, saved as `UserOverride.chainProfileId`). That one is sent as `mode: profile` and
`profile.id` of the chain that is on, over the settings' hop, so two profiles can go through two different ones. It
stays saved while the chain is off. Choosing WARP or Psiphon in the quick settings drops it, and deleting the
picked profile puts the settings' hop back (`ProfilesNotifier`). While the active profile has one, the chain page
shows and changes that one and `ChainProfileNotifier` gives it; neither writes it to the settings.

`activeChainProvider` is the chain the active profile runs with. Everything that shows or acts on the chain (the
quick settings, the chain page, the home card and its ping, the widgets) reads it, not `ConfigOptions.chainStatus`.
`ChainSwitch` changes the chain: in the profile when it has its own, and connects again once the new mode is saved too; otherwise in the settings.
The chain page says so when the active profile has its own. The terms of WARP and Psiphon are asked for as the
choice is made (`askChainTerms`), and again at connect while they are not agreed to.

## Data centers of the WARP scan

The unblocker's WARP scanner (`WarpHopOptions`) has two lists of Cloudflare data centers, by airport code: the only
ones to use (`colos`) and those to leave out (`excludeColos`). `parseColos` reads what the user typed. The app only
passes them; the scanner in hiddify-sing-box asks each range of WARP addresses which data center it leads to
(`hiddify/edgescan/h_colo.go`). They hold while the endpoint is `scan`. When every endpoint that answers is left out,
WARP still connects, with the endpoint Cloudflare assigned.

## Chain hop from another subscription

Extra Security and Unblocker offer a third mode, `ChainMode.profile` (chain options page, or one profile's
details), that takes the hop's proxies from another subscription. The setting keeps only the profile's id
(`extra-security.profile.id`, `unblocker.profile.id`). As the options are sent to the core,
`ConnectionRepositoryImpl.withChainProfileContent` adds that profile's stored config
(`configs/<id>.json`, the output of the core's `Parse`) as `profile.content`: the desktop service and
the macOS extension cannot read the app's folders. The kept snapshot (`configOptionsSnapshot`) has no
content, so settings comparisons are not affected. Beside it goes `profile.filter`, which of that profile's proxies the
hop runs: a filter of its own (see [proxies-and-stats.md](proxies-and-stats.md#filter)), set on the proxies page and in
the chain options (`HopFilterTile`).

The core (`chain_profile.go`) reads that config as it reads the main profile and patches its proxies
with the same settings. It builds a group from them: a lowest-delay "auto" balancer and a selector over
it and every proxy, as in the selectable mode. The proxies dial through the main selector (extra
security) or directly (unblocker). The proxies page shows this group in its group switcher, next to
the main group and the routing rules' groups (`isChainProfileGroupTag`). An encrypted hop profile
protects the run as an encrypted main profile does. A missing or empty profile fails the start; the
core never connects without the requested hop. A subscription's own `extra-security` header cannot
choose this mode (`ProfileParser.extraSecurityMode`). Updating the hop's subscription takes effect at
the next connect or settings change.

## Keep the same Psiphon exit IP

`ConfigOptions.psiphonKeepServer` (`psiphon-keep-server`, off by default) is one switch for every
Psiphon: the Extra Security or Unblocker hop, and the profile's own Psiphon. The chain options page
shows it (`PsiphonKeepServerTile`) in the Psiphon hop's options, or under the main profile while no
hop is Psiphon. The Psiphon tunnel core already remembers the server of its last tunnel and tries it
first, but with a 1 s head start; behind the main proxy another server usually wins, and the exit IP
changes. With the switch on, the core (`psiphon_keep_server.go`) gives each Psiphon outbound a 10 s
head start (hiddify-sing-box `server_affinity_grace_period`), unless the subscription set its own.
The exit IP then stays while that server answers; when it does not, a reconnect is up to 10 s slower.
Changing the Psiphon region drops the remembered server (the tunnel core's rule).
