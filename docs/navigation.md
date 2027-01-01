# Navigation and layout

One go_router serves a phone layout (a bottom bar) and a wider one (a side menu), and swaps between
them while the app runs: a rotated phone, a resized window, a foldable. What is open stays open.

## Files

| File | What it holds |
|---|---|
| `lib/core/router/go_router/helper/active_breakpoint_notifier.dart` | `Breakpoint` (phone under 600 px wide, or an unfolded foldable), `ActiveBreakpointNotifier`, set by `App` after the frame, `isMobileBreakpoint` |
| `lib/core/router/go_router/routing_config_notifier.dart` | `RoutingConfigNotifier`: the routes, the redirects (deep links, intro), `loadingConfig` |
| `lib/core/router/go_router/go_router_notifier.dart` | `GoRouterNotifer`: the router, `rootNavKey`, `routeErrorBuilder` |
| `lib/core/router/adaptive_layout/my_adaptive_layout.dart` | `MyAdaptiveLayout`: the shell with the bottom bar or the side menu, the back button |
| `lib/core/router/dialog/`, `lib/core/router/bottom_sheets/` | `DialogNotifier`, `BottomSheetsNotifier`: both open over the shell, on `rootNavKey` |

## How it works

- Until the width is known, and on a wide window whether there is a profile, the routes are
  `loadingConfig`, a blank page under the native splash. It never comes back after the real routes.
- `RoutingConfigNotifier` makes the routes again when `isMobileBreakpoint` changes or, on a wide
  window, `hasAnyProfile` or the connection sharing switch does. The branches of the shell:

  | Phone | Wider |
  |---|---|
  | Home, Settings | Home, Profiles (with a profile), Connections, Internal panel (while it is on), Settings, Logs, About |

- Some pages are at another location in each layout:

  | Phone | Wider |
  |---|---|
  | `/home/connections` | `/connections` |
  | `/home/profile-details/:id` | `/profiles/profile-details/:id` |
  | `/settings/logs`, `/settings/about` | `/logs`, `/about` |
  | `/home` (the profiles are a bottom sheet) | `/profiles` |
  | `/settings/advanced/panel` | `/panel` while the panel is on |

  `_movedTo` redirects each location of the other layout to its place in this one, so the current
  page stays open when the layout changes. Use `goNamed` to open these pages.

## Rules and pitfalls

- A dialog, a bottom sheet or a page pushed on `rootNavKey` belongs to the page under it, the shell,
  and is closed with it. go_router tells shells apart by their key, so the shell and its branches keep
  theirs (`_shellKey`, `_branchKeys`) when the routes are made again. A new branch needs its name in
  `branchesScope` and a key from `_branchKeys`.
- A location that exists in one layout only shows the error page instead of the shell, which closes
  every dialog: a page added to one layout only needs a `_movedTo` in the other.
- A sheet opened on a phone may still be open on a wide window: ask `ModalRoute.of(context)` whether a
  widget is in a sheet, not `Breakpoint`.
- SnackBars show above every route (`SnackBarHost`), so above an open menu too: `AdaptiveMenu` closes the
  one on screen when it opens.
- `onExit` of a route also runs when the routes are made again; the rule page's compares the config to
  see whether the page is really left.
- `test/core/router/layout_change_test.dart` checks all of this with the real routes.
