"""Start or resume work on the next Artemis OS candidate. No deployment or provider calls."""
import argparse
import json
import re
import subprocess
from pathlib import Path

import changelog

ROOT = Path(__file__).resolve().parents[1]


def git(*args, cwd=ROOT):
    command = ['git', *args]
    result = subprocess.run(command, cwd=cwd, text=True, capture_output=True, check=False)
    if result.returncode:
        raise ValueError(result.stderr.strip() or 'Git operation failed')
    return result.stdout.rstrip('\n')


def load(path):
    return json.loads(path.read_text(encoding='utf-8'))


def generation(revision, cwd=ROOT):
    value = git('show', revision + ':GENERATION', cwd=cwd)
    if not re.fullmatch(r'[1-9]\d*', value):
        raise ValueError('Expected a positive integer in GENERATION')
    return int(value)


def target_version():
    running = re.fullmatch(r'generation/([1-9]\d*)', git('branch', '--show-current'))
    return running[1] if running else str(generation('HEAD') + 1)


def fresh_showcase(path, base, head, label):
    changed = set(git('diff', '--no-renames', '--name-only', '-z', '--diff-filter=AM',
                      base, head, '--', 'README.md', 'docs/readme', cwd=path).split('\0'))
    required = {'README.md', 'docs/readme/artemis.mp4', 'docs/readme/artemis.gif'}
    if not required <= changed:
        return False
    page = git('show', head + ':README.md', cwd=path)
    pictures = set(re.findall(r'!\[[^\]]+\]\((docs/readme/[a-zA-Z0-9_-]+\.png)\)', page))
    title = page.split('\n', 1)[0].replace('&nbsp;', ' ')
    return (title == '# Artemis OS · ' + label and len(pictures & changed) >= 3
            and all(name in page for name in required - {'README.md'}))


def workspace(target):
    branch = 'generation/' + target
    for record in git('worktree', 'list', '--porcelain', '-z').split('\0\0'):
        fields = record.split('\0')
        if 'branch refs/heads/' + branch in fields:
            return Path(fields[0][len('worktree '):]), False
    path = ROOT.with_name(ROOT.name + '-generation-' + target)
    if path.exists():
        raise ValueError(f'Workspace path already exists: {path}; inspect it, never overwrite')
    if git('branch', '--list', branch):
        git('worktree', 'add', str(path), branch)
        return path, False
    remote = 'origin/' + branch
    if git('branch', '-r', '--list', remote):
        git('worktree', 'add', '-b', branch, str(path), 'refs/remotes/' + remote)
        return path, False
    git('worktree', 'add', '-b', branch, str(path), 'HEAD')
    return path, True


def inventory(path):
    files = git('ls-files', '-z', '--', 'nixos', 'home', 'shell', 'scripts', 'tests', cwd=path)
    config = (path / 'nixos/configuration.nix').read_text(encoding='utf-8')
    version = re.search(r'^\s*system\.stateVersion\s*=\s*"([^"]+)"', config, re.MULTILINE)
    return {'files': [f for f in files.split('\0') if f],
            'stateVersion': version[1] if version else None,
            'note': 'Tracked sources, not installed software. Compare evaluated Nix manifests and live state.'}


def text(value):
    return isinstance(value, str) and bool(value.strip())


def evidence(folder, name):
    if not text(name) or Path(name).is_absolute() or '..' in Path(name).parts:
        return False
    file = folder / name
    return (file.is_file() and file.resolve() == file.absolute() and file.stat().st_size > 0
            and file != folder / 'plan.json')


def progress(data, campaign, folder):
    rows = data['tasks']
    if not isinstance(rows, list):
        raise TypeError('Expected a task list')
    tasks = {row['id']: row for row in rows}
    if len(tasks) != len(rows) or not all(re.fullmatch(r'[a-z][a-z0-9-]*', key) for key in tasks):
        raise ValueError('Duplicate or invalid task ID')
    missing = {task['id'] for task in campaign['tasks']} - tasks.keys()
    if missing:
        raise ValueError(f'Required areas missing: {sorted(missing)}')
    done, blocked, unplanned = set(), {}, []
    for key, row in tasks.items():
        state, deps = row['status'], row['depends']
        if not text(row['goal']) or state not in ('pending', 'active', 'done', 'blocked'):
            raise ValueError(f'{key}: invalid goal or state')
        if not isinstance(deps, list) or set(deps) - tasks.keys():
            raise ValueError(f'{key}: unknown dependencies')
        if not all(text(row[field]) for field in ('finding', 'action', 'acceptance')):
            unplanned.append(key)
        if state == 'blocked':
            if not text(row['next']):
                raise ValueError(f'{key}: record the unblock step in next')
            blocked[key] = row['next']
        if state == 'done':
            refs = row['evidence']
            if not isinstance(refs, list) or not refs or not all(evidence(folder, f) for f in refs):
                raise ValueError(f'{key}: missing or invalid local evidence')
            if key in unplanned or any(tasks[d]['status'] != 'done' for d in deps):
                raise ValueError(f'{key}: unfinished plan or dependencies')
            done.add(key)
    remaining = set(tasks)
    while remaining:
        free = {key for key in remaining if not remaining.intersection(tasks[key]['depends'])}
        if not free:
            raise ValueError('Dependency cycle in plan')
        remaining -= free
    ready = [key for key in tasks if key not in done and key not in blocked
             and set(tasks[key]['depends']) <= done]
    ready.sort(key=lambda key: tasks[key]['status'] != 'active')
    todo = [key for key in unplanned if key not in blocked]
    phase = 'plan' if todo else 'implement' if ready else 'blocked' if blocked else 'verify'
    return {'phase': phase, 'next': next(iter(todo or ready), None), 'ready': ready,
            'blocked': blocked, 'done': sorted(done), 'unplanned': unplanned}


def run(command):
    target = target_version()
    label = f'Generation {target}'
    if command == 'start':
        path, fresh = workspace(target)
    else:
        path, fresh = ROOT, False
    if git('branch', '--show-current', cwd=path) != 'generation/' + target:
        raise ValueError('Unexpected worktree branch')
    plan = Path('generations') / target / 'plan.json'
    ledger = path / plan
    head = git('rev-parse', 'HEAD', cwd=path)
    if ledger.resolve() != ledger.absolute():
        raise ValueError('Use a real generation directory, not a link')
    if fresh:
        campaign = load(path / 'genome/campaign.json')
        data = {'target': label, 'base': head, 'tasks': [
            {**task, 'status': 'pending', 'finding': '', 'action': '', 'acceptance': '',
             'depends': [], 'evidence': [], 'changes': [], 'next': ''} for task in campaign['tasks']]}
        ledger.parent.mkdir(parents=True, exist_ok=True)
        with ledger.open('x', encoding='utf-8') as file:
            json.dump(data, file, indent=2, ensure_ascii=False)
            file.write('\n')
    if not ledger.is_file():
        raise ValueError(f'Recover the missing ledger in {path}; will not reset the campaign')
    data = load(ledger)
    base = data['base']
    if data['target'] != label or not re.fullmatch(r'[0-9a-f]{40}|[0-9a-f]{64}', base):
        raise ValueError('Invalid target or base revision')
    if git('merge-base', head, base, cwd=path) != base:
        raise ValueError('Ledger base is not an ancestor of this candidate')
    if generation(base, path) + 1 != int(target):
        raise ValueError('Target must follow the base generation')
    if generation(head, path) not in (int(target) - 1, int(target)):
        raise ValueError('Candidate generation is inconsistent')
    campaign = json.loads(git('show', base + ':genome/campaign.json', cwd=path))
    result = progress(data, campaign, ledger.parent)
    result.update(workspace=str(path), target=label, plan=str(plan), base=base,
                  head=head, activation=False, complete=False)
    if command == 'start':
        result.update(sourceDirty=bool(git('status', '--porcelain')),
                      sourceDiverged=ROOT != path and git('rev-parse', 'HEAD') != base,
                      read=campaign['read'], inventory=inventory(path),
                      instruction='Work in workspace. Read NEXT.md, the reading list and the ledger. Plan, implement, verify, checkpoint and continue.')
    if command in ('check', 'finish', 'changelog'):
        tracked = set(git('ls-tree', '-r', '-z', '--name-only', head, '--', str(plan.parent), cwd=path).split('\0'))
        required = {'release.md', 'recovery.md', 'verification.md', 'handoff.md', 'plan.json', 'design.md'}
        required.update(('base.json', 'candidate.json'))
        required.update(f for task in data['tasks'] if task['status'] == 'done' for f in task['evidence'])
        gaps = sorted(f for f in required if str(plan.parent / f) not in tracked
                      or (f != 'plan.json' and not evidence(ledger.parent, f)))
        if git('status', '--porcelain', '--untracked-files=normal', cwd=path):
            gaps.append('Commit all candidate work and evidence')
        if not git('diff', '--name-only', base, head, '--', 'nixos', 'shell', 'home', cwd=path):
            gaps.append('No product changes relative to base')
        if not fresh_showcase(path, base, head, label):
            gaps.append('Refresh the README showcase')
        if result['phase'] != 'verify':
            gaps.append('Unfinished plan')
        result['gaps'] = gaps
        if not gaps:
            outputs = changelog.outputs(git, load, data, ledger.parent)
            report = ledger.parent / 'CHANGELOG.md'
            result['changelog'] = report.relative_to(path).as_posix()
            finished = generation(head, path) == int(target)
            if command == 'changelog':
                result['markdown'] = outputs[report]
            if finished and command == 'check' and (
                result['changelog'] not in tracked or any(
                    not f.is_file() or f.read_text(encoding='utf-8') != content for f, content in outputs.items()
                )
            ):
                gaps.append('stale changelog')
                return result
            if command == 'finish':
                counter = path / 'GENERATION'
                if not counter.is_file() or counter.is_symlink():
                    raise ValueError('Expected a regular GENERATION file')
                changelog.save(outputs)
                if not finished:
                    counter.write_text(target + '\n', encoding='utf-8')
                result['next'] = 'Commit GENERATION and both changelogs together, then rerun check. Adoption requires separate approval.'
            result.update(phase='review-only', complete=True)
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['start', 'status', 'check', 'changelog', 'finish'])
    args = parser.parse_args()
    try:
        output = run(args.command)
        print(json.dumps(output, ensure_ascii=False, indent=2))
        if args.command in ('check', 'changelog', 'finish') and not output['complete']:
            raise SystemExit(1)
    except (OSError, ValueError, KeyError, TypeError) as exc:
        print(json.dumps({'error': str(exc)}))
        raise SystemExit(2) from None