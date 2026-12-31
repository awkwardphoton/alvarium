#!/usr/bin/env python3
"""scripts/kids-book: syllables, where words are on a page, following a
child reading, and books of each kind opened end to end."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
import zipfile
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader

HERE = Path(__file__).resolve().parent
HELPER = HERE.parent / 'kids-book'
loader = SourceFileLoader('kids_book', str(HELPER))
book = module_from_spec(spec_from_loader('kids_book', loader))
loader.exec_module(book)
sys.path.insert(0, str(HERE))
import make_test_book  # noqa: E402


class SyllableTest(unittest.TestCase):
    def test_words(self):
        expected = {
            'rabbit': 'rab|bit', 'siren': 'si|ren', 'basket': 'bas|ket', 'table': 'ta|ble', 'bubbles': 'bub|bles',
            'monster': 'mon|ster', 'children': 'chil|dren', 'chicken': 'chick|en', 'peaceful': 'peace|ful',
            'make': 'make', 'jumped': 'jumped', 'boxes': 'box|es', 'breakfast': 'break|fast', 'cat': 'cat',
            'happy': 'hap|py', 'mother': 'mo|ther',
        }
        for word, parts in expected.items():
            self.assertEqual('|'.join(book.syllables(word)), parts, word)

    def test_keeps_letters_and_drops_punctuation(self):
        self.assertEqual(book.syllables('"Rabbit,'), ['Rab', 'bit'])
        self.assertEqual(book.syllables("don't"), ["don't"])
        self.assertEqual(book.syllables('Siro-Drone'), ['Si', 'ro-', 'Drone'])


class NormaliseTest(unittest.TestCase):
    def test_said_forms(self):
        self.assertEqual(book.normalise('“Now,'), 'now')
        self.assertEqual(book.normalise('Don’t'), "don't")
        self.assertEqual(book.normalise('5'), 'five')
        self.assertEqual(book.normalise('42'), 'forty two')
        self.assertEqual(book.normalise('—'), '')


class LayoutTest(unittest.TestCase):
    LAYOUT = """<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml"><body><doc>
<page width="800" height="500"><flow>
<block><line><word xMin="60" yMin="80" xMax="120" yMax="110">Hello</word><word xMin="130" yMin="80" xMax="200" yMax="110">there</word></line></block>
<block><line><word xMin="60" yMin="300" xMax="120" yMax="330">Next</word><word xMin="130" yMin="300" xMax="200" yMax="330">bit.</word></line></block>
</flow></page></doc></body></html>"""

    def test_boxes_and_sentences(self):
        words = book.finish(book.words_from_layout(self.LAYOUT))
        self.assertEqual([word['t'] for word in words], ['Hello', 'there', 'Next', 'bit.'])
        self.assertAlmostEqual(words[0]['x'], 60 / 800)
        self.assertAlmostEqual(words[0]['h'], 30 / 500)
        # A new block starts a new sentence, even with no full stop.
        self.assertEqual([word['s'] for word in words], [0, 0, 1, 1])

    def test_titles_dont_end_sentences(self):
        words = book.finish([{'t': text} for text in 'Mrs. Large sat. Dr. Bell came.'.split()])
        self.assertEqual([word['s'] for word in words], [0, 0, 0, 1, 1, 1])

    def test_empty_words_redone_once_tesseract_is_installed(self):
        folder = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, folder)
        (folder / 'words-0.json').write_text(json.dumps({'version': book.WORDS_VERSION, 'words': []}))

        class Scan:
            pages = 1

            def page(self, index, folder):
                return {'image': '', 'flow': False}

            def words(self, index, page):
                return [{'t': 'Hello', 'x': 0, 'y': 0, 'w': 0.1, 'h': 0.1}]
        helper = book.Helper.__new__(book.Helper)
        original = book.shutil.which
        book.shutil.which = lambda name: '/usr/bin/' + name
        try:
            page = helper.page(Scan(), 'scan.pdf', folder, 0)
        finally:
            book.shutil.which = original
        self.assertEqual([word['t'] for word in page['words']], ['Hello'])

    def test_tesseract_drops_picture_noise(self):
        header = 'level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext'
        rows = [
            '5\t1\t1\t1\t1\t1\t10\t10\t50\t20\t96\tThe',
            '5\t1\t1\t1\t1\t2\t70\t10\t50\t20\t91\tcat',
            '5\t1\t2\t1\t1\t1\t400\t300\t20\t20\t40\tWw',     # unsure
            '5\t1\t3\t1\t1\t1\t500\t300\t20\t20\t88\t~%&',    # no letters
            '5\t1\t4\t1\t1\t1\t600\t300\t10\t20\t70\tx',      # stray letter
        ]
        words = book.words_from_tesseract('\n'.join([header] + rows), 1000, 500)
        self.assertEqual([word['t'] for word in words], ['The', 'cat'])
        self.assertAlmostEqual(words[1]['x'], 0.07)


class FollowerTest(unittest.TestCase):
    WORDS = 'That night at home, Vivi watched Bubbles swim.'.split()

    def events(self, follower, heard, final=False):
        return [(event['event'], event['index']) for event in follower.hear(heard.split(), final)]

    def test_follows_partials_without_going_back(self):
        follower = book.Follower(self.WORDS)
        self.assertEqual(self.events(follower, 'that'), [('read', 0)])
        self.assertEqual(self.events(follower, 'that night'), [('read', 1)])
        # The recogniser changes its mind: nothing is taken back.
        self.assertEqual(self.events(follower, 'that'), [])
        self.assertEqual(self.events(follower, 'that night at home', True), [('read', 2), ('read', 3)])
        # The next utterance carries on from there.
        self.assertEqual(self.events(follower, 'vivi'), [('read', 4)])

    def test_skips_and_near_misses(self):
        follower = book.Follower(self.WORDS)
        self.assertEqual(self.events(follower, 'that at', True), [('read', 0), ('missed', 1), ('read', 2)])
        self.assertEqual(self.events(follower, 'homes', True), [('read', 3)])

    def test_unknown_words(self):
        # A name the model doesn't know counts when it's that word's turn.
        follower = book.Follower(self.WORDS, start=4, known=lambda word: word != 'vivi')
        self.assertEqual(self.events(follower, '[unk] watched', True), [('read', 4), ('read', 5)])
        # Anything else unknown is a try at the word, once.
        self.assertEqual(self.events(follower, '[unk]', True), [('tried', 6)])
        self.assertEqual(self.events(follower, '[unk]', True), [])

    def test_unsayable_words_read_themselves(self):
        follower = book.Follower(['Look', '—', 'a', 'cat!'])
        self.assertEqual(self.events(follower, 'look', True), [('read', 0), ('read', 1)])


class SymbolTableTest(unittest.TestCase):
    def test_reads_openfst_symbols(self):
        def string(text):
            data = text.encode()
            return len(data).to_bytes(4, 'little') + data
        table = book.SYMBOL_TABLE_MAGIC + string('words.txt') + (3).to_bytes(8, 'little') + (2).to_bytes(8, 'little')
        table += string('<eps>') + (0).to_bytes(8, 'little') + string('fish') + (1).to_bytes(8, 'little')
        self.assertEqual(book.fst_symbols(b'header' + table + b'arcs'), {'<eps>', 'fish'})


class HelperTest(unittest.TestCase):
    """The helper run as Kids Space runs it, on a book of each kind."""
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        self.environment = dict(os.environ, ALVARIUM_KIDS_BOOK_CACHE=str(self.root / 'cache'), ALVARIUM_KIDS_QUIET='1',
                                ALVARIUM_KIDS_SPEECH_CACHE=str(self.root / 'speech'), ALVARIUM_KIDS_BOOK_REEXEC='1')

    def tearDown(self):
        self.directory.cleanup()

    def run_helper(self, messages, until):
        process = subprocess.Popen([sys.executable, str(HELPER)], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                   text=True, env=self.environment)
        for message in messages:
            process.stdin.write(json.dumps(message) + '\n')
        process.stdin.flush()
        events = []
        deadline = time.monotonic() + 30
        try:
            while time.monotonic() < deadline:
                line = process.stdout.readline()
                if not line:
                    break
                events.append(json.loads(line))
                if until(events):
                    break
        finally:
            process.stdin.close()
            process.wait(10)
            process.stdout.close()
        return events

    def page(self, path, index=0):
        events = self.run_helper([{'cmd': 'open', 'path': str(path)}, {'cmd': 'page', 'index': index}],
                                 lambda events: any(event['event'] == 'page' for event in events))
        opened = next(event for event in events if event['event'] == 'opened')
        return opened, next(event for event in events if event['event'] == 'page')

    @unittest.skipUnless(shutil.which('pdftoppm') and shutil.which('pdftotext'), 'needs poppler')
    def test_pdf(self):
        path = self.root / 'book.pdf'
        path.write_bytes(make_test_book.pdf(make_test_book.PAGES))
        opened, page = self.page(path)
        self.assertEqual(opened['pages'], 2)
        self.assertFalse(page['flow'])
        self.assertTrue(Path(page['image']).is_file())
        self.assertEqual(len(page['words']), 11)
        self.assertEqual(page['words'][7]['syl'], ['swim', 'ming'])

    def test_epub(self):
        path = self.root / 'book.epub'
        with zipfile.ZipFile(path, 'w') as archive:
            archive.writestr('mimetype', 'application/epub+zip')
            archive.writestr('META-INF/container.xml', '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>'
                             '<rootfile full-path="OEBPS/content.opf"/></rootfiles></container>')
            archive.writestr('OEBPS/content.opf', '<package xmlns="http://www.idpf.org/2007/opf"><manifest>'
                             '<item id="cover" href="cover.xhtml"/><item id="one" href="text/one.xhtml"/></manifest>'
                             '<spine><itemref idref="cover"/><itemref idref="one"/></spine></package>')
            archive.writestr('OEBPS/cover.xhtml', '<html><body><img src="images/cover.png"/></body></html>')
            archive.writestr('OEBPS/text/one.xhtml', '<html><head><title>One</title></head><body><h1>Chapter&nbsp;one</h1>'
                             '<p>The cat sat. It was <i>very</i> happy.</p></body></html>')
            archive.writestr('OEBPS/images/cover.png', bytes.fromhex('89504e470d0a1a0a0000000d494844520000000100000001'))
        opened, cover = self.page(path, 0)
        self.assertEqual(opened['pages'], 2)
        self.assertFalse(cover['flow'], 'a picture-only document is a picture page')
        self.assertTrue(cover['image'].endswith('.png'))
        _, text = self.page(path, 1)
        self.assertTrue(text['flow'])
        self.assertEqual(' '.join(word['t'] for word in text['words']), 'Chapter one The cat sat. It was very happy.')
        self.assertEqual([word['s'] for word in text['words']], [0, 0, 1, 1, 1, 2, 2, 2, 2])

    @unittest.skipUnless(shutil.which('bsdtar'), 'needs bsdtar')
    def test_comic(self):
        path = self.root / 'comic.cbz'
        with zipfile.ZipFile(path, 'w') as archive:
            for name in ('page10.png', 'page2.png', 'page1.png', '.hidden.png', 'notes.txt'):
                archive.writestr(name, name.encode())
        opened, page = self.page(path, 1)
        self.assertEqual(opened['pages'], 3)
        self.assertEqual(Path(page['image']).read_bytes(), b'page2.png', 'pages in natural order')

    def test_quiet_speech_and_cutting_off(self):
        events = self.run_helper([{'cmd': 'say', 'id': 1, 'text': 'A long line that takes a while to say'},
                                  {'cmd': 'say', 'id': 2, 'text': 'Hi'}],
                                 lambda events: any(event['event'] == 'spoken' and event['id'] == 2 for event in events))
        spoken = [event['id'] for event in events if event['event'] == 'spoken']
        self.assertEqual(spoken, [2], 'only the newest line is finished')


if __name__ == '__main__':
    unittest.main()
