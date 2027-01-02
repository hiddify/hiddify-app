# Logs and diagnostics

The app has its own log (Dart `package:logging`) and receives the core's log over gRPC. Both go to
an in-memory ring that the logs page shows. Crashes of the app and of the core are kept as files and
offered as a report on the next start; a report is a diagnostics zip built by the core.

## Files

| File | What it holds |
|---|---|
| `lib/core/logger/logger_setup.dart` | the sinks: console, ring, file, Sentry |
| `lib/core/logger/ring/log_ring.dart` | `LogRing`, the in-memory buffer (`log-buffer-size`, 1000 lines by default) |
| `lib/core/logger/sinks/file_sink*.dart` | `<workingDir>/app.log` |
| `lib/core/logger/core_logger.dart` | the loggers the core's lines are written to |
| `lib/core/logger/crash/app_crash_store*.dart` | the app's own crashes, one file each in `<workingDir>/app_crashes/` |
| `lib/utils/custom_loggers.dart` | the `AppLogger`, `InfraLogger`, `PresLogger`, `CoreLogger` mixins (`loggy`) |
| `lib/hiddifycore/hiddify_core_service.dart` | `startListeningLogs`: the core's `LogListener` stream |
| `lib/features/log/overview/` | the logs page and `LogsOverviewNotifier` |
| `lib/features/log/data/log_path_resolver.dart` | `LogPathResolver`: where each log file is |
| `lib/features/log/data/lan_file_server.dart` | serves one log file to the local network, for a TV |
| `lib/features/crash_report/notifier/crash_report_notifier.dart` | `CrashReportNotifier.checkOnStart`: offers a report after a crash |
| `lib/features/crash_report/notifier/trace_session_notifier.dart` | a 10-minute trace session from "Report a problem" |
| `lib/features/crash_report/data/` | the diagnostics zip (`diagnostics_exporter.dart`), sending it (`diagnostics_sender.dart`, Sentry; `telegram_report_link.dart`) |

## The app's log

- Sinks: the console (DevTools, INFO and up by default); the ring, which the logs page reads;
  `app.log` keeps SEVERE and up only, and never passes 1 MiB: it is cut to its newest 256 KiB. The app's own errors are written at once; the core's in the
  background, twice a second and up to 200 at a time, as without internet they come by the dozen each second and a file write
  each froze the UI on Windows; Sentry when analytics is on.
- A class logs through a mixin: `class X with AppLogger { … loggy.warning(…) }`.
- Uncaught errors are logged and written to `app_crashes/` (`recordAppCrash`).
- Android writes its own there too (`AppCrashRecorder.kt`): uncaught Kotlin exceptions, and how earlier
  runs ended (native crash, ANR, other exits). The exit reasons are read on a thread of their own at
  process start, never on the main thread (a tombstone or ANR trace can take seconds, and a cold start
  of the VPN service has a startForeground deadline); `checkOnStart` waits for them
  (`app_crashes_recorded` on `com.hiddify.app/platform`) before it lists the files.

- The logs page builds its list from the newest line up (`reverse`): never jump to the end of a list
  of rows of different heights, it lays out all of them. While the user reads older lines the list
  stands still (`LogsOverviewNotifier.setFollowing`); back at the newest line it goes on.

## The core's log

- `startListeningLogs(key, client)` subscribes to `LogListener` at the current log level and
  writes each line to the core logger at the matching level.
- The background listener is skipped when it would repeat the front one (the same channel, or
  Android, where both cores share the process).
- The level is fixed when the stream is opened. The listeners are opened again on setup, start,
  managed reload and client changes.
- The core also writes `data/box.log` in the working directory: each run its own, with the last three
  runs before it zipped next to it (`box-<UTC time>.zip`), all together under 10 MB. The core sets it
  (`setLog` in hiddify-core `v2/config/builder.go`), sing-box rotates
  (`hiddify-sing-box/docs/hiddify/features/log-rotation.en.md`). Each line begins with its local time. Its crashes are archived as
  `crash_reports/<time>/go.log`.

## Reports

1. `CrashReportNotifier.checkOnStart` merges the app's crashes with the core's
   (`ListCrashReports`) and offers each one once.
   The first start of a new version sets `Preferences.lastSeenCrashAt` to its own time, so what ended
   before it (such as the old version's run, when the app is updated while connected) is never offered.
   A run that ended without a stop, and that Android says the device ended (memory, a cleaner,
   battery saving, cleared from recent apps, a force stop), is no crash (`closedByDevice` in
   `crash_excerpt.dart`): nothing is shown on the next start, only its reason goes in the app log.
   With the kill switch on (`ConfigOptions.killSwitch`) the user counts on the VPN to stay on, so
   `ClosedByDeviceDialog` says the device closed the app and how to help keep it on (recent apps,
   battery optimization, autostart), with the report behind "Send a report". Its "Don't show again"
   (`Preferences.hideClosedByDevice`) hides only this kind of ending; a crash is still offered.
   Some phones force-stop an app swiped away from recent apps. Android does not start the VPN
   service again after a force stop, so the app cannot prevent it.
   A run Android ended to update the app (the same version installed again too), or because a permission
   was changed, the app was disabled or the Android user was stopped, is not offered at all
   (`endedOnPurpose`).
   iOS ends the VPN over its memory limit without a word. The core tells it by the last numbers it wrote
   (`endedForMemory` in `v2/hcore/heartbeat.go`), and the dialog says that iOS closed the VPN and asks for a report.
   The app finds such an end also when the VPN did not start again (`archiveDeadRun`): the list then takes up to
   15 seconds, in which a VPN that runs writes its next heartbeat.
   Windows ends a process without a window, as the proxy engine is, unasked when the session ends. The engine
   has a hidden window to be told (`WatchSessionEnd` in `v2/hcore/hprocess`) and stops the connection first, so a
   shutdown or sign-out is not offered as a crash.
2. The report is built by the core's `ExportDiagnostics` (crash reports, logs, the sanitized config;
   the sensitive part encrypted, see [diagnostics-encryption.md](diagnostics-encryption.md)) plus
   the app's own part (`app_diagnostics.dart`).
   `coreState` in `metadata.json` is of the core that writes the report; on iOS and desktop the tunnel may run in
   another one (in the VPN extension or the background service), whose state is `core.state`. `STOPPED` in the
   first is normal then.
   Of each core log, the earlier runs' among them, it holds the last 2 MB (of a crash log the first),
   and the core keeps the whole zip under 10 MB by taking less of each file when it must.
3. It is sent to Sentry, or by the user (`crash_report_dialog.dart`). For Telegram the bot is opened first, as it
   takes a file only once it was started; a phone then sends the file from its share sheet or downloads it, a
   desktop saves it to attach by hand. Email and GitHub save the file first. A save that fails
   says why under "Could not save the file" (`saveFailureReason`). The unencrypted copy is only saved,
   never shared.

A trace session sets the level to trace for 10 minutes. The core is also given `log-level-until` and
`log-level-after`, so it goes back by itself even when the app is closed.

## Rules

- Never log keys, passwords, full configs or profile links at INFO or above: logs are shared.
- A new preference that holds a secret or names a network, server or app of the user goes in
  `_hiddenPreference` (`app_diagnostics.dart`): the settings are in the unencrypted part of a report.
- Two more layers catch what that list misses: a setting whose value holds a secret (JSON with a field
  for one, a private key, 32 bytes or more in base64) is hidden whatever its name, and the scrubbing of
  every text file hides secrets also in JSON kept as a JSON string (`\"private-key\":\"…\"`). The
  scrubbing exists twice, in the core (`h_report_sanitize.go`) and in the app (`report_scrub.dart`):
  change both, and their tests.
- A failure the user sees is logged at warning or error with its cause, so a report explains it.
- The system a report names (the log header, `metadata.json`, the GitHub issue form, the Telegram
  link) comes from `currentOsVersion` in `lib/utils/os_version.dart`, never from
  `Platform.operatingSystemVersion` directly: Windows 11 still calls itself "Windows 10" there, and
  only its build (22000 and up) tells.
