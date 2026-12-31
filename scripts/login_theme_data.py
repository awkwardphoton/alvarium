"""The parts of the user's appearance that the login screen mirrors.

Shared by export-sddm-theme (full theme export) and sync-login-theme
(refreshes an installed theme through the root helper).
"""
import json
from pathlib import Path


def _load(path):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return {}


def collect(root):
    """Return the palette schemes, light/dark mode, clock scale and wallpaper path."""
    root = Path(root)
    palette = _load(root / '.cache' / 'dynamic-colors.json')
    settings = _load(root / 'settings.json')
    colors = settings.get('colors', {}) if isinstance(settings.get('colors'), dict) else {}
    schemes = None
    if isinstance(palette.get('schemes'), dict) and all(k in palette['schemes'] for k in ('light', 'dark')):
        schemes = palette['schemes']
    if colors.get('customTheme'):
        custom = _load(root / 'themes' / 'custom.json')
        if isinstance(custom.get('schemes'), dict) and all(k in custom['schemes'] for k in ('light', 'dark')):
            schemes = custom['schemes']
    mode = colors.get('mode', 'light')
    if mode not in ('light', 'dark'):
        mode = 'light'
    lockscreen = settings.get('lockscreen', {}) if isinstance(settings.get('lockscreen'), dict) else {}
    clock_scale = lockscreen.get('clockScale', 2)
    if isinstance(clock_scale, bool) or not isinstance(clock_scale, (int, float)) or not 0.5 <= clock_scale <= 3:
        clock_scale = 2
    wallpaper = Path(palette['wallpaper']) if isinstance(palette.get('wallpaper'), str) else None
    if wallpaper is not None and not wallpaper.is_file():
        wallpaper = None
    return {'schemes': schemes, 'mode': mode, 'clockScale': clock_scale, 'wallpaper': wallpaper,
            'settings': settings}
