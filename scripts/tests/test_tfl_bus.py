import datetime
import importlib.machinery
import os
import pathlib
import tempfile
import time
import unittest
import urllib.error

ROOT = pathlib.Path(__file__).resolve().parents[1]
tfl = importlib.machinery.SourceFileLoader('alvarium_tfl_bus', str(ROOT / 'tfl-bus')).load_module()
NOW = datetime.datetime(2026, 11, 9, 8, 0, tzinfo=datetime.timezone.utc)


def arrival(line, destination, minutes):
    expected = NOW + datetime.timedelta(minutes=minutes)
    return {'lineName': line, 'destinationName': destination, 'expectedArrival': expected.strftime('%Y-%m-%dT%H:%M:%SZ'),
            'stationName': 'Oxford Circus Station  / Regent Street', 'platformName': 'RC', 'towards': 'Baker Street'}


class TflBusTests(unittest.TestCase):
    def setUp(self):
        self.fetch = tfl.fetch
        self.addCleanup(setattr, tfl, 'fetch', self.fetch)

    def test_arrivals_sort_soonest_first_and_drop_departed_buses(self):
        raw = [arrival('88', 'Parliament Hill', 12), arrival('139', 'Golders Green', 2), arrival('N3', 'Oxford Circus', -2)]
        tfl.fetch = lambda path: raw
        result = tfl.arrivals('490000173RC', NOW)
        self.assertEqual(result['stop'], {'id': '490000173RC', 'name': 'Oxford Circus Station', 'letter': 'RC', 'indicator': '', 'towards': 'Baker Street'})
        self.assertEqual([(row['line'], row['seconds']) for row in result['arrivals']], [('139', 120), ('88', 720)])

    def test_a_stop_with_no_buses_due_is_described_from_its_record(self):
        record = {'naptanId': '490000173RC', 'commonName': 'Oxford Circus Station', 'stopLetter': 'RC', 'smsCode': '71995',
                  'additionalProperties': [{'key': 'Towards', 'value': 'Marble Arch'}], 'lines': [{'name': 'N3'}, {'name': '12'}]}
        tfl.fetch = lambda path: [] if path.endswith('/Arrivals') else record
        result = tfl.arrivals('490000173RC', NOW)
        self.assertEqual(result['arrivals'], [])
        self.assertEqual((result['stop']['letter'], result['stop']['towards'], result['stop']['lines']), ('RC', 'Marble Arch', ['12', 'N3']))

    def test_search_describes_each_stop_in_one_detail_request(self):
        requests = []
        def fetch(path):
            requests.append(path)
            if path.endswith('/Route'):
                return []
            if path.startswith('/StopPoint/Search/'):
                return {'matches': [{'id': '490000173RC'}, {'id': 'HUBOXC'}, {'id': '490000173RG'}]}
            return [{'naptanId': '490000173RG', 'commonName': 'Oxford Circus', 'stopLetter': 'RG', 'lines': [{'name': '94'}]},
                    {'naptanId': '490000173RC', 'commonName': 'Oxford Circus', 'stopLetter': 'RC', 'lines': [{'name': 'N15'}, {'name': '159'}, {'name': '22'}]}]
        tfl.fetch = fetch
        stops = tfl.search('Oxford Circus')['stops']
        self.assertEqual([stop['letter'] for stop in stops], ['RC', 'RG'])
        self.assertEqual(stops[0]['lines'], ['22', '159', 'N15'])
        self.assertEqual(requests[1], '/StopPoint/490000173RC,490000173RG')
        self.assertIn('Oxford%20Circus', requests[0])

    def test_search_outside_london_lists_each_stop_of_an_area_with_its_routes(self):
        children = [{'naptanId': '210021002670', 'commonName': 'Elstree Studios', 'indicator': 'nr', 'modes': ['bus'], 'lines': [{'name': '292'}]},
                    {'naptanId': '210021004140', 'commonName': 'Elstree Studios', 'indicator': 'opp', 'modes': ['bus'], 'lines': [{'name': '292'}, {'name': '107'}]}]
        routes = {'210021002670': [{'lineId': '292', 'destinationName': 'Rossington Avenue'}],
                  '210021004140': [{'lineId': '292', 'destinationName': 'Colindale Superstores'}, {'lineId': '107', 'destinationName': 'New Barnet Station'},
                                   {'lineId': '292', 'destinationName': 'Night only', 'serviceType': 'Night'}]}
        def fetch(path):
            if path.startswith('/StopPoint/Search/'):
                return {'matches': [{'id': '210G985'}]}
            if path.endswith('/Route'):
                return routes[path.split('/')[2]]
            return [{'naptanId': '210G985', 'commonName': 'Elstree Studios', 'children': children}]
        tfl.fetch = fetch
        stops = tfl.search('Elstree Studios')['stops']
        self.assertEqual([(stop['id'], stop['indicator']) for stop in stops], [('210021002670', 'nr'), ('210021004140', 'opp')])
        self.assertEqual(stops[1]['routes'], [{'line': '107', 'destination': 'New Barnet Station'}, {'line': '292', 'destination': 'Colindale Superstores'}])

    def test_a_quiet_stop_outside_london_is_found_within_its_area(self):
        area = {'naptanId': '210G985', 'commonName': 'Elstree Studios', 'children': [
            {'naptanId': '210021004140', 'commonName': 'Elstree Studios', 'indicator': 'opp', 'lines': [{'name': '292'}]}]}
        tfl.fetch = lambda path: [] if path.endswith('/Arrivals') else area
        stop = tfl.arrivals('210021004140', NOW)['stop']
        self.assertEqual((stop['id'], stop['indicator'], stop['lines']), ('210021004140', 'opp', ['292']))

    def test_arrivals_keep_london_letters_apart_from_indicators(self):
        row = dict(arrival('292', 'Colindale', 4), platformName='opp', towards='', stationName='Elstree Studios')
        tfl.fetch = lambda path: [row]
        stop = tfl.arrivals('210021004140', NOW)['stop']
        self.assertEqual((stop['letter'], stop['indicator']), ('', 'opp'))

    def test_a_failed_fetch_falls_back_to_recent_arrivals(self):
        cache = tfl.CACHE
        self.addCleanup(setattr, tfl, 'CACHE', cache)
        with tempfile.TemporaryDirectory() as folder:
            tfl.CACHE = pathlib.Path(folder)
            # cached_arrivals counts down from the real clock, so the bus is due from now.
            due = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(minutes=4)
            tfl.fetch = lambda path: [dict(arrival('292', 'Colindale', 4), expectedArrival=due.strftime('%Y-%m-%dT%H:%M:%SZ'))]
            tfl.cached_arrivals('210021004140')
            # Older than the fresh cache, so the next call fetches again.
            past = time.time() - tfl.CACHE_SECONDS - 1
            os.utime(tfl.CACHE / '210021004140.json', (past, past))
            def limited(path):
                raise urllib.error.HTTPError(path, 429, 'Too Many Requests', {}, None)
            tfl.fetch = limited
            result = tfl.cached_arrivals('210021004140')
            self.assertTrue(result['stale'])
            self.assertEqual(result['arrivals'][0]['line'], '292')

    def test_null_strings_from_tfl_read_as_empty(self):
        row = dict(arrival('N263', 'Barnet', 3), platformName='null', towards='null')
        tfl.fetch = lambda path: [row]
        stop = tfl.arrivals('490013149Z2', NOW)['stop']
        self.assertEqual((stop['letter'], stop['indicator'], stop['towards']), ('', '', ''))


if __name__ == '__main__':
    unittest.main()
