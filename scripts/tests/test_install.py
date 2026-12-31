"""scripts/install (the terminal installer) and scripts/backup-state."""
import importlib.machinery
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parents[2]


def load(name):
    loader = importlib.machinery.SourceFileLoader(name.replace('-', '_'), str(ROOT / 'scripts' / name))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


install = load('install')


def installer(prefix, dry_run=False):
    args = SimpleNamespace(dry_run=dry_run, prefix=prefix, no_sudo=False, yes=True)
    return install.Installer(args)


class Placing(unittest.TestCase):
    def test_writes_then_leaves_alone_then_backs_up(self):
        with tempfile.TemporaryDirectory() as directory:
            job = installer(directory)
            target = Path(directory) / 'a/b.conf'
            job.place(target, 'one\n')
            self.assertEqual(target.read_text(), 'one\n')
            job.place(target, 'one\n')
            self.assertEqual(list(target.parent.glob('*.alvarium-backup-*')), [])
            job.place(target, 'two\n')
            self.assertEqual(target.read_text(), 'two\n')
            self.assertEqual([path.read_text() for path in target.parent.glob('*.alvarium-backup-*')], ['one\n'])

    def test_dry_run_writes_nothing(self):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / 'x.conf'
            installer(directory, dry_run=True).place(target, 'data')
            self.assertFalse(target.exists())

    def test_prefix_keeps_sudo_to_a_description(self):
        with tempfile.TemporaryDirectory() as directory:
            job = installer(directory)
            self.assertTrue(job.no_sudo)
            job.sudo(['false'])  # would raise if it ran

    def test_kitty_points_at_this_checkout(self):
        with tempfile.TemporaryDirectory() as directory:
            job = installer(directory)
            install.kitty(job)
            text = (Path(directory) / '.config/kitty/kitty.conf').read_text()
            self.assertIn(f'include {ROOT}/integrations/kitty/colors.conf', text)
            self.assertNotIn('@ALVARIUM_ROOT@', text)


class Parts(unittest.TestCase):
    def test_unknown_parts_are_refused(self):
        self.assertEqual(install.parse_parts('sddm,cast', True), {'sddm': True, 'cast': True})
        with self.assertRaises(SystemExit):
            install.parse_parts('sdm', True)

    def test_boot_path_parts_are_off_by_default(self):
        for part in ('sddm', 'greeter', 'plymouth'):
            default, _, _, sudo, boot = install.PARTS[part]
            self.assertFalse(default, part)
            self.assertTrue(sudo and boot, part)


class Restoring(unittest.TestCase):
    def test_restores_home_files_privately_and_test_prefix_spares_the_checkout(self):
        with tempfile.TemporaryDirectory() as directory:
            base = Path(directory)
            archive = base / 'state.tar.gz'
            source = base / 'source'
            (source / 'home/.local/state/alvarium/jellyfin').mkdir(parents=True)
            (source / 'home/.local/state/alvarium/jellyfin/token-x').write_text('secret\n')
            (source / 'alvarium').mkdir()
            (source / 'alvarium/settings.json').write_text('{}\n')
            with tarfile.open(archive, 'w:gz') as tar:
                tar.add(source / 'home', arcname='home')
                tar.add(source / 'alvarium', arcname='alvarium')
            prefix = base / 'prefix'
            install.restore(installer(str(prefix)), archive)
            token = prefix / '.local/state/alvarium/jellyfin/token-x'
            self.assertEqual(token.read_text(), 'secret\n')
            self.assertEqual(token.stat().st_mode & 0o777, 0o600)
            self.assertEqual((prefix / '.local/state/alvarium').stat().st_mode & 0o777, 0o700)
            self.assertTrue((prefix / 'alvarium-checkout/settings.json').is_file())


class Backup(unittest.TestCase):
    def test_backup_is_private_and_skips_rebuildable_folders(self):
        with tempfile.TemporaryDirectory() as home:
            Path(home, '.local/share/alvarium/muse/venv/bin').mkdir(parents=True)
            Path(home, '.local/share/alvarium/muse/venv/bin/python').write_text('')
            Path(home, '.local/share/alvarium/clipboard').mkdir(parents=True)
            Path(home, '.local/share/alvarium/clipboard/1.txt').write_text('hi')
            target = Path(home, 'out.tar.gz')
            subprocess.run([sys.executable, str(ROOT / 'scripts/backup-state'), str(target)], check=True,
                           capture_output=True, env={**os.environ, 'HOME': home})
            self.assertEqual(target.stat().st_mode & 0o777, 0o600)
            with tarfile.open(target) as tar:
                names = tar.getnames()
            self.assertIn('home/.local/share/alvarium/clipboard/1.txt', names)
            self.assertFalse(any('muse/venv' in name for name in names))


if __name__ == '__main__':
    unittest.main()
