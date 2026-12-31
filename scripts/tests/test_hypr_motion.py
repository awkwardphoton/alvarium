import importlib.machinery
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
hypr_motion = importlib.machinery.SourceFileLoader('alvarium_hypr_motion', str(ROOT / 'hypr-motion')).load_module()
TOKENS = json.loads((ROOT.parent / 'design-system/tokens.json').read_text())


class HyprMotionTests(unittest.TestCase):
    def test_defaults_to_standard_springs_with_motion_on(self):
        text = hypr_motion.lua({}, TOKENS)
        self.assertIn('scheme = "standard"', text)
        self.assertIn('reducedMotion = false', text)
        self.assertIn('defaultSpatial = { stiffness = 700, damping = 0.9 }', text)

    def test_follows_the_expressive_scheme_and_reduced_motion(self):
        text = hypr_motion.lua({'motion': {'scheme': 'expressive', 'reducedMotion': True}}, TOKENS)
        self.assertIn('scheme = "expressive"', text)
        self.assertIn('reducedMotion = true', text)
        self.assertIn('fastSpatial = { stiffness = 800, damping = 0.6 }', text)
        self.assertIn('durationLong2 = 500,', text)


if __name__ == '__main__':
    unittest.main()
