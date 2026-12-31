"""scripts/release: version numbers, plant names and changelog notes (no git or network)."""
import importlib.machinery
import importlib.util
from pathlib import Path
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'release'
loader = importlib.machinery.SourceFileLoader('release', str(SCRIPT))
release = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
loader.exec_module(release)


class Release(unittest.TestCase):
    def test_versions_and_plants_count_up(self):
        self.assertEqual(release.next_release([]), ('v1.0', 'Alvarium 1.0 · Agapanthus'))
        self.assertEqual(release.next_release(['v1.0']), ('v1.1', 'Alvarium 1.1 · Begonia'))
        self.assertEqual(release.next_release(['v1.0', 'v1.1'], major=True), ('v2.0', 'Alvarium 2.0 · Cactus'))

    def test_plants_are_alphabetical_and_never_repeat(self):
        self.assertEqual(len(set(release.PLANTS)), len(release.PLANTS))
        self.assertEqual([plant[0] for plant in release.PLANTS], [chr(65 + index % 26) for index in range(len(release.PLANTS))])

    def test_notes_come_from_the_changelog_section(self):
        text = '# Changelog\n\n## Alvarium 1.1 · Begonia\n\n- New\n\n## Alvarium 1.0 · Agapanthus\n\n- First\n'
        self.assertEqual(release.notes('Alvarium 1.1 · Begonia', text), '- New')
        self.assertEqual(release.notes('Alvarium 1.0 · Agapanthus', text), '- First')
        self.assertIsNone(release.notes('Alvarium 1.2 · Cactus', text))

    def test_the_changelog_has_the_first_release(self):
        self.assertTrue(release.notes('Alvarium 1.0 · Agapanthus'))


if __name__ == '__main__':
    unittest.main()
