import importlib.machinery
import importlib.util
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

loader = importlib.machinery.SourceFileLoader('alvarium_mpris_bridge', str(Path(__file__).resolve().parents[1] / 'mpris-bridge'))
spec = importlib.util.spec_from_loader(loader.name, loader)
mpris = importlib.util.module_from_spec(spec)
loader.exec_module(mpris)

class MprisBridgeTests(unittest.TestCase):
    def setUp(self):
        self.bridge = mpris.Bridge('Test', 'Test player', 'test.player')
        self.bridge.output = Mock()
        self.bridge.update({'url':'file:///a.flac', 'title':'Song', 'artist':'Artist', 'album':'Album',
                            'artUrl':'file:///cover.jpg', 'duration':60000, 'position':10000,
                            'CanPlay':True, 'CanPause':True, 'CanSeek':True})
        self.reply = Mock()

    def call(self, method, args=()):
        self.bridge.call(None,None,mpris.PATH,mpris.PLAYER,method,Mock(unpack=lambda:args),self.reply)

    def test_metadata_types_and_units(self):
        data = mpris.metadata(self.bridge.state)
        self.assertEqual(data['mpris:length'].unpack(),60000000)
        self.assertEqual(data['mpris:trackid'].get_type_string(),'o')
        self.assertEqual(data['xesam:artist'].unpack(),['Artist'])
        self.assertEqual(data['mpris:artUrl'].unpack(),'file:///cover.jpg')
        self.assertEqual(mpris.metadata({}),{})
        self.assertNotEqual(mpris.track_id('a'),mpris.track_id('b'))

    def test_seek_uses_milliseconds_in_qml(self):
        self.call('Seek',(1500000,))
        self.bridge.output.assert_called_once_with(command='Seek',value=1500)

    def test_set_position_rejects_stale_and_out_of_range(self):
        for args in [('/old',3000000),(mpris.track_id('file:///a.flac'),-1),(mpris.track_id('file:///a.flac'),70000000)]:
            self.call('SetPosition',args)
        self.bridge.output.assert_not_called()
        self.call('SetPosition',(mpris.track_id('file:///a.flac'),3000000))
        self.bridge.output.assert_called_once_with(command='SetPosition',value=3000)

    def test_disabled_transport_controls_are_ignored(self):
        self.call('Next')
        self.bridge.output.assert_not_called()
        self.call('Pause')
        self.bridge.output.assert_called_once_with(command='Pause')

    def test_property_validation(self):
        def set_value(name,value,signature):
            return self.bridge.set_property(None,None,mpris.PATH,mpris.PLAYER,name,mpris.GLib.Variant(signature,value))
        self.assertTrue(set_value('Volume',-1,'d'))
        self.bridge.output.assert_called_with(command='SetVolume',value=0)
        self.assertFalse(set_value('Rate',99,'d'))
        self.assertFalse(set_value('Shuffle',True,'b'))
        self.assertFalse(set_value('LoopStatus','Playlist','s'))
        self.assertTrue(set_value('LoopStatus','Track','s'))

    def test_position_and_seek_signal(self):
        self.bridge.connection = Mock()
        state = dict(self.bridge.state, position=20000)
        self.bridge.update(state)
        self.assertEqual(self.bridge.position(),20000000)
        signals = [call.args[3] for call in self.bridge.connection.emit_signal.call_args_list]
        self.assertIn('Seeked',signals)
        self.assertNotIn('Position',self.bridge.player_properties())

if __name__ == '__main__':
    unittest.main()
