"""Compiles Hiddify's app list from app-geo's source files into one file per platform (see FORMAT.md).

    python -I -X utf8 tool/app_list/bundle.py apps dist [build/rule-sets.json]

Writes <out>/windows.json, macos.json and linux.json, ios.json when the rule-set compiler's output is given
(tool/rulesets), tags.json (the tag list) and report.md. It is the reference for app-geo's own build, and refreshes
the copies bundled with the app.
"""
import datetime
import json
import os
import re
import sys

FIELDS = {
    'windows': ['processNames'],
    'macos': ['processNames', 'bundleIds'],
    'linux': ['processNames', 'flatpakIds', 'snapNames'],
    'ios': ['domains', 'domainSuffixes', 'domainKeywords', 'domainRegexes', 'ipCidrs'],
}


def app_id(file_name: str) -> str:
    """`Alibaba.ir.json` -> `alibaba-ir`: short, and the same as long as the source file keeps its name."""
    return re.sub(r'[^a-z0-9]+', '-', file_name[:-len('.json')].lower()).strip('-')


def dumps(value, indent: str = '') -> str:
    """JSON with one field per line; a list or object of plain values stays on one line when that line is short."""
    inner = indent + '  '
    flat = json.dumps(value, ensure_ascii=False, separators=(', ', ': '))
    plain = isinstance(value, (dict, list)) and all(
        not isinstance(v, (dict, list)) or (isinstance(v, list) and all(not isinstance(x, (dict, list)) for x in v))
        for v in (value.values() if isinstance(value, dict) else value))
    if plain and len(inner) + len(flat) <= 100:
        return flat
    if isinstance(value, dict):
        rows = [f'{inner}{json.dumps(k)}: {dumps(v, inner)}' for k, v in value.items()]
        return '{\n' + ',\n'.join(rows) + '\n' + indent + '}'
    if isinstance(value, list):
        return '[\n' + ',\n'.join(inner + dumps(v, inner) for v in value) + '\n' + indent + ']'
    return json.dumps(value, ensure_ascii=False)


def write(path: str, value) -> None:
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(dumps(value) + '\n')


def main(src: str, out: str, rules_path: str | None) -> None:
    sources = []
    newest = 0.0
    for file in sorted(os.listdir(src)):
        if not file.endswith('.json') or file.startswith('_'):
            continue
        path = os.path.join(src, file)
        newest = max(newest, os.path.getmtime(path))
        with open(path, encoding='utf-8') as f:
            app = json.load(f)
        sources.append((app_id(file), file[:-len('.json')], app))
    ids = [i for i, _, _ in sources]
    clash = {i for i in ids if ids.count(i) > 1}
    if clash:
        sys.exit(f'two source files give the same id: {sorted(clash)}')
    # the iOS block comes from the rule-set compiler, which reads each app's network block
    if rules_path:
        with open(rules_path, encoding='utf-8') as f:
            rules = {r['id']: r for r in json.load(f)}
        for _, stem, app in sources:
            if stem in rules:
                app['ios'] = rules[stem]
    # a build checks files out fresh, so their times say nothing: it passes the last commit's time instead
    newest = float(os.environ.get('SOURCE_DATE_EPOCH', newest))
    version = int(datetime.datetime.fromtimestamp(newest, datetime.timezone.utc).strftime('%Y%m%d%H%M'))
    os.makedirs(out, exist_ok=True)
    report = ['# Hiddify\'s app list', '', '| Platform | Apps | Left out: no data |', '|---|---:|---|']
    for platform, fields in FIELDS.items():
        if platform == 'ios' and not rules_path:
            continue
        apps, empty = [], []
        for id_, _, app in sources:
            block = app.get(platform)
            if not isinstance(block, dict):
                continue
            data = {f: block[f] for f in fields if block.get(f)}
            if not data:  # an app with nothing to route here does nothing when picked
                empty.append(app['name'])
                continue
            entry = {'id': id_, 'name': app['name'], 'tags': app.get('tags', [])}
            if app.get('icon'):
                entry['icon'] = app['icon']
            apps.append({**entry, **data})
        write(os.path.join(out, platform + '.json'), {'format': 1, 'platform': platform, 'version': version,
                                                      'apps': apps})
        report.append(f'| {platform} | {len(apps)} | {", ".join(empty)} |')
        print(f'{platform}: {len(apps)} apps, {len(empty)} left out -> {out}/{platform}.json')
    # the tags apps may have, with what each means
    with open(os.path.join(src, '_tags.json'), encoding='utf-8') as f:
        tags = json.load(f)
    write(os.path.join(out, 'tags.json'), {'format': 1, 'tags': [
        {'tag': t['tag'], 'description': t['description']} for t in tags['categories'] + tags['regions']]})
    rules_report = os.path.join(os.path.dirname(rules_path), 'report.md') if rules_path else None
    if rules_report and os.path.exists(rules_report):
        with open(rules_report, encoding='utf-8') as f:
            report += ['', f.read().rstrip()]
    with open(os.path.join(out, 'report.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(report) + '\n')


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) == 4 else None)
