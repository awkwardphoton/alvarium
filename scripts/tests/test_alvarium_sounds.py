import copy
import importlib.machinery
import json
import pathlib
import unittest

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
sounds = importlib.machinery.SourceFileLoader('alvarium_sounds', str(ROOT / 'alvarium-sounds')).load_module()
SOUND = json.loads((ROOT.parent / 'design-system/tokens.json').read_text())['sound']
RATE = SOUND['format']['sampleRate']


def strongest(samples, start_ms, end_ms):
    window = samples[int(start_ms / 1000 * RATE):int(end_ms / 1000 * RATE)].mean(axis=1)
    spectrum = np.abs(np.fft.rfft(window * np.hanning(len(window)), 1 << 16))
    return np.fft.rfftfreq(1 << 16, 1 / RATE)[spectrum.argmax()]


class AlvariumSoundsTests(unittest.TestCase):
    def test_tunes_notes_to_a440(self):
        self.assertAlmostEqual(sounds.frequency('A4', SOUND['tuning']), 440)
        self.assertAlmostEqual(sounds.frequency('C#5', SOUND['tuning']), 554.37, places=2)

    def test_every_sound_keeps_to_the_scale_its_length_and_its_level(self):
        for name, item in SOUND['sounds'].items():
            with self.subTest(name):
                samples = sounds.render(SOUND, name)
                self.assertEqual(samples.shape[1], SOUND['format']['channels'])
                self.assertLessEqual(len(samples) / RATE * 1000, SOUND['maxLengthMs'])
                peak = 20 * np.log10(np.max(np.abs(samples)))
                self.assertAlmostEqual(peak, SOUND['levels'][item['level']], places=2)
                # It ends in silence rather than clicking off.
                self.assertLess(np.max(np.abs(samples[-8:])), 1e-3)
                self.assertTrue((ROOT.parent / 'assets/sounds' / (name + '.oga')).exists(), 'built into assets/sounds')

    def test_notes_sound_in_order_a_stagger_apart(self):
        samples = sounds.render(SOUND, 'timer-complete')
        stagger = SOUND['stagger'][SOUND['sounds']['timer-complete']['stagger']]
        self.assertAlmostEqual(strongest(samples, 0, stagger), 440, delta=3)
        self.assertAlmostEqual(strongest(samples, stagger + 5, 2 * stagger), 554.37, delta=3)

    def test_rejects_notes_outside_the_key_or_range(self):
        for note in ('C5', 'Bb4', 'A7', 'H5'):
            with self.subTest(note):
                with self.assertRaises(ValueError):
                    sounds.check_note(note, SOUND['scale'])

    def test_rejects_sounds_longer_than_the_limit(self):
        sound = copy.deepcopy(SOUND)
        sound['envelopes']['notePluck']['decayMs'] = 5000
        with self.assertRaises(ValueError):
            sounds.render(sound, 'notification-low')

    def test_checks_the_schema_and_what_sounds_refer_to(self):
        self.assertEqual(sounds.check(SOUND, sounds.DEFAULT_SCHEMA), [])
        sound = copy.deepcopy(SOUND)
        sound['sounds']['switch-on']['timbre'] = 'harp'
        sound['sounds']['switch-on']['notes'] = ['C6']
        errors = sounds.check(sound, sounds.DEFAULT_SCHEMA)
        self.assertIn('sound.sounds.switch-on.timbre: there is no timbre called harp', errors)
        self.assertIn('sound.sounds.switch-on.notes: C6 is not in A major', errors)
        sound = copy.deepcopy(SOUND)
        sound['space']['mix'] = 2
        del sound['sounds']['switch-on']['description']
        errors = sounds.check(sound, sounds.DEFAULT_SCHEMA)
        self.assertEqual(len(errors), 2, errors)

    def test_save_writes_the_tokens_and_rebuilds_only_listed_sounds(self):
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            root = pathlib.Path(folder)
            (root / 'design-system').mkdir()
            (root / 'design-system/tokens.json').write_text(json.dumps({'version': 1, 'sound': SOUND}))
            (root / 'assets/sounds').mkdir(parents=True)
            (root / 'assets/sounds/gone.oga').write_text('stale')
            saved = (sounds.ROOT, sounds.TOKENS, sounds.OUT)
            sounds.ROOT, sounds.TOKENS, sounds.OUT = root, root / 'design-system/tokens.json', root / 'assets/sounds'
            try:
                sound = copy.deepcopy(SOUND)
                sound['sounds'] = {'switch-on': sound['sounds']['switch-on']}
                built = sounds.save(sound, sounds.DEFAULT_SCHEMA)
            finally:
                sounds.ROOT, sounds.TOKENS, sounds.OUT = saved
            self.assertEqual(built, ['assets/sounds/switch-on.oga'])
            self.assertEqual(sorted(path.name for path in (root / 'assets/sounds').iterdir()), ['switch-on.oga'])
            tokens = json.loads((root / 'design-system/tokens.json').read_text())
            self.assertEqual(tokens['version'], 1)
            self.assertEqual(list(tokens['sound']['sounds']), ['switch-on'])

    def test_renders_the_same_every_time(self):
        self.assertTrue(np.array_equal(sounds.render(SOUND, 'timer-complete'), sounds.render(SOUND, 'timer-complete')))


if __name__ == '__main__':
    unittest.main()
