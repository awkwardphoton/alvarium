import importlib.machinery
import json
import pathlib
import subprocess
import tempfile
import unittest
from unittest.mock import patch

MODULE = pathlib.Path(__file__).resolve().parents[1] / 'display'
display = importlib.machinery.SourceFileLoader('alvarium_display', str(MODULE)).load_module()

TV = {
    'name': 'HDMI-A-1', 'description': 'Vestel Elektronik Sanayi ve Ticaret A. S. 50UHD_LCD_TV',
    'make': 'Vestel Elektronik Sanayi ve Ticaret A. S.', 'model': '50UHD_LCD_TV',
    'width': 1920, 'height': 1080, 'refreshRate': 60.0, 'scale': 1, 'transform': 0,
    'physicalWidth': 1100, 'physicalHeight': 620, 'disabled': False, 'focused': True,
    'availableModes': ['3840x2160@60.00Hz', '4096x2160@59.94Hz', '3840x2160@59.94Hz', '3840x2160@60.00Hz',
                       '1920x1080@60.00Hz', '1920x1080@50.00Hz', 'garbage'],
}


def done(stdout='ok'):
    return subprocess.CompletedProcess([], 0, stdout, '')


class ScaleTests(unittest.TestCase):
    def test_only_whole_logical_pixels(self):
        self.assertEqual(display.valid_scales(3840, 2160), [1, 1.25, 1.5, 1.6, 2, 2.5, 3, 4])
        self.assertEqual(display.valid_scales(1920, 1080), [1, 1.25, 1.5, 1.6, 2, 2.5, 3, 4])
        self.assertNotIn(1.25, display.valid_scales(1366, 768))

    def test_tv_looks_like_1080p(self):
        self.assertEqual(display.recommended_scale(3840, 2160, 1100), 2)
        self.assertEqual(display.recommended_scale(1920, 1080, 1100), 1)

    def test_monitor_follows_density(self):
        self.assertEqual(display.recommended_scale(1920, 1080, 600), 1)    # 27" 1080p
        self.assertEqual(display.recommended_scale(3840, 2160, 600), 1.5)  # 27" 4K
        self.assertEqual(display.recommended_scale(2880, 1800, 300), 2)    # 14" laptop
        self.assertEqual(display.recommended_scale(1920, 1080, 0), 1)      # unknown size


class DescribeTests(unittest.TestCase):
    def test_modes_preferred_and_deduplicated(self):
        info = display.describe(TV, {})
        modes = [m['mode'] for m in info['modes']]
        self.assertEqual(modes.count('3840x2160@60.00'), 1)
        self.assertEqual(modes[0], '4096x2160@59.94')  # largest first
        self.assertEqual([m['mode'] for m in info['modes'] if m['preferred']], ['3840x2160@60.00'])
        self.assertEqual((info['nativeWidth'], info['nativeHeight'], info['recommendedScale']), (3840, 2160, 2))
        self.assertEqual(info['title'], 'Vestel 50UHD LCD TV')
        self.assertEqual(info['diagonalInches'], 50)
        self.assertTrue(info['tv'])
        self.assertEqual(info['key'], 'desc:' + TV['description'])


class ApplyTests(unittest.TestCase):
    def test_apply_evaluates_monitor_rule(self):
        calls = []

        def run(args, **_):
            calls.append(args)
            return done(json.dumps([TV])) if args[1] == 'monitors' else done()
        with patch.object(display.subprocess, 'run', run), patch.object(display.time, 'sleep'):
            display.apply({'name': 'HDMI-A-1', 'mode': '3840x2160@60.00', 'scale': 2, 'transform': 0})
        evals = [c for c in calls if c[1] == 'eval']
        self.assertEqual(evals, [['hyprctl', 'eval', 'hl.monitor({output="HDMI-A-1", mode="3840x2160@60.00", position="auto", scale=2, transform=0})']])

    def test_rejects_bad_input(self):
        with patch.object(display.subprocess, 'run', lambda *a, **k: done(json.dumps([TV]))):
            for bad in [{'mode': '3840x2160@60"); os.exit()'}, {'scale': 9}, {'transform': 12}]:
                with self.subTest(bad=bad), self.assertRaises(ValueError):
                    display.apply({'name': 'HDMI-A-1', 'mode': '1920x1080@60.00', **bad})
            with self.assertRaises(RuntimeError):
                display.apply({'name': 'DP-9', 'mode': '1920x1080@60.00'})


class SaveTests(unittest.TestCase):
    def test_save_writes_rules_and_includes_them_once(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = pathlib.Path(tmp)
            config = tmp / 'hyprland.lua'
            config.write_text('hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@74.97" })')
            with patch.multiple(display, STATE=str(tmp / 'state/monitors.json'), RULES=str(tmp / 'alvarium-monitors.lua'),
                                HYPR_CONFIG=str(config)):
                state = {'desc:A "quoted" TV': {'mode': '3840x2160@60.00', 'scale': 2.0, 'transform': 0}}
                display.write_state(state)
                display.write_state(state)
                self.assertEqual(display.load_state(), state)
            rules = (tmp / 'alvarium-monitors.lua').read_text()
            self.assertIn('output    = "desc:A \\"quoted\\" TV",', rules)
            self.assertIn('scale     = 2,', rules)
            text = config.read_text()
            self.assertEqual(text.count('alvarium-monitors.lua'), 1)
            self.assertLess(text.index('74.97'), text.index('alvarium-monitors.lua'), 'loads after the existing rules')


if __name__ == '__main__':
    unittest.main()
