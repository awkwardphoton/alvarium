import importlib.machinery
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from PIL import Image
loader=importlib.machinery.SourceFileLoader('thumbnails',str(Path(__file__).parents[1]/'file-thumbnails'))
spec=importlib.util.spec_from_loader(loader.name,loader);thumb=importlib.util.module_from_spec(spec);loader.exec_module(thumb)

class ThumbnailTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.root=Path(self.temp.name);self.cache=self.root/'cache'
    def tearDown(self):self.temp.cleanup()
    def test_images_cache_and_invalidation(self):
        source=self.root/'picture with spaces.png';Image.new('RGB',(800,400),'red').save(source)
        uri=thumb.generate(source.as_uri(),self.cache);cached=thumb.local_path(uri)
        with Image.open(cached) as result:
            self.assertEqual(result.size,(256,128));self.assertEqual(result.info['Thumb::URI'],source.as_uri())
        written=cached.stat().st_mtime_ns
        self.assertEqual(thumb.generate(source.as_uri(),self.cache),uri);self.assertEqual(cached.stat().st_mtime_ns,written)
        Image.new('RGB',(400,800),'blue').save(source)
        thumb.generate(source.as_uri(),self.cache)
        with Image.open(cached) as result:self.assertEqual(result.size,(128,256));self.assertEqual(result.getpixel((50,50))[:3],(0,0,255))
    def test_rejects_remote_and_directories(self):
        for uri in ['https://example.com/image.png',self.root.as_uri()]:
            with self.assertRaises(ValueError):thumb.generate(uri,self.cache)
    def test_unsupported_files_have_no_thumbnail(self):
        source=self.root/'note.txt';source.write_text('hello')
        self.assertEqual(thumb.generate(source.as_uri(),self.cache),'')
    @unittest.skipUnless(shutil.which('ffmpeg'),'ffmpeg unavailable')
    def test_short_video(self):
        source=self.root/'clip.mp4'
        subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i','color=blue:s=160x90:d=0.3','-threads','1',str(source)],check=True)
        uri=thumb.generate(source.as_uri(),self.cache)
        self.assertTrue(uri)
        with Image.open(thumb.local_path(uri)) as result:self.assertLessEqual(max(result.size),256)
    @unittest.skipUnless(shutil.which('pdftoppm'),'Poppler unavailable')
    def test_pdf(self):
        source=self.root/'page.pdf';Image.new('RGB',(300,450),'green').save(source,'PDF')
        self.assertTrue(thumb.generate(source.as_uri(),self.cache))

if __name__=='__main__':unittest.main()
