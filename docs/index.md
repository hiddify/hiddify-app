# hiddify-app docs

One page per feature: what it does, how it works step by step, the files that hold it, and its
rules and pitfalls. The rules for a change are in [AGENTS.md](../AGENTS.md). Code is cited by path
and name; when a page and the code disagree, the code is right and the page needs fixing.

## Features

- [Core link](core-link.md): how the app talks to hiddify-core (gRPC, ports, setup, streams).
- [Connection](connection.md): connect, disconnect, the status, reconnect and restore at startup.
- [Profiles](profiles.md): adding, downloading, parsing and updating profiles and subscriptions.
- [Profile power tools](profile-tools.md): search, filters, health sorting and badges, multi-selection with bulk actions, duplicate cleanup.
- [Settings](settings.md): from a preference to the core's options, and how a change reaches a
  running core; how to add a setting.
- [Proxies and stats](proxies-and-stats.md): the server list, selection, ping and speed tests,
  traffic stats.
- [Connections and route test](connections.md): the live connection list, closing a connection,
  program names, and where a site would go without opening it.
- [Logs and diagnostics](logs-and-diagnostics.md): app and core logs, crash reports, the
  diagnostics file.
- [Network check](network-check.md): what the network lets through without the VPN, and the kind
  of proxy that can get out.
- [FilterNet report](filternet.md): Settings → Advanced → "Analyse filternet", a full report on the
  network and its filtering, made by FilterNet.
- [Navigation and layout](navigation.md): the routes, the phone and the wide layout, and what stays open
  when a phone is rotated or a window resized.
- [Platforms](platforms.md): Android, iOS, macOS, Windows and Linux: processes, VPN services,
  native channels.
- [Desktop control](desktop-control.md): the tray menu, `HiddifyCli app`, the terminal proxy
  command, and the recovery after sleep.
- [Global hotkeys](hotkeys.md): keyboard shortcuts to connect or disconnect and to switch the
  service mode from any app (Windows, macOS, Linux on X11).

## Other pages

- [Database](../lib/core/db/README.md): the drift schema and its migrations.
- [Diagnostics encryption](diagnostics-encryption.md)
- [Windows code signing](windows-code-signing.md)
- [Microsoft Store](microsoft-store.md)

## In hiddify-core

- [gRPC API](../hiddify-core/docs/hiddifyrpc.md): every RPC the app calls.
- [Router mode](../hiddify-core/docs/router-mode.md)
- [Config encryption](../hiddify-core/docs/config-encryption.md), [Encodify](../hiddify-core/docs/encodify.md)
- [hiddify-sing-box features](../hiddify-core/hiddify-sing-box/docs/hiddify/index.md) and
  [what the app must know about them](../hiddify-core/hiddify-sing-box/docs/hiddify/app_considerations.md)
