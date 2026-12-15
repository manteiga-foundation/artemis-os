"""The GitHub front page belongs to the generation, not a prior release."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class Showcase(unittest.TestCase):
    def test_movie_before_three_distinct_desktop_views(self):
        page = ROOT / 'README.md'
        self.assertTrue(page.is_file(), 'Missing public introduction')
        text = page.read_text()
        self.assertIn('docs/readme/artemis.mp4', text)
        self.assertIn('docs/readme/artemis.gif', text)
        self.assertIn('simulated', text.lower())
        self.assertIn('Build the next generation', text)
        self.assertIn('NEXT.md', text)
        paths = re.findall(r'!\[[^\]]+\]\((docs/readme/[^)]+\.png)\)', text)
        self.assertGreaterEqual(len(set(paths)), 3)
        for path in paths:
            self.assertLess(text.index('docs/readme/artemis.gif'), text.index(path))
            self.assertLess((ROOT / path).stat().st_size, 2_000_000)
        for suffix in ('gif', 'mp4'):
            file = ROOT / 'docs/readme' / ('artemis.' + suffix)
            self.assertTrue(0 < file.stat().st_size < 10_000_000)
        for link in re.findall(r'\]\(([^)]+)\)', text):
            if not link.startswith(('https://', '#')):
                self.assertTrue((ROOT / link.split('#')[0]).exists(), link)
