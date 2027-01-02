#!/usr/bin/env python3
"""alvarium-account against a fake /etc, with useradd and chpasswd recorded rather than run."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

HELPER = Path(__file__).resolve().parents[1] / 'alvarium-account'
PASSWD = """root:x:0:0::/root:/bin/bash
nobody:x:65534:65534:Kernel Overflow User:/:/usr/bin/nologin
jordan:x:1000:1000:Jordan:/home/jordan:/bin/bash
riley:x:1001:982::/home/riley:/bin/bash
service:x:1002:1002::/var/lib/service:/usr/bin/nologin
"""
GROUP = """wheel:x:998:jordan
audio:x:995:jordan
video:x:983:
input:x:992:jordan,riley
games:x:50:
"""


# As root the helper ignores the fake /etc and would create real accounts.
@unittest.skipIf(os.geteuid() == 0, 'alvarium-account changes the real system when run as root')
class AlvariumAccountTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        (self.root / 'etc').mkdir()
        (self.root / 'etc/passwd').write_text(PASSWD)
        (self.root / 'etc/group').write_text(GROUP)

    def tearDown(self):
        self.directory.cleanup()

    def helper(self, *arguments, stdin='', caller=None):
        env = dict(os.environ, ALVARIUM_ACCOUNT_ROOT=str(self.root), ALVARIUM_ACCOUNT_DRY_RUN='1')
        env.pop('PKEXEC_UID', None)
        if caller is not None:
            env['PKEXEC_UID'] = str(caller)
        return subprocess.run([str(HELPER), *arguments], input=stdin, text=True, capture_output=True, env=env)

    def commands(self):
        log = self.root / 'commands.log'
        return [json.loads(line)['command'] for line in log.read_text().splitlines()] if log.exists() else []

    def test_lists_only_people(self):
        listed = json.loads(self.helper('list').stdout)
        self.assertEqual([entry['user'] for entry in listed], ['jordan', 'riley'])
        self.assertEqual([entry['type'] for entry in listed], ['none', 'none'])
        self.assertTrue(listed[0]['admin'])
        self.assertFalse(listed[1]['admin'])

    def test_set_type_and_read_it_back(self):
        self.assertEqual(self.helper('set-type', 'riley', 'child').returncode, 0)
        self.assertEqual(self.helper('type', 'riley').stdout.strip(), 'child')
        self.assertEqual(self.helper('type', 'jordan').stdout.strip(), 'none')
        registry = json.loads((self.root / 'etc/alvarium/accounts.json').read_text())
        self.assertEqual(registry['accounts'], {'riley': {'type': 'child'}})

    def test_set_type_refuses_system_accounts(self):
        for user in ('root', 'service', 'nobody', 'ghost'):
            result = self.helper('set-type', user, 'adult')
            self.assertNotEqual(result.returncode, 0, user)
        self.assertFalse((self.root / 'etc/alvarium/accounts.json').exists())

    def test_create_child(self):
        result = self.helper('create', 'mia', '--full-name', 'Mia', '--type', 'child', stdin='secret\n')
        self.assertEqual(result.returncode, 0, result.stderr)
        useradd, chpasswd = self.commands()
        self.assertEqual(useradd[:2], ['useradd', '--create-home'])
        self.assertIn('audio,video,input,games', useradd)
        self.assertNotIn('wheel', ' '.join(useradd))
        self.assertEqual(useradd[-2:], ['--', 'mia'])
        self.assertEqual(chpasswd, ['chpasswd'])
        self.assertNotIn('secret', (self.root / 'commands.log').read_text(), 'the password never reaches a command line')
        self.assertEqual(self.helper('type', 'mia').stdout.strip(), 'child')

    def test_create_admin_adult(self):
        result = self.helper('create', 'sam', '--full-name', 'Sam', '--type', 'adult', '--admin', stdin='secret\n')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('audio,video,input,games,wheel', self.commands()[0])

    def test_create_refuses_bad_requests(self):
        cases = [
            (('create', 'Bad Name', '--type', 'child'), 'secret\n'),
            (('create', 'riley', '--type', 'child'), 'secret\n'),
            (('create', 'kid', '--type', 'child', '--admin'), 'secret\n'),
            (('create', 'kid', '--full-name', 'a:b', '--type', 'child'), 'secret\n'),
            (('create', 'kid', '--type', 'child'), 'abc\n'),
        ]
        for arguments, password in cases:
            self.assertNotEqual(self.helper(*arguments, stdin=password).returncode, 0, arguments)
        self.assertEqual(self.commands(), [])

    def test_restrict_self_only_once_and_only_yourself(self):
        self.assertNotEqual(self.helper('restrict-self').returncode, 0, 'needs pkexec')
        result = self.helper('restrict-self', caller=1001)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.helper('type', 'riley').stdout.strip(), 'child')
        self.assertEqual(self.helper('type', 'jordan').stdout.strip(), 'none')
        self.helper('set-type', 'jordan', 'adult')
        self.assertNotEqual(self.helper('restrict-self', caller=1000).returncode, 0, 'a typed account stays as it is')
        self.assertEqual(self.helper('type', 'jordan').stdout.strip(), 'adult')

    def session(self, user, choose=None, own_config=False):
        """Runs alvarium-session with a stand-in start-hyprland that records its config.
        On the Welcome screen it chooses `choose`, as the person would."""
        bin_dir = self.root / 'bin'
        bin_dir.mkdir(exist_ok=True)
        home = self.root / 'home' / user
        (home / '.config/hypr').mkdir(parents=True, exist_ok=True)
        if own_config:
            (home / '.config/hypr/hyprland.lua').write_text('-- mine')
        stand_in = bin_dir / 'start-hyprland'
        stand_in.write_text('#!/bin/sh\necho "$3" >> "$STARTS"\n'
                            'case "$3" in *welcome.lua) [ -n "$CHOOSE" ] && "$HELPER" set-type "$USER" "$CHOOSE";; esac\n')
        stand_in.chmod(0o755)
        starts = self.root / 'starts'
        starts.write_text('')
        env = dict(os.environ, ALVARIUM_ACCOUNT_ROOT=str(self.root), ALVARIUM_ACCOUNT_DRY_RUN='1', USER=user, LOGNAME=user,
                   HOME=str(home), XDG_CONFIG_HOME=str(home / '.config'), PATH=str(bin_dir) + ':' + os.environ['PATH'],
                   STARTS=str(starts), CHOOSE=choose or '', HELPER=str(HELPER))
        session = HELPER.parent / 'alvarium-session'
        subprocess.run([str(session)], env=env, check=True)
        return [Path(line).name for line in starts.read_text().split()]

    def test_session_follows_the_account_type(self):
        self.helper('set-type', 'riley', 'child')
        self.assertEqual(self.session('riley'), ['child.lua'])
        self.helper('set-type', 'jordan', 'adult')
        self.assertEqual(self.session('jordan'), ['adult.lua'])
        self.assertEqual(self.session('jordan', own_config=True), ['hyprland.lua'], 'an adult keeps their own config')

    def test_session_welcomes_new_accounts(self):
        self.assertEqual(self.session('riley', choose='child'), ['welcome.lua', 'child.lua'])
        self.assertEqual(self.session('jordan'), ['welcome.lua'], 'leaving without choosing ends the session')

    def test_types_from_before_the_rename_still_apply(self):
        (self.root / 'etc/strix').mkdir()
        (self.root / 'etc/strix/accounts.json').write_text(json.dumps({'version': 1, 'accounts': {'riley': {'type': 'child'}}}))
        self.assertEqual(self.helper('type', 'riley').stdout.strip(), 'child')
        self.helper('set-type', 'jordan', 'adult')
        registry = json.loads((self.root / 'etc/alvarium/accounts.json').read_text())
        self.assertEqual(registry['accounts']['riley']['type'], 'child', 'the first change carries the old types over')
        self.assertEqual(registry['accounts']['jordan']['type'], 'adult')

    def test_unreadable_registry_means_no_type(self):
        (self.root / 'etc/alvarium').mkdir()
        (self.root / 'etc/alvarium/accounts.json').write_text('not json')
        self.assertEqual(self.helper('type', 'riley').stdout.strip(), 'none')


if __name__ == '__main__':
    unittest.main()
