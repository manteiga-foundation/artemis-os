"""Build a deterministic generation report from reviewed notes and committed facts."""
from collections import Counter, defaultdict
from html import escape
from urllib.parse import quote

KINDS = {
    'breaking': 'Breaking changes and migration', 'added': 'Added', 'improved': 'Improved',
    'changed': 'Changed', 'fixed': 'Fixed', 'deprecated': 'Deprecated', 'removed': 'Removed',
    'security': 'Security and privacy', 'performance': 'Performance', 'design': 'Design and accessibility',
    'known': 'Known limitations',
}


def literal(value):
    return '<code>' + escape(str(value)).replace('\n', '&#10;') + '</code>'


def beauty(entry, task, links):
    fields = ('surface', 'before', 'after', 'why')
    if set(entry) != {'kind', *fields} or not all(
        isinstance(entry[k], str) and entry[k].strip() for k in fields
    ):
        raise ValueError(f'{task}: beauty changes need surface, before, after and why')
    surface, before, after, why = (escape(' '.join(entry[k].split())) for k in fields)
    if before == after:
        raise ValueError(f'{task}: describe what changed between before and after')
    return (f'### {surface}\n\n**Before:** {before}\n\n**After:** {after}\n\n'
            f'**Why it looks better:** {why}\n\n[Visual comparison](design.md) · Evidence {links}\n')


def notes(tasks):
    groups = defaultdict(list)
    visuals = []
    for task in tasks:
        entries = task.get('changes', [])
        if not isinstance(entries, list):
            raise TypeError(f"{task['id']}: expected a changes array")
        for entry in entries:
            links = ', '.join(f'[{i}]({quote(path)})' for i, path in enumerate(task['evidence'], 1))
            if isinstance(entry, dict) and entry.get('kind') == 'beauty':
                if task['status'] == 'done':
                    visuals.append(beauty(entry, task['id'], links))
                continue
            if not isinstance(entry, dict) or set(entry) != {'kind', 'summary'}:
                raise ValueError(f"{task['id']}: each change needs kind and summary")
            kind, summary = entry['kind'], entry['summary']
            if not isinstance(kind, str) or kind not in KINDS or not isinstance(summary, str) or not summary.strip():
                raise ValueError(f"{task['id']}: invalid change category or summary")
            if task['status'] == 'done':
                groups[kind].append(f"- {escape(' '.join(summary.split()))} (`{task['id']}` · evidence {links})")
    if not visuals:
        raise ValueError('Record at least one delivered beauty improvement before finishing')
    lines = ['## Beauty and visual evolution', '', *visuals]
    for kind, heading in KINDS.items():
        lines.extend([f'## {heading}', '', *(groups[kind] or ['None recorded.']), ''])
    return lines


def packages(manifest):
    if not isinstance(manifest, dict) or not isinstance(manifest.get('packages'), list) or not manifest['packages']:
        raise ValueError('Missing or empty Nix package manifest')
    for field in ('nixos', 'platform', 'stateVersion'):
        if not isinstance(manifest.get(field), str) or not manifest[field].strip():
            raise ValueError(f'Missing manifest field: {field}')
    result = defaultdict(Counter)
    for item in manifest['packages']:
        if not isinstance(item, dict) or not all(isinstance(item.get(k), str) for k in ('name', 'version', 'path')):
            raise ValueError('Invalid package entry')
        if not item['name'].strip() or not item['path'].startswith('/nix/store/'):
            raise ValueError('Invalid package name or store path')
        result[item['name']][item['version'], item['path']] += 1
    return result


def package_changes(before, after):
    old, new = packages(before), packages(after)
    lines = ['## System and packages', '', 'Evaluated system packages, not the full dependency closure.', '']
    for field in ('platform', 'nixos', 'revision', 'stateVersion'):
        values = [literal(m.get(field) or 'unknown') for m in (before, after)]
        lines.append(f'- {field}: {values[0]} → {values[1]}')
    lines.append('')
    changes = defaultdict(list)
    for name in sorted(old.keys() | new.keys()):
        left, right = old[name], new[name]
        if left == right:
            continue
        category = 'Added' if not left else 'Removed' if not right else 'Updated or rebuilt'
        group = changes[category]
        group.append(f'- {literal(name)}')
        for label, delta in [('Before', left - right), ('After', right - left)]:
            for (version, path), count in sorted(delta.items()):
                copies = f' × {count}' if count > 1 else ''
                group.append(f'  - {label}: {literal(version or "unversioned")} · {literal(path)}{copies}')
    for category in ('Added', 'Updated or rebuilt', 'Removed'):
        lines.extend([f'### {category}', '', *(changes[category] or ['None.']), ''])
    return lines


def history(git, base, head, target):
    # Do not count our own output or the version stamp. A finish-only commit must
    # not change the report on the next invocation.
    paths = ['--', '.', ':(exclude)GENERATION', ':(exclude)CHANGELOG.md',
             f':(exclude)generations/{target}/CHANGELOG.md']
    fields = iter(git('diff', '-M', '--name-status', '-z', base, head, *paths).split('\0'))
    groups = defaultdict(list)
    labels = {'A': 'Added', 'D': 'Deleted', 'R': 'Renamed', 'M': 'Modified', 'T': 'Type changed'}
    for status in fields:
        if status:
            name = literal(next(fields))
            if status.startswith('R'):
                name += ' → ' + literal(next(fields))
            groups[labels.get(status[0], 'Other')].append('- ' + name)
    lines = ['## File inventory', '', 'Net changes, excluding the generation number and generated changelogs.', '']
    for label, files in sorted(groups.items()):
        lines.extend([f'### {label} ({len(files)})', '', *files, ''])
    commits = git('log', '--reverse', '--format=%H %s', f'{base}..{head}', *paths).splitlines()
    lines.extend(['## Commit history', ''])
    for line in commits:
        sha, _, summary = line.partition(' ')
        lines.append(f'- `{sha}` {escape(summary)}')
    return lines


def render(git, load, data, folder):
    base, target = data['base'], folder.name
    lines = [f'# Artemis OS · Generation {target}', '',
             f'Compared with Generation {int(target) - 1} at `{base}`.', '',
             ('[Release notes](release.md) · [Design](design.md) · [Verification](verification.md) · '
              '[Migration and rollback](recovery.md) · [Handoff](handoff.md)'), '']
    lines += notes(data['tasks'])
    lines += package_changes(load(folder / 'base.json'), load(folder / 'candidate.json'))
    lines += history(git, base, 'HEAD', target)
    return '\n'.join(lines) + '\n'


def outputs(git, load, data, folder):
    root = folder.parents[1]
    index = root / 'CHANGELOG.md'
    report = folder / 'CHANGELOG.md'
    previous = git('show', data['base'] + ':CHANGELOG.md')
    title, _, older = previous.partition('\n')
    link = report.relative_to(root).as_posix()
    overview = f"{title}\n\n## {data['target']}\n\n[Full changelog]({link})\n\n{older.lstrip()}\n"
    for file in (index, report):
        if file.is_symlink() or (file.exists() and not file.is_file()):
            raise ValueError(f'Invalid changelog destination: {file.name}')
    return {report: render(git, load, data, folder), index: overview}


def save(files):
    for path, content in files.items():
        if not path.exists() or path.read_text(encoding='utf-8') != content:
            path.write_text(content, encoding='utf-8')
