import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'random-wallpaper'
DEFAULT = Path(__file__).resolve().parents[2] / 'assets/wallpapers/default.jpg'


class RandomWallpaperTest(unittest.TestCase):
    def choose(self, directory):
        return subprocess.run([str(SCRIPT), '--directory', str(directory), '--dry-run'], capture_output=True, text=True,
                              env={**os.environ, 'PATH': '/usr/bin:/bin'})

    def test_new_account_gets_the_release_wallpaper(self):
        with tempfile.TemporaryDirectory() as folder:
            result = self.choose(Path(folder) / 'Wallpapers')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(Path(result.stdout.strip()), DEFAULT.resolve())

    def test_own_wallpapers_come_first(self):
        with tempfile.TemporaryDirectory() as folder:
            image = Path(folder) / 'mine.png'
            image.write_bytes(b'')
            result = self.choose(folder)
        self.assertEqual(Path(result.stdout.strip()), image.resolve())


if __name__ == '__main__':
    unittest.main()
