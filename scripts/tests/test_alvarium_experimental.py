import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import alvarium_experimental as experimental  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]


class ExperimentalFeaturesTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        (self.root / 'experimental').mkdir()

    def write(self, features=None, settings=None):
        if features is not None:
            (self.root / 'experimental/features.json').write_text(json.dumps({'features': features}))
        if settings is not None:
            (self.root / 'settings.json').write_text(json.dumps(settings))

    def test_a_listed_feature_switched_on_is_enabled(self):
        self.write([{'id': 'alpha', 'name': 'Alpha'}, {'id': 'beta', 'name': 'Beta'}],
                   {'experimental': {'enabled': {'alpha': True, 'beta': False}}})
        self.assertTrue(experimental.enabled('alpha', self.root))
        self.assertFalse(experimental.enabled('beta', self.root))
        self.assertEqual([item['id'] for item in experimental.features(self.root)], ['alpha', 'beta'])

    def test_a_feature_this_release_no_longer_lists_is_off(self):
        self.write([{'id': 'alpha', 'name': 'Alpha'}], {'experimental': {'enabled': {'gone': True}}})
        self.assertFalse(experimental.enabled('gone', self.root))

    def test_missing_or_broken_files_mean_off(self):
        self.assertFalse(experimental.enabled('alpha', self.root))
        self.assertEqual(experimental.features(self.root), [])
        self.write([{'id': 'alpha', 'name': 'Alpha'}])
        self.assertFalse(experimental.enabled('alpha', self.root), 'no settings.json yet')
        (self.root / 'settings.json').write_text('{not json')
        self.assertFalse(experimental.enabled('alpha', self.root))
        self.write(settings={'experimental': {'enabled': {'alpha': 'yes'}}})
        self.assertFalse(experimental.enabled('alpha', self.root), 'only true switches it on')

    def test_this_release_lists_valid_features(self):
        listed = json.loads((ROOT / 'experimental/features.json').read_text())['features']
        self.assertIsInstance(listed, list)
        for item in listed:
            self.assertRegex(item['id'], r'^[a-z0-9][a-z0-9-]{0,63}$')
            self.assertTrue(item['name'] and item['description'])
            self.assertLessEqual(set(item), {'id', 'name', 'description', 'reload'})
        self.assertEqual(len({item['id'] for item in listed}), len(listed), 'ids are unique')


if __name__ == '__main__':
    unittest.main()
