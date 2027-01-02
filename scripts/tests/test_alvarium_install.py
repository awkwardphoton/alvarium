"""The installer backends: plan checks, the root batch, the profile step and
the generated Hyprland config, all against a temporary prefix."""
import importlib.machinery
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[1]
ROOT = SCRIPTS.parent


def load(name):
    loader = importlib.machinery.SourceFileLoader(name.replace('-', '_'), str(SCRIPTS / name))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


install = load('alvarium-install')
install_root = load('alvarium-install-root')
install_system = load('alvarium-install-system')


class Plans(unittest.TestCase):
    def test_rejects_unknown_packages_and_bad_names(self):
        with self.assertRaises(ValueError):
            install.validate_plan({'packages': ['not-an-alvarium-package']}, set())
        with self.assertRaises(ValueError):
            install.validate_plan({'profile': {'name': 'a:b'}}, set())
        with self.assertRaises(ValueError):
            install.validate_plan({'system': {'children': ['nobody-here']}}, set())
        install.validate_plan({'packages': ['kdeconnect'], 'system': {'children': ['kid']}}, {'kid'})

    def test_root_batch_adds_login_packages_and_only_asks_when_needed(self):
        plan = install.root_plan({'login': 'greeter', 'profile': {'name': 'A', 'system': False}})
        self.assertIsNone(plan['account'])
        self.assertFalse(plan['loginSync'], 'login sync follows SDDM only')
        installed = install.installed_packages() or set()
        self.assertEqual(set(plan['packages']), {'greetd', 'cage', 'quickshell', 'qt6-svg'} - installed)

    def test_root_helper_validates_on_its_own(self):
        with self.assertRaises(ValueError):
            install_root.validate({'packages': ['bash; rm -rf /']})
        with self.assertRaises(ValueError):
            install_root.validate({'account': {'name': 'x', 'image': 'relative.png'}})
        result = subprocess.run([str(SCRIPTS / 'alvarium-install-root'), '{}'], capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0, 'refuses to run without root unless a dry run')


class Profile(unittest.TestCase):
    def test_merges_name_and_photo_into_existing_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            paths = install.Paths(directory)
            paths.settings.write_text(json.dumps({'lockscreen': {'clockFont': 'flex', 'somethingNew': 1}, 'colors': {'mode': 'dark'}}))
            photo = Path(directory) / 'photo.png'
            photo.write_bytes(install.PNG_MAGIC + b'rest')
            install.set_profile(install.Job('profile', paths, False), {'name': 'Ada Lovelace', 'image': str(photo)})
            settings = json.loads(paths.settings.read_text())
            self.assertEqual(settings['lockscreen'], {'clockFont': 'flex', 'somethingNew': 1,
                                                      'userName': 'Ada Lovelace', 'userImage': str(paths.avatar)})
            self.assertEqual(settings['colors'], {'mode': 'dark'})
            self.assertEqual(paths.face.read_bytes(), photo.read_bytes())

    def test_dry_run_writes_nothing(self):
        with tempfile.TemporaryDirectory() as directory:
            paths = install.Paths(directory)
            install.set_profile(install.Job('profile', paths, True), {'name': 'Ada'})
            install.hypr(install.Job('hypr', paths, True), 'write')
            self.assertEqual(list(Path(directory).iterdir()), [])


class Hyprland(unittest.TestCase):
    def test_generated_config_points_at_this_checkout(self):
        text = install.generated_hypr_config()
        self.assertNotIn('/opt/alvarium', text)
        self.assertIn(f'{ROOT}/shell.qml', text)
        self.assertIn(f'{ROOT}/scripts/lock-screen', text)

    def test_replace_keeps_a_backup(self):
        with tempfile.TemporaryDirectory() as directory:
            paths = install.Paths(directory)
            paths.hypr.parent.mkdir(parents=True)
            paths.hypr.write_text('-- mine\n')
            install.hypr(install.Job('hypr', paths, False), 'keep')
            self.assertEqual(paths.hypr.read_text(), '-- mine\n')
            install.hypr(install.Job('hypr', paths, False), 'replace')
            backups = list(paths.hypr.parent.glob('hyprland.lua.alvarium-backup-*'))
            self.assertEqual([backup.read_text() for backup in backups], ['-- mine\n'])
            self.assertEqual(install.hypr_state(paths.hypr), 'alvarium')

    def test_rerunning_replace_leaves_an_up_to_date_config_alone(self):
        with tempfile.TemporaryDirectory() as directory:
            paths = install.Paths(directory)
            install.hypr(install.Job('hypr', paths, False), 'replace')
            install.hypr(install.Job('hypr', paths, False), 'replace')
            self.assertEqual(list(paths.hypr.parent.glob('hyprland.lua.alvarium-backup-*')), [])
            self.assertEqual(paths.hypr.read_text(), install.generated_hypr_config())


class DiskLayout(unittest.TestCase):
    def layout(self, gib, separate_home):
        disk = {'path': '/dev/test', 'size': gib * 1024 * install_system.MIB, 'sectorSize': 512}
        parts = install_system.disk_layout(disk, True, separate_home)['device_modifications'][0]['partitions']
        return [(part['mountpoint'], part['start']['value'], part['size']['value']) for part in parts]

    def test_one_root_partition_by_default(self):
        self.assertEqual(self.layout(40, False), [('/boot', 1, 1024), ('/', 1025, 40 * 1024 - 1026)])

    def test_separate_home_fills_the_disk_and_leaves_the_backup_gpt(self):
        for gib, root in ((64, 32 * 1024), (256, 256 * 1024 * 3 // 10), (2000, 128 * 1024)):
            parts = self.layout(gib, True)
            self.assertEqual([mount for mount, _, _ in parts], ['/boot', '/', '/home'])
            self.assertEqual(parts[1][2], root)
            self.assertEqual(parts[2][1], parts[1][1] + parts[1][2])
            self.assertEqual(parts[2][1] + parts[2][2], gib * 1024 - 1)


    def test_encryption_covers_everything_but_boot(self):
        disk = {'path': '/dev/test', 'size': 256 * 1024 * install_system.MIB, 'sectorSize': 512}
        layout = install_system.disk_layout(disk, True, True, True)
        self.assertEqual(layout['disk_encryption'], {'encryption_type': 'luks', 'lvm_volumes': [],
                                                     'partitions': ['alvarium-root', 'alvarium-home']})
        self.assertNotIn('disk_encryption', install_system.disk_layout(disk, True, True))

    def test_encryption_dry_run_hides_the_password_and_leaves_out_the_splash(self):
        disk = {'path': '/dev/test', 'size': 64 * 1024 * install_system.MIB, 'sectorSize': 512, 'bigEnough': True}
        plan = {'disk': '/dev/test', 'eraseConfirmed': True, 'hostname': 'test', 'timezone': install_system.timezones()[0],
                'user': {'login': 'tester', 'password': 'mine'}, 'rootPassword': 'roots', 'login': 'sddm',
                'encrypt': True, 'diskPassword': 'a secret disk'}

        def run(plan):
            return subprocess.run([str(SCRIPTS / 'alvarium-install-system'), 'run', '--plan', '-', '--dry-run', '--fake-disk',
                                   json.dumps(disk)], input=json.dumps(plan), capture_output=True, text=True)
        result = run(plan)
        self.assertEqual(result.returncode, 0, result.stdout[-2000:] + result.stderr)
        self.assertIn('encryption_password', result.stdout)
        self.assertNotIn('a secret disk', result.stdout)
        self.assertNotIn('"splash"', result.stdout)
        for bad in ('', 'short', 'pässword-long', None):
            self.assertNotEqual(run({**plan, 'diskPassword': bad}).returncode, 0, bad)


class Defaults(unittest.TestCase):
    def test_sessions_hold_no_settings_for_one_monitor(self):
        for name in ('adult', 'child', 'welcome'):
            text = (ROOT / f'session/{name}.lua').read_text()
            self.assertEqual(text.count('hl.monitor('), 1, name)
            self.assertIn('scale    = "auto"', text)

    def test_everything_the_session_opens_by_default_is_installed(self):
        text = (ROOT / 'session/adult.lua').read_text()
        self.assertIn('local fileManager = "/opt/alvarium/scripts/file-explorer"', text)


class Environments(unittest.TestCase):
    def test_the_iso_copy_can_be_used(self):
        # mkarchiso leaves the copy's bin/pip without its executable bit.
        with tempfile.TemporaryDirectory() as home:
            target = Path(home) / '.venv-colors'
            (target / 'bin').mkdir(parents=True)
            (target / 'bin/python').symlink_to('/bin/echo')
            (target / 'bin/pip').write_text('#!/gone/bin/python\n')
            ran = []

            class Job:
                class paths:
                    venvs = Path(home)
                run = staticmethod(lambda command: ran.append(subprocess.run(command, check=True)))

            install.venv(Job, 'colors')
            self.assertEqual(len(ran), 1)


class Keyboard(unittest.TestCase):
    def test_hypr_config_takes_the_chosen_layout(self):
        text = install.generated_hypr_config(install_system.xkb('gr'))
        self.assertIn('kb_layout  = "us,gr"', text)
        self.assertIn('kb_options = "grp:alt_shift_toggle"', text)
        self.assertIn('kb_layout  = "us"', install.generated_hypr_config())

    def test_every_language_suggests_a_known_keyboard(self):
        for name, keyboard in install_system.LOCALES.values():
            self.assertIn(keyboard, install_system.KEYBOARDS, name)

    def test_every_console_keymap_exists(self):
        keymaps = Path('/usr/share/kbd/keymaps')
        if not keymaps.is_dir():
            self.skipTest('no kbd keymaps here')
        for _, _, _, _, console in install_system.KEYBOARDS.values():
            self.assertTrue(list(keymaps.rglob(f'{console}.map.gz')), console)

    def test_x11_keyboard_leaves_out_empty_values(self):
        text = install_system.x11_keyboard('gb')
        self.assertIn('Option "XkbLayout" "gb"', text)
        self.assertNotIn('XkbVariant', text)


class Releases(unittest.TestCase):
    def test_fetch_release_clones_the_tag(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = Path(folder)
            origin = folder / 'origin'
            subprocess.run(['git', 'init', '-q', origin], check=True)
            git = ['git', '-C', origin, '-c', 'user.name=t', '-c', 'user.email=t@t']
            (origin / 'version').write_text('one\n')
            subprocess.run(git + ['add', 'version'], check=True)
            subprocess.run(git + ['commit', '-qm', 'one'], check=True)
            subprocess.run(git + ['tag', 'v1.0'], check=True)
            (origin / 'version').write_text('two\n')
            subprocess.run(git + ['commit', '-qam', 'two'], check=True)
            saved = install_system.GITHUB_URL, install_system.RELEASE_STAGING
            install_system.GITHUB_URL, install_system.RELEASE_STAGING = str(origin), folder / 'staging'
            try:
                source = install_system.fetch_release(install_system.Job('copy', False), 'v1.0', False)
            finally:
                install_system.GITHUB_URL, install_system.RELEASE_STAGING = saved
            self.assertEqual((source / 'version').read_text(), 'one\n')
            self.assertTrue((source / '.git').is_dir())
            self.assertEqual(source, folder / 'staging/v1.0')
            # A second call reuses the clone the GitHub step made.
            install_system.RELEASE_STAGING = folder / 'staging'
            try:
                (source / 'marker').write_text('kept')
                again = install_system.fetch_release(install_system.Job('copy', False), 'v1.0', False)
            finally:
                install_system.RELEASE_STAGING = saved[1]
            self.assertTrue((again / 'marker').exists())

    def test_releases_are_listed_without_signing_in(self):
        asked = []

        def fetch(url):
            asked.append(url)
            return [
                {'tag_name': 'v1.0', 'name': 'Alvarium 1.0 · Agapanthus', 'published_at': '2027-01-01T00:00:00Z', 'prerelease': False},
                {'tag_name': 'v1.2', 'name': 'Alvarium 1.2 · Cactus', 'published_at': '2027-03-01T00:00:00Z', 'prerelease': True},
                {'tag_name': 'v1.1', 'name': 'Alvarium 1.1 · Begonia', 'published_at': '2027-02-01T00:00:00Z', 'prerelease': False},
                {'tag_name': 'v9', 'name': 'Draft', 'published_at': None, 'draft': True},
                {'tag_name': '../evil', 'name': 'Bad', 'published_at': '2027-04-01T00:00:00Z'},
            ]
        releases = install_system.list_releases(fetch)
        self.assertEqual(asked, [f'https://api.github.com/repos/{install_system.GITHUB_REPO}/releases?per_page=30'])
        self.assertEqual([item['tagName'] for item in releases], ['v1.2', 'v1.1', 'v1.0'])
        self.assertEqual([item['tagName'] for item in releases if item['isLatest']], ['v1.1'])
        self.assertTrue(releases[0]['isPrerelease'])
        self.assertEqual(releases[1]['name'], 'Alvarium 1.1 · Begonia')

    def test_release_names_are_checked(self):
        for bad in ('-v1', '../x', 'v1 2', '', 'a/b'):
            self.assertFalse(bad and install_system.RELEASE_TAG.match(bad) and '..' not in bad, bad)
        self.assertTrue(install_system.RELEASE_TAG.match('v2027.1'))


if __name__ == '__main__':
    unittest.main()
