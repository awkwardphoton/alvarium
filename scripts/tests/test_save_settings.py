import importlib.machinery
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
settings = importlib.machinery.SourceFileLoader('alvarium_save_settings', str(ROOT / 'save-settings')).load_module()


class SaveSettingsTests(unittest.TestCase):
    def test_every_setting_the_settings_app_saves_is_accepted(self):
        # A save sends every group at once, so one unknown setting loses them all.
        settings.validate({
            'motion': {'reducedMotion': True, 'scheme': 'expressive'},
            'typography': {'fontScale': 1.25},
            'lockscreen': {'autoLockDelay': 0, 'screensaverPhotoDuration': 30000, 'screensaverAlbum': '', 'screensaverFolder': '/home/x/Pictures'},
            'sounds': {'controls': False, 'notifications': True, 'volume': 0.55},
        })

    def test_idle_assistant_and_pointer_settings_are_accepted(self):
        # Settings saves these too; an unknown group used to fail every save.
        settings.validate({
            'idle': {'screenOffDelay': 0},
            'assist': {'endpoint': 'http://127.0.0.1:5002/v1', 'model': '', 'serverUnit': 'koboldcpp', 'serverIdleStop': 600},
            'pointer': {'introSeen': True},
            'colors': {'mode': 'dark'},
        })

    def test_idle_assistant_and_pointer_settings_are_checked(self):
        for bad in ({'idle': {'screenOffDelay': 45}}, {'idle': {'screenOffDelay': False}}, {'idle': {'other': 1}},
                    {'assist': {'serverIdleStop': 90000}}, {'assist': {'serverIdleStop': 1.5}}, {'assist': {'endpoint': 5}},
                    {'assist': {'model': 'x' * 5000}}, {'pointer': {'introSeen': 'yes'}}):
            with self.assertRaises(ValueError, msg=bad):
                settings.validate(bad)

    def test_experimental_features_are_checked(self):
        settings.validate({'experimental': {'enabled': {}}})
        settings.validate({'experimental': {'enabled': {'live-notifications': True, 'other-one': False}}})
        for bad in ({'enabled': []}, {'enabled': {'Live': True}}, {'enabled': {'-x': True}}, {'enabled': {'x': 1}},
                    {'enabled': {f'f{index}': True for index in range(129)}}, {'other': {}}):
            with self.assertRaises(ValueError, msg=bad):
                settings.validate({'experimental': bad})

    def test_sound_settings_are_checked(self):
        for bad in ({'volume': 1.5}, {'volume': True}, {'controls': 'yes'}, {'chime': True}):
            with self.assertRaises(ValueError, msg=bad):
                settings.validate({'sounds': bad})

    def test_motion_and_lock_choices_are_checked(self):
        for bad in ({'motion': {'scheme': 'bouncy'}}, {'lockscreen': {'autoLockDelay': 45}}, {'typography': {'fontScale': 3}}):
            with self.assertRaises(ValueError, msg=bad):
                settings.validate(bad)


class SoundCacheTests(unittest.TestCase):
    def test_each_built_sound_becomes_a_wav_and_removed_ones_go(self):
        with tempfile.TemporaryDirectory() as folder:
            out = pathlib.Path(folder)
            (out / 'retired.wav').write_bytes(b'old')
            subprocess.run([str(ROOT / 'sound-cache'), folder], check=True)
            built = sorted(path.stem for path in out.glob('*.wav'))
            self.assertEqual(built, sorted(path.stem for path in (ROOT.parent / 'assets/sounds').glob('*.oga')))
            self.assertTrue(all((out / (name + '.wav')).read_bytes()[:4] == b'RIFF' for name in built))
            # Up to date, nothing converts again.
            before = {path.name: path.stat().st_mtime_ns for path in out.glob('*.wav')}
            subprocess.run([str(ROOT / 'sound-cache'), folder], check=True)
            self.assertEqual(before, {path.name: path.stat().st_mtime_ns for path in out.glob('*.wav')})


if __name__ == '__main__':
    unittest.main()
