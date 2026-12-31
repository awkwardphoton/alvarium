import importlib.machinery
import json
import pathlib
import tempfile
import unittest

MODULE = pathlib.Path(__file__).resolve().parents[1] / 'lyrics'
lyrics = importlib.machinery.SourceFileLoader('alvarium_lyrics', str(MODULE)).load_module()

SYNCED = '[00:12.34]First line\n[00:15.00]Second line\n[00:18.5]\n[01:02.123]Third'


class ParseLrcTests(unittest.TestCase):
    def test_timestamps_become_milliseconds(self):
        self.assertEqual(lyrics.parse_lrc(SYNCED), [
            {'time_ms': 12340, 'text': 'First line'},
            {'time_ms': 15000, 'text': 'Second line'},
            {'time_ms': 18500, 'text': ''},
            {'time_ms': 62123, 'text': 'Third'}])

    def test_repeated_timestamps_and_ordering(self):
        parsed = lyrics.parse_lrc('[00:30.00][00:10.00]Chorus\n[00:20.00]Verse')
        self.assertEqual([(line['time_ms'], line['text']) for line in parsed],
                         [(10000, 'Chorus'), (20000, 'Verse'), (30000, 'Chorus')])

    def test_metadata_is_skipped_and_offset_applied(self):
        parsed = lyrics.parse_lrc('[ar:Someone]\n[ti:Song]\n[offset:+500]\n[00:01.00]Early\n[00:10.00]Later')
        self.assertEqual(parsed, [{'time_ms': 500, 'text': 'Early'}, {'time_ms': 9500, 'text': 'Later'}])

    def test_negative_offset_and_word_timing(self):
        parsed = lyrics.parse_lrc('[offset:-250]\n[00:02.00]<00:02.00>Hello <00:02.50>world')
        self.assertEqual(parsed, [{'time_ms': 2250, 'text': 'Hello world'}])

    def test_empty_and_plain_text(self):
        self.assertEqual(lyrics.parse_lrc(''), [])
        self.assertEqual(lyrics.parse_lrc(None), [])
        self.assertEqual(lyrics.parse_lrc('no timestamps here'), [])


class CleanTitleTests(unittest.TestCase):
    def test_youtube_decorations(self):
        cases = {
            'Times Like These (Official Video)': 'Times Like These',
            'Times Like These [Lyrics]': 'Times Like These',
            'Times Like These (Official Music Video) [HD]': 'Times Like These',
            'Song (Lyric Video)': 'Song',
            'Song (Visualizer)': 'Song',
            'Song (Remastered 2011)': 'Song',
            'Song (feat. Someone)': 'Song',
            'Song [ft. Someone Else]': 'Song',
            'Song ft. Someone': 'Song',
            'Song feat. A & B': 'Song',
        }
        for raw, expected in cases.items():
            with self.subTest(raw=raw):
                self.assertEqual(lyrics.clean_title(raw), expected)

    def test_meaningful_brackets_stay(self):
        self.assertEqual(lyrics.clean_title('Song (Live)'), 'Song (Live)')
        self.assertEqual(lyrics.clean_title('Song (Acoustic Version)'), 'Song (Acoustic Version)')
        self.assertEqual(lyrics.clean_title('Song (Remix)'), 'Song (Remix)')

    def test_artist_prefix_is_removed(self):
        self.assertEqual(lyrics.clean_title('Foo Fighters - Times Like These (Official Video)', 'Foo Fighters'),
                         'Times Like These')
        self.assertEqual(lyrics.clean_title('Foo Fighters - Everlong', 'Foo Fighters - Topic'), 'Everlong')
        # A title that merely starts with the artist's name keeps it.
        self.assertEqual(lyrics.clean_title('Queen of Hearts', 'Queen'), 'Queen of Hearts')

    def test_artist_cleaning(self):
        self.assertEqual(lyrics.clean_artist('Foo Fighters - Topic'), 'Foo Fighters')
        self.assertEqual(lyrics.clean_artist('FooFightersVEVO'), 'FooFighters')
        self.assertEqual(lyrics.clean_artist('Calvin Harris ft. Dua Lipa'), 'Calvin Harris')
        self.assertEqual(lyrics.primary_artist('Calvin Harris, Dua Lipa'), 'Calvin Harris')
        self.assertEqual(lyrics.primary_artist('Simon & Garfunkel'), 'Simon')
        self.assertEqual(lyrics.primary_artist(''), '')


def record(**fields):
    base = {'id': 1, 'trackName': 'Song', 'artistName': 'Artist', 'albumName': 'Album', 'duration': 200,
            'instrumental': False, 'plainLyrics': 'Hello\nWorld', 'syncedLyrics': '[00:01.00]Hello\n[00:02.00]World'}
    base.update(fields)
    return base


class LookUpTests(unittest.TestCase):
    def test_exact_get_is_used_first(self):
        calls = []

        def fetch(path, params):
            calls.append((path, params))
            return record()
        result = lyrics.look_up('Song (Official Video)', 'Artist - Topic', 'Album', 199.6, fetch)
        self.assertEqual(calls[0], ('get', {'track_name': 'Song', 'artist_name': 'Artist', 'album_name': 'Album',
                                            'duration': 200}))
        self.assertTrue(result['ok'] and result['synced'])
        self.assertEqual(result['lines'], [{'time_ms': 1000, 'text': 'Hello'}, {'time_ms': 2000, 'text': 'World'}])

    def test_search_fallback_prefers_synced_and_matching_length(self):
        def fetch(path, params):
            if path == 'get':
                return None
            return [record(id=1, syncedLyrics='', duration=200),
                    record(id=2, duration=320),
                    record(id=3, duration=201)]
        result = lyrics.look_up('Song', 'Artist', '', 200, fetch)
        self.assertEqual(result['source']['id'], 3)

    def test_plain_lyrics_when_nothing_is_synced(self):
        def fetch(path, params):
            return None if path == 'get' else [record(syncedLyrics=None)]
        result = lyrics.look_up('Song', 'Artist', '', 0, fetch)
        self.assertTrue(result['ok'])
        self.assertFalse(result['synced'])
        self.assertEqual(result['plain'], 'Hello\nWorld')

    def test_miss(self):
        result = lyrics.look_up('Nothing', 'Nobody', '', 100, lambda path, params: None if path == 'get' else [])
        self.assertEqual(result, lyrics.MISS)


class CacheTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)

    def counting_fetch(self, response):
        self.calls = 0

        def fetch(path, params):
            self.calls += 1
            return response(path)
        return fetch

    def test_hits_are_cached(self):
        fetch = self.counting_fetch(lambda path: record())
        first = lyrics.lyrics('Song', 'Artist', 'Album', 200, self.directory.name, fetch=fetch)
        calls = self.calls
        second = lyrics.lyrics('Song [Lyrics]', 'Artist - Topic', 'Album', 200.2, self.directory.name, fetch=fetch)
        self.assertEqual(self.calls, calls)
        self.assertTrue(second['cached'])
        self.assertEqual(first['lines'], second['lines'])

    def test_misses_are_cached_until_they_expire(self):
        fetch = self.counting_fetch(lambda path: None if path == 'get' else [])
        lyrics.lyrics('Nothing', 'Nobody', '', 100, self.directory.name, fetch=fetch)
        calls = self.calls
        self.assertFalse(lyrics.lyrics('Nothing', 'Nobody', '', 100, self.directory.name, fetch=fetch)['ok'])
        self.assertEqual(self.calls, calls)
        key = lyrics.cache_key('Nothing', 'Nobody', 100)
        self.assertIsNotNone(lyrics.read_cache(self.directory.name, key))
        self.assertIsNone(lyrics.read_cache(self.directory.name, key, now=10 ** 12))

    def test_network_errors_are_not_cached(self):
        def offline(path, params):
            raise OSError('offline')
        result = lyrics.lyrics('Song', 'Artist', '', 200, self.directory.name, fetch=offline)
        self.assertFalse(result['ok'])
        self.assertIn('offline', result['error'])
        self.assertEqual(list(pathlib.Path(self.directory.name).iterdir()), [])

    def test_corrupt_cache_is_ignored(self):
        key = lyrics.cache_key('Song', 'Artist', 200)
        (pathlib.Path(self.directory.name) / f'{key}.json').write_text('{not json')
        fetch = self.counting_fetch(lambda path: record())
        self.assertTrue(lyrics.lyrics('Song', 'Artist', '', 200, self.directory.name, fetch=fetch)['ok'])
        entry = json.loads((pathlib.Path(self.directory.name) / f'{key}.json').read_text())
        self.assertTrue(entry['result']['ok'])


if __name__ == '__main__':
    unittest.main()
