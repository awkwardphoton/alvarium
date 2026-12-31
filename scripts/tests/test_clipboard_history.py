import importlib.machinery
import json
import os
import pathlib
import tempfile
import unittest
from unittest import mock

ROOT = pathlib.Path(__file__).resolve().parents[1]
history = importlib.machinery.SourceFileLoader('alvarium_clipboard_history', str(ROOT / 'clipboard-history')).load_module()


class ClipboardHistoryTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.folder = pathlib.Path(self.temporary.name)

    def entries(self):
        return history.listing(self.folder)

    def test_copies_are_kept_newest_first_and_a_repeat_moves_up(self):
        first = history.add(self.folder, 'text', b'hello', now=1)
        history.add(self.folder, 'image', b'\x89PNG...', now=2)
        self.assertEqual([entry['kind'] for entry in self.entries()], ['image', 'text'])
        self.assertEqual(history.add(self.folder, 'text', b'hello', now=3), first)
        self.assertEqual([entry['id'] for entry in self.entries()][0], first)
        self.assertEqual(len(self.entries()), 2)
        self.assertEqual(pathlib.Path(self.entries()[0]['path']).read_bytes(), b'hello')

    def test_blank_and_huge_copies_are_skipped(self):
        self.assertIsNone(history.add(self.folder, 'text', b'  \n'))
        self.assertIsNone(history.add(self.folder, 'text', b'x' * (history.MAX_BYTES + 1)))
        self.assertEqual(self.entries(), [])

    def test_pinned_entries_stay_first_and_survive_the_limit_and_clearing(self):
        pinned = history.add(self.folder, 'text', b'keep me', now=0)
        history.update(self.folder, pinned, lambda entries, entry: entry.update(pinned=True))
        for index in range(history.LIMIT + 5):
            history.add(self.folder, 'text', f'copy {index}'.encode(), now=index + 1)
        entries = self.entries()
        self.assertEqual(entries[0]['id'], pinned)
        self.assertEqual(len(entries), history.LIMIT + 1)
        self.assertEqual(entries[1]['text'], f'copy {history.LIMIT + 4}')
        # The dropped copies' files go too.
        self.assertEqual(len(list(self.folder.glob('*.txt'))), history.LIMIT + 1)
        history.clear(self.folder)
        self.assertEqual([entry['id'] for entry in self.entries()], [pinned])

    def test_delete_removes_the_entry_and_its_file(self):
        key = history.add(self.folder, 'image', b'png')
        history.update(self.folder, key, lambda entries, entry: 'remove')
        self.assertEqual(self.entries(), [])
        self.assertEqual(list(self.folder.glob('*.png')), [])

    def test_store_reads_by_type_and_never_keeps_secrets(self):
        def fake(types, data):
            return lambda *args: types.encode() if args == ('--list-types',) else data[args[1]]
        with mock.patch.object(history, 'paste', fake('text/plain;charset=utf-8\nTEXT', {'text/plain;charset=utf-8': b'note'})):
            self.assertIsNotNone(history.store(self.folder))
        with mock.patch.object(history, 'paste', fake('image/png\ntext/html', {'image/png': b'pixels'})):
            history.store(self.folder)
        with mock.patch.object(history, 'paste', fake('text/plain x-kde-passwordManagerHint', {'text/plain': b'hunter2'})):
            self.assertIsNone(history.store(self.folder))
        with mock.patch.dict(os.environ, {'CLIPBOARD_STATE': 'sensitive'}), \
                mock.patch.object(history, 'paste', fake('text/plain', {'text/plain': b'hunter2'})):
            self.assertIsNone(history.store(self.folder))
        self.assertEqual([(entry['kind'], pathlib.Path(entry['path']).read_bytes()) for entry in self.entries()],
                         [('image', b'pixels'), ('text', b'note')])
        self.assertNotIn('hunter2', json.dumps(self.entries()))


if __name__ == '__main__':
    unittest.main()
