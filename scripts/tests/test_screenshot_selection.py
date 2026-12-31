import json
from pathlib import Path
import sys
import tempfile
import threading
import time
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from screenshot_selection import selection_state


class ScreenshotSelectionTests(unittest.TestCase):
    def test_waits_for_matching_shell_acknowledgement(self):
        with tempfile.TemporaryDirectory() as directory:
            cache = Path(directory)
            def acknowledge():
                state = cache / 'screenshot-selection.json'
                while not state.exists():
                    time.sleep(0.005)
                request = json.loads(state.read_text())
                (cache / 'screenshot-selection-ack.json').write_text(json.dumps({
                    'request': request['request'], 'selecting': True}))
            worker = threading.Thread(target=acknowledge)
            worker.start()
            self.assertTrue(selection_state(True, cache, timeout=1))
            worker.join()
            self.assertTrue(json.loads((cache / 'screenshot-selection.json').read_text())['selecting'])
            self.assertTrue(selection_state(False, cache))
            self.assertFalse(json.loads((cache / 'screenshot-selection.json').read_text())['selecting'])

    def test_stale_acknowledgement_cannot_start_selection(self):
        with tempfile.TemporaryDirectory() as directory:
            cache = Path(directory)
            (cache / 'screenshot-selection-ack.json').write_text(
                '{"request":"old-request","selecting":true}')
            self.assertFalse(selection_state(True, cache, timeout=0.06))
            selection_state(False, cache)
            self.assertFalse(json.loads((cache / 'screenshot-selection.json').read_text())['selecting'])

    def test_incomplete_acknowledgement_is_not_accepted(self):
        with tempfile.TemporaryDirectory() as directory:
            cache = Path(directory)
            (cache / 'screenshot-selection-ack.json').write_text('{')
            self.assertFalse(selection_state(True, cache, timeout=0.06))
            selection_state(False, cache)


if __name__ == '__main__':
    unittest.main()
