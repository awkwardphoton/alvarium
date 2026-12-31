import runpy
import os
import tempfile
import unittest
from pathlib import Path

search = runpy.run_path(str(Path(__file__).resolve().parents[1]/'file-search'))['search']

class FileSearchTests(unittest.TestCase):
    def test_root_nested_hidden_and_links(self):
        with tempfile.TemporaryDirectory() as temp:
            base=Path(temp); root=base/'root'; root.mkdir(); nested=root/'nested'; nested.mkdir()
            (root/'Match.txt').write_text('one'); (nested/'match two.txt').write_text('two')
            (base/'match outside.txt').touch(); (root/'.match hidden').touch()
            (root/'.hidden').mkdir(); (root/'.hidden'/'match.txt').touch()
            (nested/'cycle').symlink_to(root, target_is_directory=True)
            (root/'external').symlink_to(base, target_is_directory=True)
            result=search(root.as_uri(),'MATCH')
            self.assertEqual({entry['relativePath'] for entry in result['entries']}, {'Match.txt','nested/match two.txt'})
            self.assertEqual(len(search(root.as_uri(),'match',hidden=True)['entries']),4)
            self.assertFalse(search(root.as_uri(),'')['entries'])
            self.assertEqual(len(search(nested.as_uri(),'match')['entries']),1)

    def test_limit_and_literal_matching(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp)
            for name in ('match one','match two','match three','literal[1].txt'): (root/name).touch()
            result=search(root.as_uri(),'match',limit=2)
            self.assertTrue(result['truncated']); self.assertEqual(len(result['entries']),2)
            self.assertEqual(len(search(root.as_uri(),'[1]')['entries']),1)

    def test_sort_columns_and_reverse(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name, size, modified in [('b.txt', 1, 100), ('a.zip', 8, 300), ('c.png', 3, 200)]:
                path = root/name; path.write_bytes(b'x' * size); os.utime(path,(modified,modified))
            def names(column, reverse=False):
                return [entry['fileName'] for entry in search(root.as_uri(),'.',sort_by=column,reverse=reverse)['entries']]
            self.assertEqual(names('name'),['a.zip','b.txt','c.png'])
            self.assertEqual(names('type'),['c.png','b.txt','a.zip'])
            self.assertEqual(names('size'),['a.zip','c.png','b.txt'])
            self.assertEqual(names('modified'),['a.zip','c.png','b.txt'])
            for column in ['name','type','size','modified']:
                self.assertEqual(names(column,True),list(reversed(names(column))))

if __name__ == '__main__': unittest.main()
