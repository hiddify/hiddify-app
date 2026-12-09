# Hiddify's app list: the files the app downloads

hiddify/app-geo keeps one source file per app. Its build compiles them into one file per platform, all in the same
format, and those are the only files the app reads:

```
https://raw.githubusercontent.com/hiddify/app-geo/dist/windows.json
https://raw.githubusercontent.com/hiddify/app-geo/dist/macos.json
https://raw.githubusercontent.com/hiddify/app-geo/dist/linux.json
https://raw.githubusercontent.com/hiddify/app-geo/dist/ios.json
https://raw.githubusercontent.com/hiddify/app-geo/dist/tags.json     the tags, with what each means
https://raw.githubusercontent.com/hiddify/app-geo/dist/report.md     what the build left out, and why
```

The app also bundles the desktop files (`assets/app_list/<platform>.json`), used until a newer one is downloaded.
`tool/app_list/bundle.py` makes them from app-geo's source files, as a reference for app-geo's own build.

## File

```json
{
  "format": 1,
  "platform": "windows",
  "version": 202612041407,
  "apps": [
    {
      "id": "telegram",
      "name": "Telegram",
      "tags": ["messenger"],
      "icon": "<base64 PNG or SVG>",
      "processNames": ["Telegram.exe", "TelegramWidgetHelper.exe"]
    }
  ]
}
```

| Field | Meaning |
|---|---|
| `format` | The layout of this file. The app reads only formats it knows (1); a new layout gets a new number. |
| `platform` | `windows`, `macos`, `linux` or `ios`; the app refuses a file for another platform. |
| `version` | Higher is newer (the last change to the source files, `YYYYMMDDHHMM`). The app keeps the newer copy. |
| `apps` | The apps with something to route on this platform, sorted by `id`. |
| `id` | The source file name, lowercase, with every run of other characters as `-` (`Alibaba.ir.json` → `alibaba-ir`). Users' picks refer to it, so a source file is never renamed. |
| `name` | The name shown. |
| `tags` | Tags from `tags.json`; the app shows them in its own words. |
| `icon` | Base64 of a PNG or an SVG. Left out when there is none. |

Per platform, each app also has these lists. An empty list is left out, and an app with none of them is left out
of that platform's file (`report.md` names it).

| Platform | Fields |
|---|---|
| `windows` | `processNames`: program file names, helpers included. |
| `macos` | `processNames`; `bundleIds`, which tell whether the app is installed. |
| `linux` | `processNames`; `flatpakIds`; `snapNames`. |
| `ios` | `domains`, `domainSuffixes`, `domainKeywords`, `domainRegexes`, `ipCidrs`: sing-box's rule fields, as the app's rule sets hold them. |

Nothing else goes in: no `todo`, no sources, no other platforms' fields.

## Rules the app relies on

- An app is matched by its program names in any folder; folders differ between installs.
- Removing an app from the list is safe: a user who picked it keeps it as their own app.
- Renaming an app is safe: `name` changes, `id` stays.
