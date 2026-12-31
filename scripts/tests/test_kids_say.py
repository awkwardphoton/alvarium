#!/usr/bin/env python3
"""kids-say with stand-in espeak-ng and pw-play that record what they're asked to do."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import unittest

HELPER = Path(__file__).resolve().parents[1] / 'kids-say'
# Writes the text as the "audio", and logs each call.
ESPEAK = """#!/bin/sh
echo "$7" >> "$LOG.synth"
printf "%s" "$7" > "$6"
"""
# A Piper that works: writes the text as the "audio" (-m MODEL -f OUTPUT).
PIPER = """#!/bin/sh
cat > "$4"
"""
# Logs what it plays, then lasts a while, like real speech.
PLAYER = """#!/bin/sh
cat "$1" >> "$LOG.played"; echo >> "$LOG.played"
sleep 2
"""


class KidsSayTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        # Only the stand-ins and the basics they use, so real engines on
        # this computer don't count.
        for name in ('cat', 'sleep'):
            (self.bin / name).symlink_to(shutil.which(name))
        self.log = self.root / 'log'
        self.env = dict(os.environ, HOME=str(self.root), ALVARIUM_KIDS_SPEECH_CACHE=str(self.root / 'cache'),
                        LOG=str(self.log), PATH=str(self.bin))
        self.env.pop('ALVARIUM_KIDS_VOICE', None)
        # Voices installed on this computer don't count either.
        self.env['ALVARIUM_KIDS_VOICE_DIRS'] = str(self.root / '.local/share/piper')

    def tearDown(self):
        self.directory.cleanup()

    def tool(self, name, script):
        path = self.bin / name
        path.write_text(script)
        path.chmod(0o755)

    def lines(self, name):
        path = Path(str(self.log) + '.' + name)
        return path.read_text().splitlines() if path.exists() else []

    def run_helper(self, *batches):
        """Sends each batch of lines, half a second apart, then closes stdin."""
        process = subprocess.Popen([sys.executable, str(HELPER)], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                   text=True, env=self.env)
        first = process.stdout.readline()
        for batch in batches:
            process.stdin.write(''.join(line + '\n' for line in batch))
            process.stdin.flush()
            time.sleep(0.5)
        process.stdin.close()
        process.wait(timeout=10)
        return json.loads(first)

    def test_no_engine_says_so_and_stays_quiet(self):
        self.tool('pw-play', PLAYER)
        self.assertEqual(self.run_helper(['Hello']), {'engine': ''})
        self.assertEqual(self.lines('played'), [])

    def test_speaks_each_line_and_reuses_what_it_made(self):
        self.tool('espeak-ng', ESPEAK)
        self.tool('pw-play', PLAYER)
        self.assertEqual(self.run_helper(['Play'], ['Minecraft'], ['Play'])['engine'], 'espeak-ng')
        self.assertEqual(self.lines('played'), ['Play', 'Minecraft', 'Play'])
        self.assertEqual(self.lines('synth'), ['Hello', 'Play', 'Minecraft'], 'a check first; the second "Play" comes from the cache')

    def test_only_the_newest_of_a_burst_is_spoken(self):
        self.tool('espeak-ng', ESPEAK)
        self.tool('pw-play', PLAYER)
        self.run_helper(['Blockbench', 'Deadlock', 'Cyberpunk 2077'])
        self.assertEqual(self.lines('played'), ['Cyberpunk 2077'])

    def voices(self, *names):
        folder = self.root / '.local/share/piper'
        folder.mkdir(parents=True)
        for name in names:
            (folder / name).write_text('')

    def check(self):
        result = subprocess.run([sys.executable, str(HELPER), '--check'], capture_output=True, text=True, env=self.env)
        return json.loads(result.stdout)

    def test_prefers_piper_with_the_hfc_female_voice(self):
        self.tool('espeak-ng', ESPEAK)
        self.tool('piper', PIPER)
        self.voices('en_GB-alba-medium.onnx', 'en_US-hfc_female-medium.onnx', 'en_US-amy-medium.onnx')
        self.assertEqual(self.check(), {'engine': 'piper:en_US-hfc_female-medium'})

    def test_without_it_another_english_voice(self):
        self.tool('piper', PIPER)
        self.voices('en_US-amy-medium.onnx', 'en_GB-alba-medium.onnx')
        self.assertEqual(self.check(), {'engine': 'piper:en_GB-alba-medium'})

    def test_a_piper_that_cant_read_the_voice_falls_back_to_espeak(self):
        self.tool('espeak-ng', ESPEAK)
        self.tool('piper', '#!/bin/sh\nexit 134\n')
        self.voices('en_US-hfc_female-medium.onnx')
        self.assertEqual(self.check(), {'engine': 'espeak-ng'})

    def test_an_older_piper_beside_a_working_one_is_passed_over(self):
        self.tool('piper', '#!/bin/sh\nexit 134\n')
        self.tool('piper-tts', PIPER)
        self.voices('en_US-hfc_female-medium.onnx')
        self.assertEqual(self.check(), {'engine': 'piper:en_US-hfc_female-medium'})

    def test_piper_without_a_voice_falls_back_to_espeak(self):
        self.tool('espeak-ng', ESPEAK)
        self.tool('piper', PIPER)
        result = subprocess.run([sys.executable, str(HELPER), '--check'], capture_output=True, text=True, env=self.env)
        self.assertEqual(json.loads(result.stdout), {'engine': 'espeak-ng'})


if __name__ == '__main__':
    unittest.main()
