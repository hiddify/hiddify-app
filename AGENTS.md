# Rules for AI agents and contributors

This repository is **hiddify-app**: the Flutter client of Hiddify for Android, iOS, macOS, Windows
and Linux. It keeps the user's profiles and settings, drives the core, and shows what the core
reports. It does not build sing-box configs, parse proxy links or route traffic: that is
[hiddify-core](hiddify-core/) (a git submodule here), which wraps the sing-box fork
[hiddify-sing-box](hiddify-core/hiddify-sing-box/). These rules hold for every change, by a person
or an AI agent. A change in a submodule follows that repository's own `AGENTS.md`.

Read [docs/index.md](docs/index.md) before you change a feature: it has one page per feature,
saying how it works and which files hold it.

## 1. Know the layers, and put the change in the right one

| Layer | Where | Job |
|---|---|---|
| UI | `lib/features/<feature>/` (pages, `widget/`, `overview/`), `lib/core/router/` | pages, dialogs, routes |
| State | Riverpod notifiers and providers, `lib/features/<feature>/notifier/` | what the UI shows, what a tap does |
| Data | `lib/features/<feature>/data/` (repositories), `lib/core/db/` (drift), `lib/core/preferences/` | profiles, settings, files |
| Core link | `lib/hiddifycore/` (`HiddifyCoreService`, `core_interface/*`) | every gRPC call, start and stop, status, streams |
| Shared models | `lib/singbox/model/` | `SingboxConfigOption` (the options JSON), `CoreStatus` |
| Native | `android/`, `ios/`, `macos/`, `windows/`, `linux/` | VPN services, tunnels, channels, tray, packaging |
| Core | `hiddify-core/` (Go, submodule) | parses profiles, builds and runs the config, serves the gRPC API |

| You need | Put it in |
|---|---|
| a protocol, transport, DNS, routing or connection behaviour | hiddify-sing-box, then hiddify-core; the app only passes the option |
| a setting the user can change | first a field of `HiddifyOptions` in hiddify-core, then the app ([docs/settings.md](docs/settings.md)) |
| reading a link or a subscription body | hiddify-core (`Parse`); the app only downloads and keeps profiles ([docs/profiles.md](docs/profiles.md)) |
| something the app asks the core | an RPC in `hiddify-core/v2/hcore/*.proto`, regenerated with `make protos`, called from `HiddifyCoreService` |
| a page or a widget | `lib/features/<feature>/`, and its route in `lib/core/router/` |
| a text the user reads | `assets/translations/en.i18n.json`, then `make translate` |
| a platform difference | that platform's `CoreInterface` in `lib/hiddifycore/core_interface/`, or native code ([docs/platforms.md](docs/platforms.md)) |
| a local table or column | `lib/core/db/db.dart`, with a migration ([lib/core/db/README.md](lib/core/db/README.md)) |

## 2. Rules

- **Never hide a hiddify-core or hiddify-sing-box bug in the app** (details under "Before opening" below).
- The core answers `Start`, `Restart` and `HotReload` at once; the outcome comes only on the status
  stream. Wait for it with the existing helpers (`_startAndWait`, `startAndConfirm`); never read the
  reply as the outcome ([docs/core-link.md](docs/core-link.md)).
- Every gRPC stream is wrapped with `cancelOnUnsubscribe` (`lib/hiddifycore/grpc_stream_cancel.dart`).
  A stream consumer watches `coreRestartSignalProvider` and `serviceRunningProvider` and subscribes
  again when the stream ends: gRPC clients are replaced on resume and on every service attach.
- Preference keys, channel names, status strings, `CoreAlert` names and ports are shared with native
  code (Kotlin, Swift) and the core. Rename none of them without changing every side.
- Generated code is not committed, except the protobuf stubs (`lib/hiddifycore/generated/`), the
  ffigen bindings (`lib/gen/hiddify_core_generated_bindings.dart`) and the drift schemas. Never
  edit a generated file by hand.
- A text the user reads is a translation key in `en.i18n.json`, never a literal in a widget.
- A change to a feature updates its page in `docs/` in the same commit. A wrong page is worse than none.

## 3. Build

- Submodules: `git submodule update --init --recursive`.
- A fresh checkout does not compile until the code is generated: `make common-prepare`
  (`flutter pub get`, `dart run slang`, `dart run build_runner build`), or `make <platform>-prepare`,
  which also downloads the core libraries for that platform.
- `make build-<platform>-libs` builds the core from the submodule instead of downloading it.
- After a `.proto` change in hiddify-core: `make protos` (Go, Kotlin and Dart stubs).
- Release builds: `make <platform>-<target>-release`.

## 4. Test

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

- Tests are in `test/`, mirroring `lib/`, with hand-written fakes. CI runs the two commands above.
- A bug fix comes with a test that fails without the fix and passes with it, where the code can be
  tested in Dart. Native code and the UI are verified on Android and on one desktop platform.
- A database schema change runs `flutter test test/drift/db/migration_test.dart`.

## 5. Document

- `docs/<feature>.md` is the page of a feature: what it does, how it works step by step, its files,
  its rules and pitfalls. Every page is listed in [docs/index.md](docs/index.md).
- Cite code by path and name (`ConnectionNotifier.toggleConnection`), not by line number, so a page
  stays true while the file changes.

## 6. Pull requests

PRs go to `hiddify/hiddify-app`, base `main`, from a branch pushed to the fork 
Never open a PR inside the fork.

### Before opening
- One feature or fix per PR. Split unrelated changes into separate branches first.
- Branch from the latest `upstream/main` and rebase right before pushing:
  `git fetch upstream && git rebase upstream/main`.
  `git log --oneline upstream/main..HEAD` must list only this change's commits.
- Commits follow Conventional Commits: `type(scope): summary`, e.g. `fix(core): …`, `feat(settings): …`.
- **Never hide a hiddify-core or hiddify-sing-box bug in the app.** No retries, delays, extra `if`s,
  swallowed errors, state guessing, or other workarounds that make a core failure invisible. If the root
  cause is in the core, say so in the PR (with logs and steps to reproduce), fix it in that repo or open an
  issue there, and link it. The app may only add handling that is correct regardless of the bug (e.g. showing
  the error clearly), never logic that papers over it.
- Never commit generated files (`*.g.dart`, `*.freezed.dart`, generated translations), core libs, the
  `hiddify-core` submodule pointer, build output, recorded videos, keys, or real profile links, IPs or tokens.
- Verified on Android and on a desktop platform. For UI changes, record before/after videos (see below).

### Short description (the PR title)
- Conventional Commit style, under 70 characters, imperative, saying what the user gets:
  `fix(home): keep the connect button disabled until the core has stopped`.
- Scope is the area touched: `home`, `settings`, `profile`, `proxy`, `core`, `android`, `linux`, `windows`,
  `macos`, `ios`, `build`, `ci`, …

### Full description (the PR body)
Keep it short and complete. Write nothing the reviewer doesn't need.

```markdown
## Problem
<1–3 sentences on what was wrong or missing, as the user sees it. For bugs, the root cause in one line.>

## Change
- <one bullet per logical change, naming the main file(s)>

## Videos (before | after)
| | English | فارسی |
|---|---|---|
| Mobile light | ![](<m-light-en.webp>) | ![](<m-light-fa.webp>) |
| Mobile dark | ![](<m-dark-en.webp>) | ![](<m-dark-fa.webp>) |
| Desktop light | ![](<d-light-en.webp>) | ![](<d-light-fa.webp>) |
| Desktop dark | ![](<d-dark-en.webp>) | ![](<d-dark-fa.webp>) |

## Tested
- <what was verified, on which platform (Android emulator/device, Linux, Windows, macOS, iOS)>

## Review
- **Confidence:** High (>90%) | Needs review — <one line why>
- **Complexity:** Simple | Complex — <one line why>
```

- Leave out **Videos** for changes with no UI effect. For UI changes the section is required, with all
  8 views: mobile and desktop × light and dark × English and Persian. Each animated webp shows before | after
  side by side, both starting at the same moment, with the shorter one holding its last frame.
- Store the videos on the orphan branch e.g., `screenshots` of the repo you push to (created once with
  `git switch --orphan screenshots`), one folder per PR branch, and link their raw URLs in the table:
  ```bash
  wt=$(mktemp -d)
  git fetch origin screenshots 2>/dev/null
  git worktree add $wt origin/screenshots 2>/dev/null || { git worktree add --detach $wt && git -C $wt switch --orphan screenshots; }
  mkdir -p $wt/<branch-slug> && cp <video dir>/*.webp $wt/<branch-slug>/
  git -C $wt add <branch-slug> && git -C $wt commit -m "videos: <branch-slug>" && git -C $wt push origin HEAD:screenshots
  git worktree remove $wt
  # https://raw.githubusercontent.com/<owner>/hiddify-app/screenshots/<branch-slug>/<view>.webp
  ```
- **Confidence High** only when the root cause is understood, the change is local, it was verified on
  several platforms, and there is no data or migration risk. Otherwise **Needs review**, saying what to look at.
- **Complexity Simple**: small, one area, no native code, migration, or API change. **Complex**: several areas,
  native code, connection/core logic, DB migrations, or security-relevant code.
- If the change spans repos (e.g. hiddify-core), link the related PR.

### Opening
```bash
git push -u origin <branch>
gh pr create --repo hiddify/hiddify-app --base main --head <repo>:<branch> \
  --title "<short description>" --body-file <body.md>
```
