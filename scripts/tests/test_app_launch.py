import importlib.machinery
import importlib.util
from pathlib import Path
import os
import subprocess
import tempfile
import unittest
from unittest.mock import patch

loader=importlib.machinery.SourceFileLoader('alvarium_launch',str(Path(__file__).parents[1]/'launch-alvarium-app'))
spec=importlib.util.spec_from_loader(loader.name,loader)
launch=importlib.util.module_from_spec(spec);loader.exec_module(launch)

class LaunchTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.env=patch.dict(os.environ,{'ALVARIUM_LAUNCH_LOG_DIR':self.temp.name,'HYPRLAND_INSTANCE_SIGNATURE':'test'})
        self.env.start()
        self.app=launch.Launcher('music')
        self.started=False;self.existing=True;self.fail_start=False;self.active='';self.commands=[]
    def tearDown(self):
        self.app.log.close();self.env.stop();self.temp.cleanup()
    def run_fake(self,cmd,**kwargs):
        self.commands.append(cmd)
        if cmd[:2]==['quickshell','ipc']:
            return subprocess.CompletedProcess(cmd,0 if self.existing or self.started else 1,'','IPC unavailable' if not self.existing and not self.started else '')
        if cmd[:2]==['quickshell','list']:
            value=f'Instance abc:\n  Process ID: 123\n  Config path: {self.app.config}\n' if self.existing or self.started else ''
            return subprocess.CompletedProcess(cmd,0,value,'')
        if cmd[:2]==['quickshell','--no-duplicate']:
            self.started=not self.fail_start
            return subprocess.CompletedProcess(cmd,255 if self.fail_start else 0,'','QML error' if self.fail_start else '')
        if cmd[:2]==['hyprctl','clients']:
            return subprocess.CompletedProcess(cmd,0,'[{"pid":123,"title":"Nebula Music Player","address":"0xabc","workspace":{"id":7}}]','')
        if cmd[:2]==['hyprctl','eval']:
            self.active='0xabc';return subprocess.CompletedProcess(cmd,0,'ok','')
        if cmd[:2]==['hyprctl','activewindow']:
            return subprocess.CompletedProcess(cmd,0,'{"address":"'+self.active+'"}','')
        return subprocess.CompletedProcess(cmd,0,'','')
    @patch.object(launch.shutil,'which',return_value='/usr/bin/hyprctl')
    def test_existing_app_is_explicitly_focused(self,_):
        with patch.object(launch.subprocess,'run',side_effect=self.run_fake):self.app.open([])
        self.assertEqual(self.active,'0xabc')
        self.assertFalse(self.started)
        self.assertTrue(any(cmd[:2]==['hyprctl','eval'] for cmd in self.commands))
    @patch.object(launch.shutil,'which',return_value='/usr/bin/hyprctl')
    def test_cold_start_waits_for_ipc_and_focus(self,_):
        self.existing=False
        with patch.object(launch.subprocess,'run',side_effect=self.run_fake):self.app.open([])
        self.assertTrue(self.started);self.assertEqual(self.active,'0xabc')
        self.assertGreaterEqual(sum(cmd[:2]==['quickshell','ipc'] for cmd in self.commands),2)
    def test_startup_failure_is_preserved_in_log(self):
        self.existing=False;self.fail_start=True
        with patch.object(launch.subprocess,'run',side_effect=self.run_fake):
            with self.assertRaises(launch.LaunchError):self.app.open([])
        self.assertIn('QML error',self.app.log_path.read_text())
    def test_gui_error_names_log(self):
        with patch.object(launch.shutil,'which',return_value='/usr/bin/notify-send'),patch.object(launch.subprocess,'run') as run:
            self.app.report(launch.LaunchError('Failed to start'))
        self.assertIn(str(self.app.log_path),run.call_args.args[0][-1])
    def test_config_match_does_not_select_another_instance(self):
        text=f'Instance wrong:\n Process ID: 9\n Config path: {launch.ROOT}/shell.qml\nInstance right:\n Process ID: 12\n Config path: {self.app.config}\n'
        self.assertEqual(launch.instance_pids(text,self.app.config),[12])
    def test_missing_file_is_a_launch_error(self):
        self.app.log.close();self.app=launch.Launcher('files')
        with self.assertRaises(launch.LaunchError):self.app.prepare(['/does-not-exist'])
    def test_file_url_arguments_are_preserved(self):
        self.app.log.close();self.app=launch.Launcher('files')
        path=Path(self.temp.name)/'folder with spaces';path.mkdir()
        self.assertEqual(self.app.prepare([path.as_uri()]),[path.as_uri()])

if __name__=='__main__':unittest.main()
