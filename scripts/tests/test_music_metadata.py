import hashlib
import importlib.util
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch, Mock
try:
    from PIL import Image
    import mutagen
except ImportError:
    raise unittest.SkipTest('needs the music venv: modules/music/.venv/bin/python (scripts/run-tests uses it)')

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('nebula_metadata',ROOT/'modules/music/metadata.py')
metadata = importlib.util.module_from_spec(spec); spec.loader.exec_module(metadata)

class MusicMetadataTests(unittest.TestCase):
    def test_tag_cover_backup_and_audio_preservation(self):
        with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ,{'XDG_DATA_HOME':folder+'/data'}):
            root=Path(folder); cover=root/'cover.png'; Image.new('RGB',(20,20),'blue').save(cover)
            for suffix in ('flac','mp3','m4a','ogg','opus','wav','aiff'):
                with self.subTest(format=suffix):
                    path=root/('sample.'+suffix)
                    subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i','sine=frequency=440:duration=0.2','-y',str(path)],check=True)
                    original=path.read_bytes()
                    def audio_hash(): return subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-map','0:a:0','-f','hash','-hash','sha256','-'])
                    before=audio_hash()
                    tags={'title':'New title','artist':'Test artist','album':'Test album','date':'2024','genre':'Rock','tracknumber':'2/8'}
                    result=metadata.save({'url':path.as_uri(),'tags':tags,'coverUrl':cover.as_uri()})
                    self.assertEqual(Path(result['backup']).read_bytes(),original)
                    self.assertEqual(audio_hash(),before)
                    audio=mutagen.File(path,easy=True)
                    if hasattr(audio.tags,'delall'): self.assertEqual(str(audio.tags['TIT2']),'New title')
                    else: self.assertEqual(audio['title'][0],'New title')
                    native=mutagen.File(path)
                    if suffix=='flac': self.assertEqual(len(native.pictures),1)
                    elif suffix=='m4a': self.assertTrue(native['covr'])
                    elif suffix in ('ogg','opus'): self.assertTrue(native['metadata_block_picture'])
                    else: self.assertTrue(native.tags.getall('APIC'))
                    metadata.save({'url':path.as_uri(),'tags':tags,'removeCover':True})
                    native=mutagen.File(path)
                    if suffix=='flac': self.assertEqual(len(native.pictures),0)
                    elif suffix=='m4a': self.assertNotIn('covr',native)
                    elif suffix in ('ogg','opus'): self.assertNotIn('metadata_block_picture',native)
                    else: self.assertEqual(native.tags.getall('APIC'),[])
                    self.assertEqual(audio_hash(),before)

    def test_cover_fetch_is_cached_before_save(self):
        with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ,{'XDG_CACHE_HOME':folder}), patch.object(metadata,'cover_bytes',return_value=(b'jpeg bytes',20,20)):
            result=metadata.fetch_cover({'coverUrl':'https://coverartarchive.org/release/test/front-500'})
            self.assertEqual(metadata.local_path(result['coverUrl']).read_bytes(),b'jpeg bytes')

    def test_invalid_track_number_leaves_file_untouched(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'audio.flac'; path.write_bytes(b'original')
            with self.assertRaises(ValueError): metadata.save({'url':path.as_uri(),'tags':{'tracknumber':'bad'}})
            self.assertEqual(path.read_bytes(),b'original')

    def test_failed_edit_leaves_file_untouched(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'audio.flac';path.write_bytes(b'invalid flac')
            with self.assertRaises(Exception): metadata.save({'url':path.as_uri(),'tags':{}})
            self.assertEqual(path.read_bytes(),b'invalid flac')
            self.assertEqual(list(Path(folder).glob('.nebula-tags-*')),[])

    def test_search_normalizes_recording_and_release(self):
        response=Mock();response.json.return_value={'recordings':[{'title':'Song','id':'recording','artist-credit':[{'name':'Artist'}],'releases':[{'id':'12345678-1234-1234-1234-123456789abc','title':'Album','date':'2020'}]}]}
        with patch.object(metadata.requests,'get',return_value=response) as get, patch.object(metadata.time,'sleep'):
            result=metadata.search({'title':'Song','artist':'Artist'})
        self.assertEqual(result['results'][0]['artist'],'Artist')
        self.assertEqual(result['results'][0]['album'],'Album')
        self.assertIn('front-500',result['results'][0]['coverUrl'])
        self.assertEqual(get.call_args.kwargs['params']['query'],'recording:"Song" AND artist:"Artist"')

    def test_bulk_preserves_individual_fields_and_unselected_shared_fields(self):
        with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ, {'XDG_DATA_HOME':folder+'/data'}):
            paths = [Path(folder)/('song'+str(i)+'.flac') for i in range(2)]
            originals = []
            for i,path in enumerate(paths):
                subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i','sine=duration=0.1','-y',str(path)],check=True)
                metadata.write_tags(path,dict(title='Song '+str(i),artist='Old',album='Album '+str(i),date='2001',genre='Rock',tracknumber=str(i+1)))
                originals.append(path.read_bytes())
            result = metadata.save_bulk({'urls':[p.as_uri() for p in paths], 'tags':{'artist':'New artist'}})
            for i,path in enumerate(paths):
                audio=mutagen.File(path,easy=True)
                self.assertEqual(audio['title'],['Song '+str(i)])
                self.assertEqual(audio['tracknumber'],[str(i+1)])
                self.assertEqual(audio['album'],['Album '+str(i)])
                self.assertEqual(audio['artist'],['New artist'])
                self.assertEqual((Path(result['backup'])/str(i)/path.name).read_bytes(),originals[i])
            before=[p.read_bytes() for p in paths]
            with patch.object(metadata,'write_tags',side_effect=[None,ValueError('write failed')]):
                with self.assertRaises(ValueError): metadata.save_bulk({'urls':[p.as_uri() for p in paths],'tags':{'genre':'Other'}})
            self.assertEqual([p.read_bytes() for p in paths],before)
            replace = metadata.os.replace
            calls = []
            def fail_second(source, target):
                calls.append(target)
                if len(calls) == 2: raise OSError('replacement failed')
                return replace(source, target)
            with patch.object(metadata.os, 'replace', side_effect=fail_second):
                with self.assertRaises(OSError): metadata.save_bulk({'urls':[p.as_uri() for p in paths], 'tags':{'genre':'Other'}})
            self.assertEqual([p.read_bytes() for p in paths],before)
            with self.assertRaises(ValueError): metadata.save_bulk({'urls':[paths[0].as_uri()], 'tags':{'title':'Overwrite'}})

if __name__=='__main__': unittest.main()
