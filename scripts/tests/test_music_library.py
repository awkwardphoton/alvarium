import json
import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[2]
module=runpy.run_path(str(ROOT/'scripts/music-library'))
scan=module['scan']

class MusicLibraryTests(unittest.TestCase):
    def probe(self,command,**kwargs):
        self.calls.append(command)
        return subprocess.CompletedProcess(command,0,json.dumps({'format':{'duration':'3.25','tags':{'title':Path(command[-1]).stem}},'streams':[{'codec_type':'audio'}]}),'')
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.base=Path(self.temp.name);self.music=self.base/'music';self.music.mkdir();self.calls=[]
        self.environment=patch.dict(os.environ,{'ALVARIUM_MUSIC_CACHE':str(self.base/'cache')});self.environment.start()
    def tearDown(self):self.environment.stop();self.temp.cleanup()
    def test_warm_cache_skips_probes_and_streams_snapshot_first(self):
        for name in ['a.mp3','b.flac']:(self.music/name).write_bytes(b'audio')
        with patch('subprocess.run',side_effect=self.probe):
            first=scan(self.music);self.assertEqual(len(self.calls),2);events=[]
            second=scan(self.music,events.append);self.assertEqual(len(self.calls),2)
        self.assertEqual(first['tracks'],second['tracks']);self.assertEqual(second['probed'],0)
        self.assertEqual(events[0]['type'],'library');self.assertEqual(len(events[0]['tracks']),2);self.assertTrue(events[0]['cached'])
    def test_changed_added_deleted_and_external_cover(self):
        a=self.music/'a.mp3';a.write_bytes(b'audio')
        with patch('subprocess.run',side_effect=self.probe):
            scan(self.music);a.write_bytes(b'changed audio');scan(self.music);self.assertEqual(len(self.calls),2)
            cover=self.music/'cover.jpg';cover.write_bytes(b'image');result=scan(self.music);self.assertEqual(len(self.calls),3);self.assertEqual(result['tracks'][0]['art'],cover.as_uri())
            (self.music/'b.mp3').write_bytes(b'new');a.unlink();result=scan(self.music)
            self.assertEqual(len(result['tracks']),1);self.assertTrue(result['tracks'][0]['url'].endswith('/b.mp3'))
            result=scan(self.music);self.assertEqual(result['probed'],0)
    def test_bad_file_does_not_hide_good_music(self):
        (self.music/'bad.mp3').write_bytes(b'bad');(self.music/'good.mp3').write_bytes(b'good')
        def probe(command,**kwargs):
            if command[-1].endswith('bad.mp3'):raise subprocess.CalledProcessError(1,command)
            return self.probe(command,**kwargs)
        with patch('subprocess.run',side_effect=probe):result=scan(self.music)
        self.assertEqual(len(result['tracks']),1);self.assertIn('1 unreadable',result['error'])
    def test_cache_is_scoped_to_folder_and_does_not_edit_audio(self):
        original=self.music/'original.mp3';original.write_bytes(b'untouched');other=self.base/'other';other.mkdir();events=[]
        before=original.stat()
        with patch('subprocess.run',side_effect=self.probe):scan(self.music);scan(other,events.append)
        self.assertEqual(events[0]['tracks'],[]);self.assertEqual(original.read_bytes(),b'untouched');self.assertEqual(original.stat().st_mtime_ns,before.st_mtime_ns)
    def test_unreadable_album_keeps_its_cached_tracks(self):
        album=self.music/'album';album.mkdir();(album/'one.mp3').write_bytes(b'audio')
        with patch('subprocess.run',side_effect=self.probe):scan(self.music)
        scandir=os.scandir
        def inaccessible(path):
            if Path(path)==album:raise PermissionError(str(path))
            return scandir(path)
        with patch('os.scandir',side_effect=inaccessible):result=scan(self.music)
        self.assertEqual(len(result['tracks']),1);self.assertIn('1 unreadable',result['error'])

    def test_failed_cover_extraction_keeps_playable_track(self):
        (self.music/'one.mp3').write_bytes(b'audio')
        def probe(command,**kwargs):
            if command[0]=='ffmpeg':raise subprocess.CalledProcessError(1,command)
            return subprocess.CompletedProcess(command,0,json.dumps({'format':{},'streams':[{'codec_type':'audio'},{'codec_type':'video','disposition':{'attached_pic':1}}]}),'')
        with patch('subprocess.run',side_effect=probe):result=scan(self.music)
        self.assertEqual(len(result['tracks']),1);self.assertEqual(result['tracks'][0]['art'],'')

    @unittest.skipUnless(__import__('shutil').which('ffmpeg') and __import__('shutil').which('ffprobe'),'FFmpeg is needed')
    def test_real_audio_probe_and_cached_cli_stream(self):
        path=self.music/'sample.wav'
        subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i','sine=frequency=440:duration=0.1','-metadata','title=Test song',str(path)],check=True)
        cold=scan(self.music);self.assertEqual(cold['tracks'][0]['title'],'Test song');self.assertGreater(cold['tracks'][0]['duration'],0)
        stream=subprocess.check_output([str(ROOT/'scripts/music-library'),str(self.music),'--stream'],text=True)
        events=[json.loads(line) for line in stream.splitlines()]
        self.assertTrue(events[0]['cached']);self.assertTrue(events[-1]['complete']);self.assertEqual(events[-1]['probed'],0)

if __name__=='__main__':unittest.main()
