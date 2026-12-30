# Profile power tools

The profiles page can search, filter, sort by subscription health, select
many profiles at once and act on them together, and find duplicates. This
page is the map; [profiles.md](profiles.md) covers adding and updating.

## Files

| File | What it holds |
|---|---|
| `lib/features/profile/tools/profile_tools.dart` | The pure logic: `ProfileListFilter`, `profileHealth`, `filterProfiles`, `sortProfiles`, `findDuplicateProfiles`, `ProfileSelection`, `exportProfileLinks`, `BulkResult` |
| `lib/features/profile/tools/profile_tools_notifier.dart` | Riverpod state: `profileListQueryProvider` (search + filter), `profileSelectionProvider` (multi-selection), `bulkProgressProvider`, `bulkProfilesProvider` (the bulk actions) |
| `lib/features/profile/tools/profile_tools_widgets.dart` | `ProfileListToolsBar` (search + chips), `ProfileSelectionBar`, `BulkDeleteDialog`, `BulkUpdateProgressDialog`, `ProfileHealthBadge`, `DuplicateProfilesDialog`, `ProfileListEmpty` |
| `lib/features/profile/overview/profiles_page.dart` | Wires it together; the profiles sheet (`profiles_modal.dart`) keeps the plain list |
| `lib/features/profile/model/profile_sort_enum.dart` | `ProfilesSort`: name, last update, expiry, traffic used, traffic left, manual |

## Search and filter

- Search matches every word of the query, in any order and case, against the
  profile name and, for subscriptions, its link (`profileMatchesQuery`).
  The search text is not persisted: returning to a silently narrowed list
  reads as profiles having vanished.
- One quick filter at a time: all, subscriptions, files, pinned, expired,
  low traffic, expiring soon. The chips carry counts from the unfiltered
  list. The chosen filter is persisted (`Preferences.profilesFilter`).
- While search or filter narrows the list, drag-to-reorder is off: the
  reorder indices count the whole list, and moving a profile inside a
  filtered view would land it somewhere the user cannot see.

## Sorting

Name, last-update and manual orders come from the database
(`ProfileDao.watchAll`). Expiry, traffic used and traffic left are applied
in Dart by `sortProfiles`, where the subscription info is already parsed;
the database order is only the tie-break. In every order the active profile
stands first and pinned ones after it. A profile with no value for the sort
(a file has no expiry, an unlimited subscription has no traffic left)
stands last in either direction. There is no ping order: the app keeps no
per-profile ping to sort by.

## Health badges

`profileHealth` reads the subscription info alone: expired, traffic
exhausted, expiring within three days, or at most a tenth of the traffic
left. Unlimited traffic and no expiry are the parser's sentinels and never
count against a profile. The badge shows on list rows, not on the home
card.

## Multi-selection and bulk actions

Long-press a profile, or the checkbox button in the app bar, to enter
selection mode. Select all and invert act on the profiles on screen (after
search and filter); select-all keeps selections hidden by the filter,
invert does not. The selection is pruned when profiles are deleted
elsewhere, so the count never points at ghosts.

Bulk actions, each ending in one summary toast that names the failures:

- **Update**: remote profiles one after another through
  `UpdateProfileNotifier.updateProfile(isBulk: true)`, with progress.
  Local profiles are skipped; a failure does not stop the rest.
- **Pin / unpin**: through `ProfileRepository.setPinned`.
- **Copy links**: subscription links to the clipboard, one per line;
  profiles without a link are counted in the toast. Links are never logged.
- **Delete**: confirms with the names first and **skips the active
  profile**, saying so. A bulk sweep must never disconnect the VPN; the
  single-profile delete still can, deliberately.

## Duplicates

The copy button in the app bar scans for duplicates: subscriptions by link
identity (scheme and host without case, fragment ignored, path and query
case kept because they carry the token), local profiles by the SHA-256 of
their stored config. Each group keeps the active profile when one is
active, else the most recently updated; the dialog lists keep/remove per
profile before anything is deleted.

## Rules and pitfalls

- Every text is a translation key under `pages.profiles.tools` (and
  `dialogs.sortProfiles` for the new orders); all 31 locales carry the keys,
  Persian is fully translated, the rest carry English until translated.
- Bulk update is sequential on purpose: parallel downloads against filtered
  networks stampede each other and the core's fetch fallbacks.
- The profiles sheet on phones shows the full list unfiltered; the tools
  live on the profiles page.
