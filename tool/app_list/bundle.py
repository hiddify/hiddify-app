"""Compiles Hiddify's app list from app-geo's source files into one file per platform (see FORMAT.md).

    python -I -X utf8 tool/app_list/bundle.py <app-geo>/apps assets/app_list

Writes <out>/windows.json, macos.json, linux.json and android.json. It is the reference for app-geo's own build,
and refreshes the copies bundled with the app.
"""
import datetime
import json
import os
import sys

FIELDS = {
    'windows': ['processNames'],
    'macos': ['processNames', 'bundleIds'],
    'linux': ['processNames', 'flatpakIds', 'snapNames'],
    'android': ['packageNames'],
}


def main(src: str, out: str) -> None:
    sources = []
    newest = 0.0
    for file in sorted(os.listdir(src)):
        if not file.endswith('.json') or file.startswith('_'):
            continue
        path = os.path.join(src, file)
        newest = max(newest, os.path.getmtime(path))
        with open(path, encoding='utf-8') as f:
            sources.append((file[:-len('.json')], json.load(f)))
    version = int(datetime.datetime.fromtimestamp(newest, datetime.timezone.utc).strftime('%Y%m%d%H%M'))
    os.makedirs(out, exist_ok=True)
    for platform, fields in FIELDS.items():
        apps = []
        for app_id, app in sources:
            block = app.get(platform)
            if not isinstance(block, dict):
                continue
            apps.append({
                'id': app_id,
                'name': app['name'],
                'tags': app.get('tags', []),
                'icon': app.get('icon', ''),
                **{f: block.get(f, []) for f in fields},
            })
        target = os.path.join(out, platform + '.json')
        with open(target, 'w', encoding='utf-8', newline='\n') as f:
            json.dump({'format': 1, 'platform': platform, 'version': version, 'apps': apps}, f,
                      ensure_ascii=False, separators=(',', ':'))
        print(f'{platform}: {len(apps)} apps -> {target}')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
