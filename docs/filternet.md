# FilterNet report ("Analyse filternet")

A page that runs [FilterNet](https://github.com/v7lthronyx1/filternet), by Aiden Azad (V7lthronyx,
MIT license), from the device and without the VPN, and gives its report: one offline HTML page in
Persian and English that the user opens in a browser, saves as a PDF, or sends with a complaint.
It is reached from Settings → Advanced (`AdvancedPage`, route `advanced`,
`/settings/advanced`), route `filternet` (`/settings/advanced/filternet`). The page credits the
project and links to it.

What FilterNet measures: DNS on UDP and TCP 53, 5353 and HTTPS records (and whether answers are
injected), DNS over HTTPS and TLS, QUIC and DoQ and some alternative ports, TLS blocks by SNI and
HTTP 302 injection, Fastly stalls and cloud provider blackholes, and a speed test of domestic
against international servers (one and four streams, and upload). From these it gives a health
score and a verdict that tells a weak modem, antenna or Wi-Fi from filtering by the operator, and
suggests protocols that can get through.

## Files

| File | What it holds |
|---|---|
| `lib/features/settings/overview/sections/advanced_page.dart` | `AdvancedPage`: the advanced menu, with the FilterNet entry |
| `lib/features/filternet/widget/filternet_report_page.dart` | `FilternetReportPage`: what it does, the start and stop buttons, the progress, open, save and share, the credit |
| `lib/features/filternet/notifier/filternet_report_notifier.dart` | `FilternetReportNotifier` (one run, its state), `filternetReportRequestProvider` (region and language), `filternetReportSourceProvider`, `filternetReportDirProvider` |
| `lib/features/filternet/data/filternet_report_server.dart` | `FilternetReportServer`: loopback-only HTTP server used to open the HTML report in a browser on iOS |
| `lib/utils/uri_utils.dart`, `lib/features/log/overview/logs_modals.dart` | `UriUtils.tryOpenFile` ("Open the report"), `saveFileAs` ("Save") |
| `android/.../PlatformSettingsHandler.kt`, `android/app/src/main/res/xml/update_paths.xml` | `open_file`: the report in a browser through the FileProvider |
| `lib/hiddifycore/hiddify_core_service.dart` | `HiddifyCoreService.filternetReport`: the `FilternetReport` RPC on the front core |
| `hiddify-core/v2/hcore/filternet_report.go` | the RPC: runs `filternet.Run` and sends the progress, then the HTML |
| `assets/translations/*.i18n.json` | `pages.filternet`, `pages.settings.advanced` |

## How it works

1. The user taps "Analyse". It runs only while the connection is `Disconnected`: with the VPN on,
   the tests could go through it and would say nothing about the user's internet. Connecting in
   the middle, or leaving the page, cancels the stream, and the core stops the run.
2. The request has the region code of the routing settings (`ConfigOptions.region`, sent as it is: `ir`, `cn`, `ru`, `af`, `id`, `tr`, `br`; `other` is `global`) and the app's language (fa, else en). The core cleans the code and FilterNet takes the config of that region, or its global one, so a region added to FilterNet works without an app update.
3. `HiddifyCoreService.filternetReport` calls `FilternetReport` on `fgClient`, wrapped with
   `cancelOnUnsubscribe`. The core runs FilterNet with no proxy, the device's IP hidden
   (`RedactIP`) and a limit of 5 minutes. The region config is the current one from FilterNet's
   repository (GitHub, then jsDelivr, 5 s each, no proxy), kept a day in the core's
   `data/filternet`; a fresh cached one is used without asking, a stale one when the fetch fails,
   and FilterNet's built-in global servers when there is neither.
4. Each stage (`region`, `probes`, `speedtest`, `analyze`) comes as an event with its percent. The
   last event has `done` and the HTML: it comes over gRPC, not as a file path, because the front
   core is another process on desktop and macOS.
5. The app writes it to `filternet/` in its temporary folder as `filternet-report-<time>.html`.
   "Open the report" (`FilternetReportNotifier.openReport`) opens it directly in the browser on
   Windows, Linux and macOS (falling back to the share sheet on macOS if no browser opens); on
   Android the native `open_file` method (`UriUtils.tryOpenFile`) hands it to the app that views
   HTML through the FileProvider (authority `<package>.updates`, folder `filternet/` in
   `res/xml/update_paths.xml`), and shares it when no app takes it; on iOS a loopback-only
   `FilternetReportServer` (`127.0.0.1`) serves the HTML to an in-app browser (so the app stays in the foreground and the server alive) and falls back to
   the share sheet if launch fails. "Save" (`saveFileAs` with `saveOnPhone`) is the system's save
   dialog on desktop and on a phone (Android's "save to" picker, iOS Files), and a QR code on a
   TV. "Share" opens the system share sheet (`UriUtils.tryShareFile`).

## Rules and pitfalls

- It runs only when the user asks. A run is a few dozen connections and several megabytes of speed
  test downloads, and takes one or two minutes.
- The region configs come from FilterNet's repository, so its author can change the servers every
  device tests without a new Hiddify release. A filtered network often blocks GitHub and jsDelivr:
  then a cached copy is used, and with none, FilterNet's built-in global servers, which have no
  domestic server to compare with. The core embeds no region config.
- A run cut short (cancelled, or the 5 minute limit) sends no report: it would blame the network
  for the timeout.
- FilterNet finds the router on Linux, Windows and macOS, and asks it on TCP 80, 443 and 53, then with
  the system's `ping`. Phones do not tell an app the router: FilterNet then measures nothing there, but
  its page shows that tier as an issue, so the core marks it as not measured (`dropUnknownGateway` in
  `hiddify-core/v2/hcore/filternet_report.go`).
- The report folder's name is shared with `res/xml/update_paths.xml`: a report written anywhere
  else cannot be opened on Android (a test checks the two match).
- The report and its verdict are FilterNet's own, in Persian and English; the app shows only the
  progress. Stage names the app does not know show only the percent.
