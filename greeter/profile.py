"""Resolve the shell owner's configured login avatar without sharing it with others."""
import json
from pathlib import Path
import re
from urllib.parse import unquote, urlparse


def configured_profile(root):
    root = Path(root)
    try:
        settings = json.loads((root / 'settings.json').read_text()).get('lockscreen', {})
    except (OSError, ValueError):
        settings = {}
    try:
        source = (root / 'LockScreenStyle.qml').read_text()
    except OSError:
        source = ''
    def value(name):
        if name in settings:
            return settings[name]
        match = re.search(r'property string\s+' + name + r'\s*:\s*("(?:[^"\\]|\\.)*")', source)
        return json.loads(match[1]) if match else ''
    image = value('userImage')
    parsed = urlparse(image) if isinstance(image, str) else None
    path = None
    if parsed and parsed.scheme in ('', 'file') and parsed.netloc in ('', 'localhost'):
        candidate = Path(unquote(parsed.path)).expanduser()
        if not candidate.is_absolute():
            candidate = root / candidate
        if candidate.is_file():
            path = candidate.resolve()
    return {'displayName': value('userName') or '', 'image': path}
