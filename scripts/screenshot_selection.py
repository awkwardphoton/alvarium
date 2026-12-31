"""Synchronize region selection with the shell without depending on IPC."""
import json
from pathlib import Path
import time
import uuid


def selection_state(selecting, cache_directory=None, timeout=2):
    cache = cache_directory or Path(__file__).resolve().parent.parent / '.cache'
    cache.mkdir(parents=True, exist_ok=True)
    request = uuid.uuid4().hex
    state = cache / 'screenshot-selection.json'
    temporary = cache / f'screenshot-selection-{request}.tmp'
    temporary.write_text(json.dumps({'request': request, 'selecting': selecting,
                                    'expiresAt': int(time.time() * 1000) + 600000}))
    temporary.replace(state)
    if not selecting:
        return True
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            ack = json.loads((cache / 'screenshot-selection-ack.json').read_text())
            if ack.get('request') == request and ack.get('selecting') is True:
                return True
        except (OSError, ValueError):
            pass
        time.sleep(0.02)
    return False
