# Backup & restore

Settings → **Backup & restore** saves every profile and the settings into one JSON file, restores
them on a new device or after a reinstall, and resets the settings to their defaults (#3093).
Before this, the settings menu could export the core options alone; profiles had to be re-added
by hand, link by link.

## The file

`BackupFile` (`lib/features/backup/model/backup_file.dart`) is the format, versioned
(`BackupFile.currentVersion`) and marked `"format": "hiddify-backup"`, so a reader can tell it
from any other JSON and refuse a version it does not understand. It holds:

- `createdAt` and `appVersion`: when it was made, and by which Hiddify, for the preview.
- `profiles`: remote profiles by subscription link, local profiles by their whole content, each
  with the user's own choices (`UserOverride` JSON), pinned, and whether it was active.
- `settings`: the core options in the same shape the settings export writes
  (`ConfigOptionNotifier.exportJson`), **with** their private values. The anonymous options
  export exists for sharing; a backup is for the user themselves, and restoring it must bring the
  LAN password and the WARP license back too.
- `preferences`: the app preferences in `BackupPreferences.keys`, raw stored values. The list is
  the user's choices (per-app routing lists, quick settings rows, profile sorting, …), never this
  install's state: crash bookkeeping, window geometry, consent timestamps and `started_by_user`
  stay behind, so a restore never resurrects them.

A backup is a secret: subscription links carry their token and local contents carry server
credentials. The page warns before writing, and the export asks for confirmation. Nothing is
encrypted; whoever has the file has the profiles.

## Creating one

`BackupService.buildBackup` (`lib/features/backup/data/backup_service.dart`) reads every profile
from `ProfileRepository.watchAll`, a local profile's content with `getRawConfig`, the options
through `exportJson(excludePrivate: false)`, and the allowlisted preferences from
`SharedPreferences`. `saveBackupFile` writes it through the file picker
(`hiddify-backup-YYYYMMDD-HHMM.json`), which writes the bytes itself on every platform.

## Restoring one

Reading never applies anything. `pickBackupFile` decodes and validates the whole file first
(`BackupFile.decode`): not JSON, not a backup, a newer format version, or an absurd size each
fail with their own message, and nothing has been touched. The page then shows a preview — when
the backup was made, by which version, how many profiles of each kind, how many are already
here, and whether settings come with it — and only a confirmation restores.

`BackupService.restore` applies settings and preferences first, then adds the profiles that are
not already here: a remote profile whose link exists and a local profile whose name exists are
skipped (`BackupService.duplicateCount` is the same count the preview shows), and a profile that
fails — an offline subscription, a config the core refuses — is counted while the rest still
restore. The result message reports added, skipped and failed. Existing profiles are never
deleted or overwritten, and the backup's active profile is activated only when nothing is active
yet, so restoring onto a working install never switches the user's profile under them.

A restored remote profile keeps the name it had: it is added with a `UserOverride` carrying that
name, instead of taking the subscription's title. The chain hop (`chainProfileId`) does not
travel, because it names a profile of the old install; the opening password does, because it
opens this subscription.

Unknown preference keys and wrong-typed values are ignored on restore, so a backup from another
version restores what this build understands.

## Resetting the settings

The same page resets the settings to their defaults, behind a confirmation: the core options
through `ConfigOptionNotifier.resetOption` (which also generates a fresh LAN sharing password,
as on a new install) and the allowlisted app preferences are removed. Profiles are not touched.

## Files

| File | Holds |
|---|---|
| `lib/features/backup/model/backup_file.dart` | the format, its validation, the preference allowlist |
| `lib/features/backup/data/backup_service.dart` | build, save, pick, preview counts, restore, reset |
| `lib/features/backup/overview/backup_page.dart` | the page and the restore preview dialog |
| `lib/core/router/go_router/routing_config_notifier.dart` | the `backup` route under Settings |
| `lib/features/settings/overview/settings_page.dart` | the Backup & restore row |

Tests mirror them under `test/features/backup/`: the codec round trip and every refusal, the
duplicate counting and preference allowlist, and the page in English and Persian.

## Rules and pitfalls

- Validate fully before mutating. A malformed file must change nothing; that is why decoding and
  the preview happen before `restore` is called.
- Never log a profile's link or content: both carry secrets. Failures log the error type alone.
- A new preference that should travel is added to `BackupPreferences.keys`; one that is this
  install's state is not. When in doubt, leave it out: restoring a stale state flag is worse
  than losing a choice.
- A format change bumps `BackupFile.currentVersion` and keeps reading the old one, or refuses it
  with the newer-version message. Silent half-reads are not an option.
