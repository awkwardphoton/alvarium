"""Action routing tests use a fake bus: never contact a real device."""
import importlib.machinery
import importlib.util
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

class AdapterTests(unittest.TestCase):
    def setUp(self):
        from gi.repository import Gio
        loader=importlib.machinery.SourceFileLoader('connect_adapter',str(Path(__file__).parents[1]/'kde-connect'))
        spec=importlib.util.spec_from_loader(loader.name,loader)
        self.module=importlib.util.module_from_spec(spec)
        with patch.object(Gio,'bus_get_sync',return_value=Mock()): loader.exec_module(self.module)
        self.module.call=Mock(return_value=())
        self.device=dict(id='test',online=True,paired=True,ring=True,share=True)
        self.module.snapshot=lambda:dict(devices=[self.device])
    def test_ring_routes_only_after_validation(self):
        self.module.action(dict(action='ring',id='test'))
        self.assertEqual(self.module.call.call_args.args[-1],'ring')
        self.device['ring']=False
        with self.assertRaises(ValueError): self.module.action(dict(action='ring',id='test'))
        self.assertEqual(self.module.call.call_count,1)
    def test_share_only_local_files(self):
        with self.assertRaises(ValueError): self.module.action(dict(action='share',id='test',files=['https://example.org/a']))
        self.module.call.assert_not_called()
        with tempfile.NamedTemporaryFile() as file:
            self.module.action(dict(action='share',id='test',files=[Path(file.name).as_uri()]))
        self.assertEqual(self.module.call.call_args.args[2],'shareUrls')
    def test_missing_device_rejected(self):
        with self.assertRaises(ValueError): self.module.action(dict(action='ring',id='missing'))
        self.module.call.assert_not_called()
    def test_offline_pair_rejected(self):
        self.device['online']=False
        with self.assertRaises(ValueError): self.module.action(dict(action='pair',id='test'))
        self.module.call.assert_not_called()

if __name__=='__main__': unittest.main()
