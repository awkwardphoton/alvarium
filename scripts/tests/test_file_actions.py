import json
import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
module = runpy.run_path(str(ROOT/'scripts/file-actions'))
act = module['act']

def skip_without_trash(test, result):
    # GIO refuses to trash on tmpfs and other "system internal" mounts, as in containers.
    if 'Trashing on system internal mounts is not supported' in result:
        test.skipTest('this filesystem has no trash')


class FileActionTests(unittest.TestCase):
    def test_create_rename_duplicate_and_properties(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp); uri=root.as_uri()
            act('new-folder',{'folder':uri,'name':'Folder'})
            act('new-file',{'folder':uri,'name':'one.txt'})
            (root/'one.txt').write_text('content')
            result=act('rename',{'url':(root/'one.txt').as_uri(),'name':'two.txt'})
            self.assertFalse((root/'one.txt').exists()); self.assertEqual((root/'two.txt').read_text(),'content')
            act('duplicate',{'url':result['url']}); self.assertEqual((root/'two copy.txt').read_text(),'content')
            details=act('inspect',{'url':result['url']}); self.assertEqual(details['size'],7); self.assertEqual(details['name'],'two.txt')
            self.assertEqual(act('resolve',{'value':'Folder','base':uri})['url'],(root/'Folder').as_uri())
            for name in ('../escape','.', '..', 'two.txt'):
                with self.assertRaises(Exception): act('new-file',{'folder':uri,'name':name})
            with self.assertRaises(Exception): act('rename',{'url':result['url'],'name':'two copy.txt'})
            self.assertEqual((root/'two.txt').read_text(),'content')

    def test_paste_copy_move_and_preserve_symlinks(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp); src=root/'src'; dst=root/'dst'; src.mkdir();dst.mkdir()
            folder=src/'folder'; folder.mkdir(); (folder/'data').write_text('kept')
            (folder/'link').symlink_to('/tmp')
            urls=[folder.as_uri()]
            response=subprocess.CompletedProcess([],0,('\r\n'.join(urls)+'\r\n').encode())
            with patch('subprocess.run',return_value=response):
                act('paste',{'folder':dst.as_uri(),'urls':urls,'cut':False})
                self.assertTrue((dst/'folder'/'link').is_symlink()); self.assertTrue(folder.exists())
                with self.assertRaises(Exception): act('paste',{'folder':dst.as_uri()})
            moved=root/'moved'; moved.mkdir()
            with patch('subprocess.run',return_value=response): act('paste',{'folder':moved.as_uri(),'urls':urls,'cut':True})
            self.assertFalse(folder.exists()); self.assertTrue((moved/'folder'/'data').exists())
            with self.assertRaises(Exception): module['clone'](moved/'folder',moved/'folder'/'inside')

    def test_drop_and_pin_do_not_use_clipboard(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp); src=root/'source'; dst=root/'target'; src.mkdir(); dst.mkdir()
            item=src/'one.txt'; item.write_text('content')
            with patch('subprocess.run',side_effect=AssertionError('Must not read clipboard')):
                act('drop',{'folder':dst.as_uri(),'urls':[item.as_uri()],'cut':False})
                self.assertTrue(item.exists()); self.assertEqual((dst/'one.txt').read_text(),'content')
                with self.assertRaises(Exception): act('drop',{'folder':dst.as_uri(),'urls':[item.as_uri()],'cut':True})
                self.assertTrue(item.exists())
                (dst/'one.txt').unlink()
                act('drop',{'folder':dst.as_uri(),'urls':[item.as_uri()],'cut':True})
                self.assertFalse(item.exists()); self.assertTrue((dst/'one.txt').exists())
            places=act('pin-folders',{'urls':[src.as_uri(),src.as_uri()]})['places']
            self.assertEqual(len(places),1); self.assertEqual(places[0]['path'],str(src)); self.assertTrue(src.is_dir())
            with self.assertRaises(ValueError): act('pin-folders',{'urls':[(dst/'one.txt').as_uri()]})
            with self.assertRaises(ValueError): act('drop',{'folder':dst.as_uri(),'urls':['https://example.com/a']})

    def test_multiple_file_drop_and_nested_selection(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp); src=root/'src'; dst=root/'dst';src.mkdir();dst.mkdir()
            folder=src/'folder';folder.mkdir();(folder/'child').write_text('nested')
            other=src/'other';other.write_text('other')
            result=act('drop',{'folder':dst.as_uri(),'urls':[folder.as_uri(),(folder/'child').as_uri(),other.as_uri()],'cut':True})
            self.assertEqual(result['message'],'2 item(s) moved.')
            self.assertEqual((dst/'folder'/'child').read_text(),'nested');self.assertEqual((dst/'other').read_text(),'other')
            self.assertFalse(folder.exists());self.assertFalse(other.exists())

    def test_bulk_trash_is_recoverable(self):
        with tempfile.TemporaryDirectory(prefix='.trash-multi-test-',dir=ROOT) as temp:
            root=Path(temp);a=root/'a';b=root/'b';a.write_text('a');b.write_text('b')
            result=subprocess.check_output([str(ROOT/'scripts/file-actions'),'trash-many',json.dumps({'urls':[a.as_uri(),b.as_uri()]})],env=dict(os.environ,XDG_DATA_HOME=str(root/'data')),text=True)
            skip_without_trash(self,result)
            self.assertTrue(json.loads(result)['ok'],result);self.assertFalse(a.exists());self.assertFalse(b.exists())
            self.assertEqual(sorted(path.read_text() for path in (root/'data'/'Trash'/'files').iterdir()),['a','b'])

    def test_trash_is_recoverable(self):
        with tempfile.TemporaryDirectory(prefix=".trash-test-", dir=ROOT) as temp:
            root=Path(temp); source=root/'disposable.txt'; source.write_text('recover me')
            env=dict(os.environ,XDG_DATA_HOME=str(root/'data'))
            result=subprocess.check_output([str(ROOT/'scripts/file-actions'),'trash',json.dumps({'url':source.as_uri()})],env=env,text=True)
            skip_without_trash(self,result)
            self.assertTrue(json.loads(result)['ok'],result); self.assertFalse(source.exists())
            restored=list((root/'data'/'Trash'/'files').glob('*'))
            self.assertEqual(len(restored),1); self.assertEqual(restored[0].read_text(),'recover me')

if __name__ == '__main__': unittest.main()
