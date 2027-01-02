"""scripts/alvarium_live.py and the live notification alvarium-update posts,
against a fake quickshell that writes down what it was called with."""
from importlib.machinery import SourceFileLoader
import importlib.util
import json
import os
from pathlib import Path
import sys
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / 'scripts'), str(Path(__file__).resolve().parent)]
import alvarium_live  # noqa: E402
from test_alvarium_update import World  # noqa: E402

FAKE_QUICKSHELL = '''#!/usr/bin/env python3
import json, os, sys
with open(os.environ['QUICKSHELL_LOG'], 'a') as log:
    log.write(json.dumps(sys.argv[1:]) + '\\n')
print('ok')
'''


def calls(path):
    """(function, id, fields) for each call to the live target."""
    lines = [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []
    return [(line[5], line[6], json.loads(line[7]) if len(line) > 7 else None) for line in lines if line[4] == 'live']


def updater():
    loader = SourceFileLoader('alvarium_update', str(ROOT / 'scripts/alvarium-update'))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader('alvarium_update', loader))
    loader.exec_module(module)
    return module


class Client(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.log = Path(folder.name) / 'log'
        fake = Path(folder.name) / 'quickshell'
        fake.write_text(FAKE_QUICKSHELL)
        fake.chmod(0o755)
        before = dict(os.environ)
        self.addCleanup(lambda: (os.environ.clear(), os.environ.update(before)))
        os.environ.update(PATH=f'{folder.name}:{os.environ["PATH"]}', QUICKSHELL_LOG=str(self.log))

    def test_a_busy_sender_posts_the_newest_state_only(self):
        live = alvarium_live.Live('job', every=0.2)
        for step in range(500):
            live.post(title='Job', progress=step / 500)
        time.sleep(0.6)
        live.end(title='Job done')
        made = calls(self.log)
        self.assertEqual((made[0][0], made[-1][0]), ('remove', 'end'))
        posts = [fields for function, _, fields in made if function == 'post']
        self.assertLess(len(posts), 6)
        self.assertEqual(posts[-1]['progress'], 499 / 500)

    def test_posts_again_while_nothing_changes(self):
        live = alvarium_live.Live('job', every=0, heartbeat=0.1)
        live.post(title='Job')
        time.sleep(0.8)
        live.end(title='Job done')
        self.assertGreater(sum(function == 'post' for function, *_ in calls(self.log)), 1)

    def test_command_line(self):
        self.assertEqual(alvarium_live.main(['post', 'job', '--title', 'Job', '--progress', 'unknown']), 0)
        self.assertEqual(calls(self.log), [('post', 'job', {'title': 'Job', 'progress': {}})])

    def test_no_shell_is_no_problem(self):
        os.environ['PATH'] = '/nonexistent'
        live = alvarium_live.Live('job')
        live.post(title='Job')
        self.assertTrue(live.end(title='Job done').startswith('error'))


class PacmanOutput(unittest.TestCase):
    def read(self, *lines):
        output = updater().PacmanOutput()
        return [change for line in lines if (change := output.read(line))]

    def test_follows_an_upgrade(self):
        changes = self.read(':: Synchronizing package databases...', 'Packages (2) kitty-1-1  linux-2-1',
                            ':: Retrieving packages...', '( 1/12) a hook before', 'upgrading kitty...', 'upgrading linux...',
                            ':: Running post-transaction hooks...', '(1/4) Updating...', '(4/4) Reloading...')
        self.assertEqual([activity for activity, _ in changes], [
            'Checking for new versions', 'Downloading 2 packages', 'Upgrading kitty (1 of 2)', 'Upgrading linux (2 of 2)',
            'Finishing up', 'Finishing up', 'Finishing up'])
        self.assertEqual([bar.get('value') for _, bar in changes], [None, None, 0, 4.5, 9, 9.25, 10])

    def test_replaced_packages_go_past_the_count(self):
        changes = self.read('Packages (1) new-1-1', 'removing old...', 'installing new...')
        self.assertEqual(changes[-1][0], 'Installing new (2 of 2)')
        self.assertLessEqual(changes[-1][1]['value'], 9)


class Updater(unittest.TestCase):
    def setUp(self):
        self.world = World()
        self.addCleanup(self.world.remove)
        self.log = self.world.folder / 'quickshell.log'
        self.world.env['QUICKSHELL_LOG'] = str(self.log)
        fake = self.world.folder / 'bin/quickshell'
        fake.write_text(FAKE_QUICKSHELL)
        fake.chmod(0o755)
        (self.world.checkout / 'shell.qml').write_text('// the shell\n')

    def test_a_system_update_ends_as_it_went(self):
        self.world.run('run', 'system')
        made = calls(self.log)
        self.assertEqual({name for _, name, _ in made}, {'system-update'})
        function, _, fields = made[-1]
        self.assertEqual((function, fields['title'], fields['failed']), ('end', 'System updated', False))
        self.assertIn('Restart to finish updating linux', fields['text'])

    def test_a_failure_says_why(self):
        (self.world.folder / 'pacman-db/db.lck').write_text('')
        self.world.run('run', 'system', check=False)
        _, _, fields = calls(self.log)[-1]
        self.assertEqual((fields['title'], fields['failed']), ('Update failed', True))
        self.assertIn('Another package manager', fields['text'])

    def test_an_alvarium_update_counts_its_steps(self):
        self.world.run('run', 'alvarium', 'ivy')
        self.assertEqual(calls(self.log)[-1][2]['title'], 'Alvarium updated')
        self.assertEqual(self.world.state('alvarium')['progress'], {'value': 3, 'segments': [1, 1, 1, 1]})


if __name__ == '__main__':
    unittest.main()
