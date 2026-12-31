import getpass
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


def run(*args):
    return subprocess.run([str(ROOT / args[0]), *args[1:]], capture_output=True, text=True)


class UserScriptTests(unittest.TestCase):
    def test_switching_locks_before_opening_the_login_screen(self):
        result = run('switch-user', '--dry-run')
        self.assertEqual(result.returncode, 0)
        lock, switch = result.stdout.splitlines()
        self.assertTrue(lock.endswith('/scripts/lock-screen'))
        self.assertIn('org.freedesktop.DisplayManager.Seat SwitchToGreeter', switch)

    def test_new_usernames_must_suit_the_system_and_be_free(self):
        self.assertEqual(run('add-user', '--check', 'guest-2').returncode, 0)
        for bad in ('Bad Name', '2fast', '', 'a' * 33):
            self.assertNotEqual(run('add-user', '--check', bad).returncode, 0, bad)
        taken = run('add-user', '--check', getpass.getuser())
        self.assertNotEqual(taken.returncode, 0)
        self.assertIn('already taken', taken.stderr)


if __name__ == '__main__':
    unittest.main()
