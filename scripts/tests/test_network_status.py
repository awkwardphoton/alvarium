import importlib.machinery
import pathlib
import unittest
from unittest.mock import patch

MODULE = pathlib.Path(__file__).resolve().parents[1] / 'network-status'
network = importlib.machinery.SourceFileLoader('alvarium_network_status', str(MODULE)).load_module()

class NetworkStatusTests(unittest.TestCase):
    def test_connection_icons(self):
        for connection_type, expected in [('802-11-wireless', 'wifi'),
                ('802-3-ethernet', 'settings_ethernet'), ('gsm', 'signal_cellular_alt'),
                ('cdma', 'signal_cellular_alt'), ('bluetooth', 'bluetooth_connected'),
                ('wireguard', 'vpn_lock'), ('bridge', 'settings_ethernet')]:
            with self.subTest(connection_type=connection_type):
                self.assertEqual(network.connection_kind(connection_type)[1], expected)

    def test_unknown_connection_is_generic(self):
        self.assertEqual(network.connection_kind('future-transport')[0:2], ('other', 'network_check'))

    def test_primary_connection_controls_transport(self):
        primary = network.ROOT + '/ActiveConnection/42'
        device = network.ROOT + '/Devices/9'
        def get_property(path, interface, name):
            return {'PrimaryConnection': primary, 'Type': 'gsm', 'Id': 'Mobile data',
                    'Devices': [device], 'Interface': 'wwan0'}[name]
        with patch.object(network, 'get_property', side_effect=get_property) as query:
            result = network.snapshot()
        self.assertEqual(result['kind'], 'cellular')
        self.assertEqual(result['interface'], 'wwan0')
        self.assertEqual(query.call_args_list[1].args[0], primary)

    def test_disconnected_does_not_query_missing_connection(self):
        with patch.object(network, 'get_property', return_value='/') as query:
            result = network.snapshot()
        self.assertFalse(result['connected'])
        query.assert_called_once()

    def test_virtual_connection_without_device(self):
        with patch.object(network, 'get_property', side_effect=[network.ROOT + '/ActiveConnection/1', 'wireguard', 'Tunnel', []]):
            result = network.snapshot()
        self.assertEqual(result['kind'], 'vpn')
        self.assertEqual(result['interface'], '')

if __name__ == '__main__':
    unittest.main()
