#!/usr/bin/env python3
import importlib.util
from pathlib import Path
import tempfile
import json
import unittest

spec=importlib.util.spec_from_file_location('greeter_data',Path(__file__).resolve().parents[1]/'data.py')
data=importlib.util.module_from_spec(spec)
spec.loader.exec_module(data)

profile_spec=importlib.util.spec_from_file_location('greeter_profile',Path(__file__).resolve().parents[1]/'profile.py')
profile=importlib.util.module_from_spec(profile_spec)
profile_spec.loader.exec_module(profile)

class ProfileTests(unittest.TestCase):
    def test_source_default_and_saved_override(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);image=root/'photo with spaces.png';image.write_bytes(b'fixture')
            (root/'LockScreenStyle.qml').write_text('property string userImage: '+json.dumps(str(image))+'\nproperty string userName: "Jordan"')
            result=profile.configured_profile(root)
            self.assertEqual(result['image'],image);self.assertEqual(result['displayName'],'Jordan')
            (root/'settings.json').write_text(json.dumps({'lockscreen':{'userImage':image.as_uri(),'userName':'New name'}}))
            result=profile.configured_profile(root)
            self.assertEqual(result['image'],image);self.assertEqual(result['displayName'],'New name')
            (root/'settings.json').write_text(json.dumps({'lockscreen':{'userImage':''}}))
            self.assertIsNone(profile.configured_profile(root)['image'])
    def test_remote_avatar_is_not_fetched(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder)
            (root/'settings.json').write_text(json.dumps({'lockscreen':{'userImage':'https://example.com/image.png'}}))
            self.assertIsNone(profile.configured_profile(root)['image'])

class SessionTests(unittest.TestCase):
    def session(self,fields):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'fixture.desktop'
            path.write_text('[Desktop Entry]\nName=Fixture\n'+fields)
            return data.desktop_session(path)
    def test_wayland_environment_and_arguments(self):
        item=self.session('Exec=/usr/bin/true "argument with spaces"\nDesktopNames=Hyprland;\n')
        self.assertEqual(item['command'],['/usr/bin/dbus-run-session','--','/usr/bin/true','argument with spaces'])
        self.assertIn('XDG_SESSION_TYPE=wayland',item['environment'])
    def test_skip_hidden_missing_and_unexpanded_fields(self):
        for fields in ['Hidden=true\nExec=/usr/bin/true\n','Exec=not-a-real-alvarium-command\n','Exec=/usr/bin/true %f\n']:
            self.assertIsNone(self.session(fields))
    def test_no_shell_expansion(self):
        item=self.session('Exec=/usr/bin/true "$(touch /tmp/should-not-exist)"\n')
        self.assertEqual(item['command'][-1],'$(touch /tmp/should-not-exist)')
    def test_accounts_are_login_users(self):
        for user in data.accounts():
            self.assertNotEqual(user['name'],'root')
            self.assertTrue(user['name'])

if __name__=='__main__':unittest.main()
