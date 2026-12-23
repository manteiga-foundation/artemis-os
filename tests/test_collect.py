"""The collector with its tools replaced: what it prints for answers a real machine rarely gives."""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / 'shell' / 'collect.sh'


def collect(**tools):
    """One snapshot. `sleep` ends the script, so it goes round once."""
    with tempfile.TemporaryDirectory() as folder:
        tools = {'sleep': 'kill $PPID', 'journalctl': 'exit 1', 'loginctl': 'exit 1', 'ss': 'exit 1',
                 'systemctl': 'exit 1', **tools}
        for name, body in tools.items():
            file = Path(folder) / name
            file.write_text('#!/usr/bin/env bash\n' + body + '\n')
            file.chmod(0o755)
        done = subprocess.run(['bash', str(SCRIPT), '2'], text=True, capture_output=True, timeout=20, check=False,
                              env={**os.environ, 'PATH': folder + ':' + os.environ['PATH']})
        return done.stdout


def firewall(**units):
    cases = ' '.join('%s) echo %s;;' % item for item in units.items())
    out = collect(systemctl='[ "$1" = is-active ] || exit 1; shift; for u; do case "$u" in %s *) echo inactive;; esac; done' % cases)
    return next(line for line in out.split('\n') if line.startswith('firewall')).split()[1:]


class Collector(unittest.TestCase):
    def test_a_firewall_is_found_whatever_keeps_it(self):
        self.assertEqual(firewall(firewall='active'), ['active'])
        self.assertEqual(firewall(nftables='active'), ['active'])  # NixOS with networking.nftables.enable
        self.assertEqual(firewall(), ['inactive'])
        silent = collect(systemctl='exit 1')
        self.assertIn('\nfirewall \n', silent)  # nobody answered: unknown, never off

    def test_a_refusal_at_the_lock_is_counted(self):
        # The lock runs as the operator, so its PAM lines are in the operator's journal, not the system's.
        out = collect(journalctl='case "$*" in *SYSLOG_FACILITY=10*) case "$*" in *--system*) ;; *) echo "1797370000.5 lock: authentication failure";; esac;; esac')
        self.assertIn('\nr 1797370000\n', out)

    def test_a_program_cannot_close_the_snapshot_with_its_name(self):
        if subprocess.run(['grep', '--version'], text=True, capture_output=True, check=False).stdout.find('(GNU grep)') < 0:
            self.skipTest('needs GNU grep, as the desktop has')
        with tempfile.TemporaryDirectory() as proc:
            (Path(proc) / '12').mkdir()
            (Path(proc) / '12' / 'stat').write_text('12 (\n@@ end\n) S 1 12 12 0\n')
            (Path(proc) / '13').mkdir()
            (Path(proc) / '13' / 'stat').write_text('13 (plain) S 1 13 13 0\n')
            script = SCRIPT.read_text().split('\n')
            line = next(row for row in script if '"@@ procs"' in row)
            out = subprocess.run(['bash', '-c', 'proc=%s; %s' % (proc, line)], text=True, capture_output=True, check=False).stdout
            self.assertEqual([row.rstrip() for row in out.strip().split('\n')], ['@@ procs', '12 ( @@ end ) S 1 12 12 0', '13 (plain) S 1 13 13 0'])


if __name__ == '__main__':
    unittest.main()
