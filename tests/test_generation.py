"""Exercise generation handoff in real Git repositories, never the operator's checkout."""
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class Generation(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.source = Path(self.tmp.name) / 'artemis os'
        self.source.mkdir()
        self.cwd = self.source
        for directory in ('genome', 'nixos'):
            shutil.copytree(ROOT / directory, self.cwd / directory,
                            ignore=shutil.ignore_patterns('__pycache__'))
        for file in ('README.md', 'AGENTS.md', 'NEXT.md', 'docs/status.md', 'docs/plan.md',
                     'shell/world/start.mjs', 'home/hypr/artemis.lua'):
            if (ROOT / file).exists():
                (self.cwd / file).parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(ROOT / file, self.cwd / file)
        self.git('init', '-q', '-b', 'main')
        self.git('config', 'user.name', 'Test')
        self.git('config', 'user.email', 'test@example.org')
        self.git('config', 'commit.gpgsign', 'false')
        (self.cwd / 'GENERATION').write_text('1\n')
        self.commit('foundation')

    def git(self, *args):
        return subprocess.check_output(['git', *args], cwd=self.cwd, text=True).strip()

    def commit(self, message):
        self.git('add', '.')
        self.git('commit', '-qm', message)

    def cli(self, *args, ok=True):
        self.assertTrue((self.cwd / 'genome/next.py').is_file(), 'missing generation entry point')
        r = subprocess.run([sys.executable, '-B', 'genome/next.py', *args], cwd=self.cwd,
                           capture_output=True, check=False, text=True)
        self.assertEqual(r.returncode == 0, ok, r.stdout + r.stderr)
        return json.loads(r.stdout)

    def test_one_prompt_starts_isolated_and_resumes_from_either_checkout(self):
        base = self.git('rev-parse', 'HEAD')
        (self.source / 'README.md').write_text('private work in progress')
        first = self.cli('start')
        self.assertTrue(first['sourceDirty'])
        self.assertEqual(first['base'], base)
        self.assertEqual(first['target'], 'Generation 2')
        self.assertEqual(first['plan'], 'generations/2/plan.json')
        self.assertEqual(self.git('branch', '--show-current'), 'main')
        self.assertEqual(self.cli('start')['workspace'], first['workspace'])
        self.cwd = Path(first['workspace'])
        self.assertEqual(self.git('branch', '--show-current'), 'generation/2')
        self.assertNotIn('private work', (self.cwd / 'README.md').read_text())
        plan = self.cwd / first['plan']
        data = json.loads(plan.read_text())
        scopes = {row['id'] for row in data['tasks']}
        self.assertTrue({'os', 'new-apps', 'updates', 'ux', 'defense', 'recovery'} <= scopes)
        self.assertIn('aesthetic-evolution', scopes)
        self.assertIn('genome/ontology.jsonld', first['read'])
        self.assertIn('shell/world/start.mjs', first['inventory']['files'])
        self.assertEqual(first['inventory']['stateVersion'], '26.11')
        plan.write_text(json.dumps(data, indent=4))
        before = plan.read_bytes()
        self.assertEqual(self.cli('start')['base'], base)
        self.assertEqual(plan.read_bytes(), before)
        self.assertEqual((self.source / 'README.md').read_text(), 'private work in progress')

    def test_tags_and_retries_do_not_consume_a_generation(self):
        self.git('tag', 'v2.0')
        self.git('tag', 'v2.7.1')
        self.git('tag', 'v5.0-rc1')
        self.git('tag', 'generation-8')
        self.launch()
        self.assertEqual(self.cli('start')['target'], 'Generation 2')
        self.assertFalse(self.cli('finish', ok=False)['complete'])
        self.assertEqual((self.cwd / 'GENERATION').read_text().strip(), '1')

    def launch(self):
        info = self.cli('start')
        self.cwd = Path(info['workspace'])
        self.path = self.cwd / info['plan']
        self.data = json.loads(self.path.read_text())
        self.tasks = self.data['tasks']

    def save(self):
        self.path.write_text(json.dumps(self.data))

    def test_resume_recommends_actionable_work_and_reports_blockers(self):
        self.launch()
        self.assertEqual(self.cli('status')['phase'], 'plan')
        for row in self.tasks:
            row.update(finding='measured baseline', action='compare candidate', acceptance='passes fixture')
        self.tasks[0].update(status='blocked', next='Need a disposable VM')
        self.tasks[1]['depends'] = ['baseline']
        self.tasks[2]['status'] = 'active'
        self.save()
        result = self.cli('start')
        self.assertEqual(result['next'], 'updates')
        self.assertIn('baseline', result['blocked'])
        self.assertNotIn('os', result['ready'])
        self.assertFalse(self.cli('check', ok=False)['complete'])
        self.tasks[0]['depends'] = ['os']
        self.save()
        self.assertIn('cycle', self.cli('status', ok=False)['error'])
        self.tasks.pop(0)
        self.save()
        self.assertIn('missing', self.cli('status', ok=False)['error'])

    def test_candidate_needs_committed_changes_and_review_evidence(self):
        self.launch()
        for row in self.tasks:
            row.update(status='done', finding='initial state', action='improve', acceptance='checked',
                       evidence=['report.md'])
        self.save()
        self.assertIn('evidence', self.cli('check', ok=False)['error'])
        (self.path.parent / 'report.md').write_text('Test fixture only')
        self.save()
        self.assertFalse(self.cli('check', ok=False)['complete'])
        self.commit('record results')
        self.assertFalse(self.cli('check', ok=False)['complete'])
        (self.cwd / 'home/hypr/artemis.lua').write_text('-- changed in fixture')
        self.commit('change the product')
        self.assertFalse(self.cli('check', ok=False)['complete'])
        for name in ('release.md', 'recovery.md', 'verification.md', 'handoff.md'):
            (self.path.parent / name).write_text('Fictional review fixture')
        self.commit('handoff documents')
        self.assertIn('design.md', self.cli('check', ok=False)['gaps'])
        (self.path.parent / 'design.md').write_text('Fixture: previous, refinement, alternative')
        self.commit('design comparison')
        self.assertIn('Refresh the README showcase', self.cli('check', ok=False)['gaps'])
        media = self.cwd / 'docs/readme'
        media.mkdir(parents=True)
        names = ['artemis.gif', 'artemis.mp4', 'one.png', 'two.png', 'three.png']
        for name in names:
            (media / name).write_text('Fixture ' + name)
        (self.cwd / 'README.md').write_text('# Artemis OS · Generation 2\n' + '\n'.join(
            f'![view](docs/readme/{n})' for n in names))
        self.commit('refresh the showcase')
        result = self.cli('check')
        self.assertEqual(result['phase'], 'review-only')
        self.assertFalse(result['activation'])
        self.assertEqual(self.cli('finish')['target'], 'Generation 2')
        self.assertEqual((self.cwd / 'GENERATION').read_text().strip(), '2')
        self.commit('finish Generation 2')
        self.cli('finish')
        self.assertEqual(self.git('status', '--porcelain'), '')
        self.assertEqual(self.cli('start')['target'], 'Generation 2')
        candidate = self.cwd
        self.cwd = self.source
        self.git('merge', '--ff-only', 'generation/2')
        self.assertEqual(self.cli('start')['target'], 'Generation 3')
        self.cwd = candidate
        (self.cwd / '.gitignore').write_text('ignored.log\n')
        (self.path.parent / 'ignored.log').write_text('not portable')
        self.tasks[0]['evidence'] = ['ignored.log']
        self.save()
        self.commit('ignored evidence')
        self.assertFalse(self.cli('check', ok=False)['complete'])
        self.tasks[0]['evidence'] = ['../../README.md']
        self.save()
        self.assertIn('evidence', self.cli('status', ok=False)['error'])
        self.data['base'] = 'HEAD'
        self.save()
        self.assertIn('base', self.cli('status', ok=False)['error'])

    def test_new_clone_finds_published_checkpoint_instead_of_restarting(self):
        self.launch()
        self.tasks[0]['finding'] = 'Previous checkpoint'
        self.save()
        self.commit('checkpoint')
        clone = Path(self.tmp.name) / 'other'
        self.git('clone', '--quiet', '-b', 'main', str(self.source), str(clone))
        self.cwd = clone
        info = self.cli('start')
        ledger = Path(info['workspace']) / info['plan']
        self.assertEqual(json.loads(ledger.read_text())['tasks'][0]['finding'], 'Previous checkpoint')

    def test_resume_reports_divergence_and_does_not_mix_bases(self):
        self.launch()
        self.commit('plan')
        self.cwd = self.source
        (self.source / 'other.txt').write_text('parallel work')
        self.commit('new source revision')
        result = self.cli('start')
        self.assertTrue(result['sourceDiverged'])
        self.assertFalse((Path(result['workspace']) / 'other.txt').exists())
        self.assertEqual(result['base'], self.data['base'])
