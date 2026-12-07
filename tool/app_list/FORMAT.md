# Hiddify's app list: the file the app downloads

hiddify/app-geo keeps one source file per app, which is easy to maintain. Its build compiles them into one clean
file per platform, and that is the only thing the app reads:

```
https://raw.githubusercontent.com/hiddify/app-geo/main/dist/windows.json
https://raw.githubusercontent.com/hiddify/app-geo/main/dist/macos.json
https://raw.githubusercontent.com/hiddify/app-geo/main/dist/linux.json
https://raw.githubusercontent.com/hiddify/app-geo/main/dist/android.json
```

The app also bundles the same files (`assets/app_list/<platform>.json`), used until a newer one is downloaded.
`tool/app_list/bundle.py` makes them from app-geo's source files, as a reference for app-geo's own build.

## File

```json
{
  "format": 1,
  "platform": "windows",
  "version": 202612041407,
  "apps": [
    {
      "id": "Telegram",
      "name": "Telegram",
      "tags": ["messenger"],
      "icon": "<base64 SVG or PNG>",
      "processNames": ["Telegram.exe", "TelegramWidgetHelper.exe"]
    }
  ]
}
```

| Field | Meaning |
|---|---|
| `format` | The layout of this file. The app reads only formats it knows (1); a new layout gets a new number, so older apps keep the copy they have. |
| `platform` | `windows`, `macos`, `linux` or `android`; the app refuses a file for another platform. |
| `version` | Higher is newer (the newest source file's change time as `YYYYMMDDHHMM`). The app keeps the newer of its bundled and downloaded copies. |
| `apps` | Only the apps that are on this platform, sorted by `id`. |
| `id` | The app's source file name in app-geo without `.json`. It never changes, even when `name` does: users' picks refer to it. Unique in the file. |
| `name` | The name shown. |
| `tags` | Tag ids from app-geo's `_tags.json`; the app shows them in its own words. |
| `icon` | Base64 of an SVG or a PNG; `""` when there is none. |

Per platform, each app also has (lists, possibly empty, never left out):

| Platform | Fields |
|---|---|
| `windows` | `processNames`: program file names, helpers included. |
| `macos` | `processNames`; `bundleIds`, which tell whether the app is installed. |
| `linux` | `processNames`; `flatpakIds`; `snapNames`. |
| `android` | `packageNames`. |

Nothing else goes in: no `todo`, no sources, no other platforms' blocks.

## Rules the app relies on

- An app is matched by its program names in any folder; folders differ between installs.
- Removing an app from the list is safe: a user who picked it keeps it as their own app.
- Renaming an app is safe as long as its `id` stays.
