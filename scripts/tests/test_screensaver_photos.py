import importlib.machinery
import json
import pathlib
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

MODULE = pathlib.Path(__file__).resolve().parents[1] / 'screensaver-photos'
photos = importlib.machinery.SourceFileLoader('alvarium_screensaver_photos', str(MODULE)).load_module()


def album_page(items, token=None, name='Backdrops'):
    data = [None, items, token, ['ALBUM', name], None, 0]
    return ("<script>AF_initDataCallback({key: 'ds:0', hash: '1', data:[], sideChannel: {}});</script>"
            "<script>AF_initDataCallback({key: 'ds:1', hash: '2', data:%s, sideChannel: {}});</script>" % json.dumps(data))


def item(photo_id, width=4000, height=3000, taken=1365254154000, offset=3600000):
    return [photo_id, ['https://lh3.example/' + photo_id, width, height], taken, 'hash', offset]


class AlbumTests(unittest.TestCase):
    def test_reads_album_name_items_and_later_pages(self):
        page = album_page([item('a'), item('b', 1000, 2000)], token='next')
        responses = {('snAcKc', 'next'): [None, [item('c'), item('a')], None]}
        with patch.object(photos, 'fetch', return_value=('https://photos.google.com/share/X?key=SECRET', page.encode())), \
                patch.object(photos, 'rpc', side_effect=lambda rpc_id, arguments: responses[(rpc_id, arguments[1])]) as rpc:
            name, key, items = photos.read_album('https://photos.app.goo.gl/x')
        self.assertEqual((name, key), ('Backdrops', 'SECRET'))
        self.assertEqual(sorted(entry['id'] for entry in items), ['a', 'b', 'c'])
        self.assertEqual(rpc.call_args.args[1], ['ALBUM', 'next', None, 'SECRET'])
        b = next(entry for entry in items if entry['id'] == 'b')
        self.assertEqual((b['width'], b['height'], b['offset']), (1000, 2000, 3600000))

    def test_rejects_pages_without_an_album(self):
        with patch.object(photos, 'fetch', return_value=('https://photos.google.com/', b'<html></html>')):
            with self.assertRaises(RuntimeError):
                photos.read_album('https://photos.app.goo.gl/x')

    def test_coordinates_come_from_photo_info(self):
        info = [[None] * 9 + [[[516802639, -3154556], True, None, 2]]]
        with patch.object(photos, 'rpc', return_value=info):
            self.assertEqual(photos.photo_coordinates('a', 'key'), [51.6802639, -0.3154556])
        with patch.object(photos, 'rpc', return_value=[[None] * 9 + [None]]):
            self.assertIsNone(photos.photo_coordinates('a', 'key'))


class PlaceTests(unittest.TestCase):
    def test_place_names_use_the_town_and_country(self):
        self.assertEqual(photos.place_name({'town': 'Borehamwood', 'city': 'Hertsmere', 'county': 'Hertfordshire', 'country': 'United Kingdom'}),
                         'Borehamwood, United Kingdom')
        self.assertEqual(photos.place_name({'city': 'London', 'suburb': 'Camden', 'country': 'United Kingdom'}), 'London, United Kingdom')
        self.assertEqual(photos.place_name({'country': 'Iceland'}), 'Iceland')
        self.assertEqual(photos.place_name({}), '')


class FolderTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.directory.name)
        self.cache = patch.object(photos, 'CACHE', self.root / 'cache')
        self.cache.start()

    def tearDown(self):
        self.cache.stop()
        self.directory.cleanup()

    def write_photo(self, path, size, orientation=None, gps=None):
        image = Image.new('RGB', size)
        exif = Image.Exif()
        exif.get_ifd(0x8769)[36867] = '2021:08:14 10:20:30'
        if orientation:
            exif[274] = orientation
        if gps:
            exif.get_ifd(0x8825).update(gps)
        path.parent.mkdir(parents=True, exist_ok=True)
        image.save(path, exif=exif)

    def test_reads_rotation_date_and_gps(self):
        folder = self.root / 'Holiday'
        self.write_photo(folder / 'one.jpg', (400, 300), orientation=6,
                         gps={1: 'N', 2: (64.0, 8.0, 0.0), 3: 'W', 4: (21.0, 54.0, 0.0)})
        self.write_photo(folder / 'nested' / 'two.jpg', (400, 300))
        (folder / 'notes.txt').write_text('not a photo')
        found = photos.scan_folder(str(folder))
        self.assertEqual(len(found), 2)
        rotated = next(photo for photo in found if photo['source'].endswith('one.jpg'))
        self.assertEqual((rotated['width'], rotated['height'], rotated['date'], rotated['album']), (300, 400, '2021-08-14', 'Holiday'))
        self.assertAlmostEqual(rotated['coordinates'][0], 64.1333, places=3)
        self.assertAlmostEqual(rotated['coordinates'][1], -21.9, places=3)

    def test_listing_joins_album_and_folder_with_cached_places(self):
        folder = self.root / 'Mine'
        self.write_photo(folder / 'one.jpg', (300, 400), gps={1: 'N', 2: (51.0, 39.0, 0.0), 3: 'W', 4: (0.0, 16.0, 0.0)})
        photos.write_json(photos.CACHE / 'album.json', {'link': 'LINK', 'name': 'Backdrops', 'synced': 5, 'photos': {
            'a': {'url': 'https://lh3.example/a', 'width': 4000, 'height': 3000, 'date': '2013-04-06', 'coordinates': [51.65, -0.27]},
            'b': {'url': 'https://lh3.example/b', 'width': 3000, 'height': 4000, 'date': '2014-01-01'}}})
        photos.write_json(photos.CACHE / 'places.json', {'51.650,-0.270': 'Borehamwood, United Kingdom'})
        result = photos.listing('LINK', str(folder))
        self.assertEqual(result['album'], 'Backdrops')
        self.assertEqual([(photo['source'], photo.get('remote', False), photo['album'], photo['place']) for photo in result['photos']],
                         [('https://lh3.example/a', True, 'Backdrops', 'Borehamwood, United Kingdom'),
                          ('https://lh3.example/b', True, 'Backdrops', ''),
                          ((folder / 'one.jpg').as_uri(), False, 'Mine', '')])
        # A different link ignores the cached album.
        self.assertEqual(len(photos.listing('OTHER', '')['photos']), 0)

    def test_sync_stores_urls_and_reuses_known_locations(self):
        photos.write_json(photos.CACHE / 'album.json', {'link': 'LINK', 'name': 'Old', 'photos': {
            'a': {'url': 'https://lh3.example/old-a', 'width': 4000, 'height': 3000, 'date': '', 'coordinates': [1.0, 2.0]},
            'gone': {'url': 'https://lh3.example/gone', 'width': 1, 'height': 1, 'date': '', 'coordinates': None}}})
        (photos.CACHE / 'album').mkdir()
        items = [photos.album_item(item('a')), photos.album_item(item('b', 1000, 2000, taken=1365254154000, offset=-50400000))]
        with patch.object(photos, 'read_album', return_value=('Backdrops', 'KEY', items)), \
                patch.object(photos, 'photo_coordinates', return_value=None) as coordinates, \
                patch.object(photos, 'fetch') as fetch, \
                patch.object(photos.Places, 'lookup', return_value='') as lookup:
            self.assertEqual(photos.sync('LINK', ''), 0)
        fetch.assert_not_called()
        coordinates.assert_called_once_with('b', 'KEY')
        index = json.loads((photos.CACHE / 'album.json').read_text())
        self.assertEqual(index['name'], 'Backdrops')
        self.assertEqual(sorted(index['photos']), ['a', 'b'])
        self.assertEqual(index['photos']['a']['url'], 'https://lh3.example/a')
        self.assertEqual(index['photos']['a']['coordinates'], [1.0, 2.0])
        # Taken at 13:15 UTC in a timezone fourteen hours behind, so the photo's own date is the 5th.
        self.assertEqual(index['photos']['b']['date'], '2013-04-05')
        self.assertFalse((photos.CACHE / 'album').exists())
        self.assertTrue(lookup.called)


if __name__ == '__main__':
    unittest.main()
