"""scripts/alvarium-update against a throwaway world (update_fixture.py): a local
repository with releases, fake gh and a fake package manager. PATH holds only
the fakes and a few real tools, so neither the real gh, pacman nor the real
checkout can be reached."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import update_fixture  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
HELPER = ROOT / 'scripts/alvarium-update'


class World:
    def __init__(self):
        self.folder = Path(tempfile.mkdtemp(prefix='alvarium-update-test-'))
        self.env = update_fixture.build(self.folder)
        tools = self.folder / 'tools'
        tools.mkdir()
        for name in ('git', 'sh', 'cat', 'python3', 'env'):
            (tools / name).symlink_to(shutil.which(name))
        self.env['PATH'] = f'{self.folder / "bin"}:{tools}'
        self.env['HOME'] = str(self.folder / 'home')
        self.checkout = Path(self.env['ALVARIUM_UPDATE_CHECKOUT'])

    def run(self, *arguments, check=True):
        result = subprocess.run([sys.executable, HELPER, *arguments], capture_output=True, text=True, env=self.env,
                                timeout=60)
        if check and result.returncode != 0:
            raise AssertionError(f'alvarium-update {arguments} failed: {result.stdout}{result.stderr}')
        return result

    def status(self, kind='alvarium'):
        return json.loads(self.run(f'{kind}-status').stdout)

    def state(self, kind):
        return json.loads((self.folder / f'state/update-{kind}.json').read_text())

    def git(self, *arguments):
        return subprocess.run(['git', '-C', self.checkout, *arguments], capture_output=True, text=True,
                              env=self.env, check=True).stdout.strip()

    def log(self, name):
        path = self.folder / name
        return path.read_text() if path.exists() else ''

    def remove(self):
        shutil.rmtree(self.folder, ignore_errors=True)


class AlvariumStatus(unittest.TestCase):
    def setUp(self):
        self.world = World()
        self.addCleanup(self.world.remove)

    def test_lists_newer_releases_with_their_notes(self):
        status = self.world.status()
        self.assertEqual(status['problem'], '')
        self.assertTrue(status['canUpdate'])
        self.assertEqual(status['current'], 'fern')
        self.assertEqual(status['latest'], 'juniper')
        self.assertEqual([release['tag'] for release in status['releases']], ['fern', 'ivy', 'juniper'])
        newer = [release for release in status['releases'] if release['newer']]
        self.assertEqual([release['tag'] for release in newer], ['ivy', 'juniper'])
        self.assertIn('System update in Settings', newer[0]['notes'])
        self.assertIn('**Muse** calls', newer[1]['notes'])
        # Older releases can be chosen too, so every release has its notes.
        self.assertEqual([release['older'] for release in status['releases']], [False, False, False])
        self.assertIn('The first release', status['releases'][0]['notes'])
        # Public releases are read without gh or a sign-in.
        self.assertFalse(status['signedIn'])
        self.assertNotIn('release', self.world.log('gh.log'))

    def test_signed_out_still_lists_public_releases(self):
        (self.world.folder / 'signed-out').touch()
        status = self.world.status()
        self.assertEqual(status['problem'], '')
        self.assertTrue(status['canUpdate'])

    def test_without_gh(self):
        (self.world.folder / 'bin/gh').unlink()
        status = self.world.status()
        self.assertEqual(status['problem'], '')
        self.assertEqual(status['latest'], 'juniper')

    def test_a_private_fork_falls_back_to_gh(self):
        (self.world.folder / 'api/repos/example/alvarium/releases').unlink()
        status = self.world.status()
        self.assertEqual(status['problem'], '')
        self.assertTrue(status['signedIn'])
        self.assertIn('--repo example/alvarium', self.world.log('gh.log'))
        self.assertIn('**Muse** calls', status['releases'][2]['notes'])

    def test_unreachable_without_a_sign_in(self):
        (self.world.folder / 'api/repos/example/alvarium/releases').unlink()
        (self.world.folder / 'signed-out').touch()
        status = self.world.status()
        self.assertEqual(status['problem'], 'offline')
        self.assertFalse(status['canUpdate'])

    def test_not_a_git_checkout(self):
        shutil.rmtree(self.world.checkout / '.git')
        status = self.world.status()
        self.assertEqual(status['problem'], 'not-git')
        self.assertFalse(status['canUpdate'])
        self.assertIn('wasn\'t installed from GitHub', status['message'])

    def test_local_changes_block_updating(self):
        (self.world.checkout / 'VERSION').write_text('mine\n')
        status = self.world.status()
        self.assertEqual(status['problem'], 'dirty')
        self.assertEqual(status['dirty'], ['VERSION'])
        self.assertIn('stash', status['message'])
        # The releases are still shown.
        self.assertEqual(len([release for release in status['releases'] if release['newer']]), 2)

    def test_another_branch_is_left_to_git(self):
        self.world.git('checkout', '--quiet', '-b', 'mine')
        status = self.world.status()
        self.assertEqual(status['problem'], 'branch')
        self.assertIn('branch mine', status['message'])

    def test_a_plain_clone_of_main_can_move_to_a_release(self):
        self.world.git('checkout', '--quiet', '-b', 'main')
        status = self.world.status()
        self.assertEqual(status['problem'], '')
        self.assertTrue(status['canUpdate'])
        self.assertEqual(status['current'], 'fern')
        self.assertEqual([release['tag'] for release in status['releases'] if release['newer']], ['ivy', 'juniper'])
        self.assertIn('follows releases from then on', status['message'])

    def test_main_past_the_newest_release_has_nothing_to_update(self):
        self.world.git('fetch', '--quiet', '--tags', 'origin')
        self.world.git('checkout', '--quiet', '-B', 'main', 'origin/main')
        status = self.world.status()
        self.assertEqual(status['current'], 'juniper')
        self.assertFalse(any(release['newer'] for release in status['releases']))

    def test_main_with_your_own_commits_is_left_to_git(self):
        self.world.git('checkout', '--quiet', '-b', 'main')
        self.world.git('-c', 'user.name=T', '-c', 'user.email=t@example.invalid', 'commit', '--quiet', '--allow-empty', '-m', 'mine')
        self.assertEqual(self.world.status()['problem'], 'branch')
        self.assertNotEqual(self.world.run('run', 'alvarium', 'ivy', check=False).returncode, 0)

    def test_a_commit_that_isnt_a_release(self):
        (self.world.checkout / 'extra').write_text('x\n')
        self.world.git('add', 'extra')
        self.world.git('-c', 'user.name=T', '-c', 'user.email=t@example.invalid', 'commit', '--quiet', '-m', 'mine')
        status = self.world.status()
        self.assertEqual(status['problem'], 'not-release')
        self.assertFalse(status['canUpdate'])


class AlvariumUpdate(unittest.TestCase):
    def setUp(self):
        self.world = World()
        self.addCleanup(self.world.remove)

    def test_updates_to_the_chosen_release(self):
        result = self.world.run('run', 'alvarium', 'ivy')
        self.assertEqual(self.world.git('describe', '--tags', '--exact-match'), 'ivy')
        state = self.world.state('alvarium')
        self.assertEqual(state['state'], 'done', result.stdout)
        self.assertEqual(state['from'], 'fern')
        self.assertEqual(state['message'], 'Alvarium is now at ivy.')
        self.assertTrue(all(step['state'] == 'done' for step in state['steps']))
        installed = self.world.log('install.log')
        # The new release's own installer finished the setup, then the shell reloaded.
        self.assertIn('alvarium-install run --plan {"packages": [], "venvs": [], "launchers": true}', installed)
        self.assertTrue(installed.strip().endswith('reloaded'))
        self.assertEqual(self.world.status()['current'], 'ivy')

    def test_goes_back_to_an_older_release(self):
        self.world.run('run', 'alvarium', 'juniper')
        status = self.world.status()
        self.assertEqual([release['tag'] for release in status['releases'] if release['older']], ['fern', 'ivy'])
        self.assertTrue(status['canUpdate'])
        self.world.run('run', 'alvarium', 'fern')
        self.assertEqual(self.world.git('describe', '--tags', '--exact-match'), 'fern')
        self.assertEqual(self.world.state('alvarium')['from'], 'juniper')
        self.assertEqual(self.world.state('alvarium')['message'], 'Alvarium is now at fern.')
        self.assertEqual(self.world.status()['current'], 'fern')

    def test_notes_what_it_leaves_alone(self):
        self.world.run('run', 'alvarium', 'juniper')
        notes = ' '.join(self.world.state('alvarium')['notes'])
        self.assertIn('Hyprland config template', notes)
        self.assertNotIn('install-alvarium-system', notes)
        # With Alvarium installed for every account, that copy needs updating too.
        self.world.git('checkout', '--quiet', 'fern')
        (self.world.folder / 'no-system-helper').touch()
        self.world.run('run', 'alvarium', 'juniper')
        self.assertIn('sudo ', ' '.join(self.world.state('alvarium')['notes']))

    def test_moves_a_clone_of_main_to_the_release(self):
        self.world.git('checkout', '--quiet', '-b', 'main')
        self.world.run('run', 'alvarium', 'ivy')
        self.assertEqual(self.world.git('describe', '--tags', '--exact-match'), 'ivy')
        self.assertEqual(self.world.status()['branch'], '')

    def test_installs_the_packages_a_release_adds(self):
        self.world.run('run', 'alvarium', 'juniper')
        # Not grim (turned down before) nor extra (optional).
        self.assertEqual(self.world.log('pacman.log').strip(),
                         'pacman -Syu --needed --noconfirm --noprogressbar newcore newtool')
        self.assertEqual(self.world.state('alvarium')['state'], 'done')

    def test_no_new_packages_leaves_pacman_alone(self):
        self.world.run('run', 'alvarium', 'ivy')
        self.assertEqual(self.world.log('pacman.log'), '')

    def test_stays_put_when_packages_fail(self):
        (self.world.folder / 'pacman-fails').touch()
        self.assertNotEqual(self.world.run('run', 'alvarium', 'juniper', check=False).returncode, 0)
        self.assertEqual(self.world.git('describe', '--tags', '--exact-match'), 'fern')
        self.assertIn('not changed', self.world.state('alvarium')['message'])

    def test_unknown_release_changes_nothing(self):
        result = self.world.run('run', 'alvarium', 'rose', check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.world.state('alvarium')['state'], 'failed')
        self.assertIn('no release called rose', self.world.state('alvarium')['message'])
        self.assertEqual(self.world.git('describe', '--tags', '--exact-match'), 'fern')

    def test_refuses_with_local_changes(self):
        (self.world.checkout / 'VERSION').write_text('mine\n')
        result = self.world.run('run', 'alvarium', 'ivy', check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual((self.world.checkout / 'VERSION').read_text(), 'mine\n')
        self.assertEqual(self.world.git('describe', '--tags'), 'fern')

    def test_bad_tag_names_are_refused(self):
        result = self.world.run('run', 'alvarium', '--upload-pack=evil', check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.world.state('alvarium')['state'], 'failed')

    def test_start_runs_in_the_background(self):
        self.world.run('start', 'alvarium', 'juniper')
        for _ in range(100):
            if self.world.state('alvarium')['state'] != 'running':
                break
            time.sleep(0.1)
        self.assertEqual(self.world.state('alvarium')['state'], 'done')
        self.assertEqual(self.world.git('describe', '--tags', '--exact-match'), 'juniper')


class System(unittest.TestCase):
    def setUp(self):
        self.world = World()
        self.addCleanup(self.world.remove)

    def test_lists_updates_and_what_needs_a_restart(self):
        status = self.world.status('system')
        self.assertEqual([update['name'] for update in status['pacman']], ['linux', 'nvidia-utils', 'kitty'])
        self.assertEqual(status['pacman'][0], {'name': 'linux', 'from': '6.17.1-1', 'to': '6.17.2-1'})
        self.assertEqual(status['restartNeeded'], ['linux', 'nvidia-utils'])
        self.assertEqual(status['aurHelper'], 'yay')
        self.assertEqual(status['aur'], [{'name': 'yay-bin', 'from': '12.5.0-1', 'to': '12.5.1-1'}])
        self.assertFalse(status['busy'])

    def test_up_to_date(self):
        (self.world.folder / 'updates.txt').write_text('')
        status = self.world.status('system')
        self.assertEqual(status['pacman'], [])
        self.assertEqual(status['problem'], '')

    def test_update_runs_a_full_upgrade(self):
        self.world.run('run', 'system')
        self.assertEqual(self.world.log('pacman.log').strip(), 'pacman -Syu --noconfirm --noprogressbar')
        state = self.world.state('system')
        self.assertEqual(state['state'], 'done')
        self.assertIn('Restart to finish updating linux, nvidia-utils.', state['notes'])

    def test_waits_for_another_package_manager(self):
        (self.world.folder / 'pacman-db/db.lck').touch()
        self.assertTrue(self.world.status('system')['busy'])
        self.world.run('run', 'system', check=False)
        self.assertEqual(self.world.log('pacman.log'), '')
        self.assertIn('Another package manager', self.world.state('system')['message'])


if __name__ == '__main__':
    unittest.main()
