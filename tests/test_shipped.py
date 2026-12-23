"""What the system refers to is in the repository. A file left out by .gitignore builds without a word
and then shows as a black lock or an empty boot screen."""
import re
import subprocess
import unittest
import xml.etree.ElementTree as xml
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# Tracked, or about to be: never an ignored file.
FILES = set(subprocess.run(['git', 'ls-files', '-co', '--exclude-standard'], cwd=ROOT, text=True,
                           capture_output=True, check=True).stdout.split('\n'))
HOMES = {'/etc/xdg/hypr/': 'home/hypr/', '/etc/xdg/kitty/': 'home/kitty/', '/etc/xdg/foot/': 'home/foot/',
         '/etc/xdg/quickshell/artemis/': 'shell/', '/etc/artemis/': 'home/'}


class Shipped(unittest.TestCase):
    def test_the_boot_splash_has_its_pictures(self):
        script = (ROOT / 'nixos/splash/artemis.script').read_text()
        names = set(re.findall(r'Image\("([^"]+)"\)', script))
        self.assertGreater(len(names), 4)
        self.assertEqual({n for n in names if 'nixos/splash/' + n not in FILES}, set())

    def test_every_system_path_in_a_configuration_exists(self):
        system = '\n'.join((ROOT / n).read_text() for n in FILES if n.startswith('nixos/') and n.endswith('.nix'))
        for name in sorted(FILES):
            if not name.startswith(('home/', 'nixos/')) or name.endswith(('.png', '.md')):
                continue
            for path in re.findall(r'/etc/(?:xdg|artemis)/[\w./-]+\.\w+', (ROOT / name).read_text()):
                if '"%s".text' % path[len('/etc/'):] in system:
                    continue  # written by the system from the machine's own configuration
                home = next((h for h in HOMES if path.startswith(h)), None)
                if home:
                    self.assertIn(HOMES[home] + path[len(home):], FILES, f'{name} names {path}')

    def test_the_lock_never_draws_what_was_open(self):
        lock = (ROOT / 'shell/lock.qml').read_text()
        for word in ('Screencopy', 'Toplevel', 'Hyprland', 'Notification', 'IpcHandler'):
            self.assertNotIn(word, lock)  # nothing of the session, and no way in but PAM
        self.assertEqual(lock.count('lock.locked = false'), 1)
        for name in ('shell/Glass.qml', 'home/hypr/hyprland.lua', 'home/hypr/hypridle.conf'):
            self.assertIn('artemis-lock', (ROOT / name).read_text(), name)
        text = (ROOT / 'home/hypr/hyprlock.conf').read_text()
        self.assertNotRegex(text, r'(?m)^\s*path\s*=\s*screenshot')
        self.assertNotRegex(text, r'(?m)^\s*blur_passes\s*=\s*[1-9]')

    def test_words_from_outside_are_never_read_as_markup(self):
        # Qt guesses: a title such as <img src="http://..."> would be fetched by the shell itself.
        loose = []
        for name in sorted(n for n in FILES if n.startswith('shell/') and n.endswith('.qml')):
            text = (ROOT / name).read_text()
            for found in re.finditer(r'(?<![\w.])(Text|TextEdit|TextArea)\s*\{', text):
                depth, end = 0, found.end() - 1
                for end in range(found.end() - 1, len(text)):
                    depth += (text[end] == '{') - (text[end] == '}')
                    if not depth:
                        break
                body = text[found.end():end]
                said = re.search(r'(?<![\w.])text:\s*("[^"\n]*")?\s*([;\n}]|$)?', body)
                literal = said and said[1] and said[2] is not None
                if 'textFormat: Text.PlainText' not in body and not literal:
                    loose.append('%s:%d' % (name, text.count('\n', 0, found.start()) + 1))
        self.assertFalse(loose, '\n'.join(loose))

    def test_the_editor_scheme_is_one_gtksourceview_accepts(self):
        scheme = xml.parse(ROOT / 'home/gtksourceview-5/artemis.xml').getroot()
        self.assertEqual(scheme.get('version'), '1.0')
        self.assertEqual(scheme.get('id'), 'artemis')

    def test_the_session_opens_nothing_of_its_own(self):
        for name in ('hyprland.lua', 'greeter.lua'):
            self.assertIn('no_update_news = true', (ROOT / 'home/hypr' / name).read_text(), name)


if __name__ == '__main__':
    unittest.main()
