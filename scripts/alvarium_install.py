"""What an Alvarium installation needs, shared by scripts/alvarium-install (runs as
you) and scripts/alvarium-install-root (runs as root through pkexec).

Both speak to the installer window (installer.qml) in JSON lines on stdout:
  {"type": "plan", "tasks": [{"id", "title", "root"}]}
  {"type": "task", "id", "state": "running" | "done" | "failed"}
  {"type": "log", "id", "text"}
  {"type": "finished", "ok", "message"}
"""
import json
import re
import sys

# Arch packages, in the groups the System check page shows. Every name here
# is also the root helper's allowlist.
PACKAGES = [
    # Core: the shell does not start without these.
    ('quickshell', 'core', 'Runs the Alvarium shell and its apps'),
    ('hyprland', 'core', 'The compositor Alvarium is built for'),
    ('awww', 'core', 'Wallpapers'),
    ('qt6-svg', 'core', 'Icons and shapes'),
    ('qt6-multimedia', 'core', 'Sounds, video and the camera'),
    ('qt6-5compat', 'core', 'Graphical effects'),
    ('python', 'core', 'Helper scripts'),
    ('gcc', 'core', 'Building the wallpaper colors helper (material-color-utilities)'),
    ('python-pillow', 'core', 'Images, cursors and screenshots'),
    ('python-gobject', 'core', 'Media and device helpers'),
    ('pipewire', 'core', 'Audio'),
    ('wireplumber', 'core', 'Volume controls'),
    ('libnotify', 'core', 'Notifications from scripts'),
    ('polkit', 'core', 'Administrator password prompts'),
    ('git', 'core', 'Updating this checkout'),
    ('github-cli', 'recommended', 'Alvarium updates from GitHub (Settings › System update)'),
    ('pacman-contrib', 'recommended', 'Checking for system updates'),
    ('python-dateutil', 'core', 'Calendar events'),
    ('xdg-desktop-portal-hyprland', 'core', 'Screen sharing and file pickers'),
    ('pipewire-pulse', 'core', 'Audio for PulseAudio apps'),
    ('libpulse', 'core', 'Sound effects and volume (pactl, paplay)'),
    ('ttf-roboto', 'core', 'The Roboto font'),
    ('ttf-roboto-mono', 'core', 'The terminal font'),
    ('noto-fonts-emoji', 'core', 'Emoji'),
    ('adwaita-icon-theme', 'core', 'App and file icons'),
    ('hicolor-icon-theme', 'core', 'App icons'),
    ('desktop-file-utils', 'core', 'App launcher entries'),
    ('xdg-utils', 'core', 'Opening files and links'),
    ('curl', 'core', 'Weather, lyrics and downloads'),
    # Recommended: features fall back or hide without them.
    ('networkmanager', 'recommended', 'Wi-Fi in Quick Settings'),
    ('bluez-utils', 'recommended', 'Bluetooth in Quick Settings'),
    ('grim', 'recommended', 'Screenshots'),
    ('slurp', 'recommended', 'Choosing an area to capture'),
    ('wl-clipboard', 'recommended', 'Copy and paste from scripts'),
    ('wf-recorder', 'recommended', 'Screen recording'),
    ('mpv', 'recommended', 'Alvarium Player'),
    ('ffmpeg', 'recommended', 'Video thumbnails and Alvarium Studio'),
    ('imagemagick', 'recommended', 'Wallpaper and artwork processing'),
    ('kitty', 'recommended', 'The terminal on Super+Q'),
    ('python-numpy', 'recommended', 'Sound and color helpers'),
    ('python-jsonschema', 'recommended', 'Checking saved settings'),
    ('playerctl', 'recommended', 'Media keys'),
    ('brightnessctl', 'recommended', 'Brightness keys on laptops'),
    ('ddcutil', 'recommended', 'Brightness of external monitors'),
    ('hyprsunset', 'recommended', 'Night Light'),
    ('libsecret', 'recommended', 'Keeping calendar and Jellyfin sign-ins in the keyring'),
    ('gnome-keyring', 'optional', 'A keyring for sign-ins (without one they are kept in private files)'),
    ('jq', 'recommended', 'JSON in helper scripts'),
    ('sqlite', 'recommended', 'Recent files and browser history'),
    ('zenity', 'recommended', 'File choosers from scripts'),
    ('lua', 'recommended', 'Checking the Hyprland config before writing it'),
    # Optional.
    ('kdeconnect', 'optional', 'Your phone in Quick Settings'),
    ('espeak-ng', 'optional', 'Spoken text in Kids Space'),
    ('tesseract', 'optional', 'Finding words in scanned books (Kids Space)'),
    ('tesseract-data-eng', 'optional', 'English for Tesseract'),
    ('firefox', 'optional', 'A web browser'),
    ('dolphin', 'optional', 'Another file manager, beside Alvarium Files'),
    # Added by the login screen choice.
    ('sddm', 'login', 'SDDM login screen'),
    ('greetd', 'login', 'Alvarium greeter'),
    ('cage', 'login', 'Alvarium greeter'),
]
PACKAGE_NAMES = {name for name, _, _ in PACKAGES}
LOGIN_PACKAGES = {'sddm': ['sddm', 'qt6-svg'], 'greeter': ['greetd', 'cage', 'quickshell', 'qt6-svg']}

# Python environments beside the checkout: (directory, requirements, purpose).
VENVS = {
    'colors': ('.venv-colors', 'scripts/color-requirements.txt', 'Colors from your wallpaper'),
    'icons': ('.venv-icons', 'scripts/material-font-requirements.txt', 'Sharper Material Symbols'),
    'cast': ('.venv-cast', 'scripts/cast-requirements.txt', 'Casting to Chromecasts'),
}
LAUNCHERS = ['install-music-player', 'install-file-explorer', 'install-video-player',
             'install-video-editor', 'install-jellyfin', 'install-kids-space']
LOGIN_CHOICES = {'none', 'sddm', 'greeter'}
USER_NAME = re.compile(r'^[a-z_][a-z0-9_-]{0,31}$')


def valid_display_name(name):
    """A name safe for both settings.json and the passwd comment field."""
    return isinstance(name, str) and 0 < len(name) <= 64 and not re.search(r'[:,=\\\x00-\x1f\x7f]', name)


def emit(kind, **fields):
    print(json.dumps({'type': kind, **fields}), flush=True)


def log(task, text):
    for line in str(text).rstrip('\n').splitlines() or ['']:
        emit('log', id=task, text=line)


def fail(message):
    emit('finished', ok=False, message=message)
    sys.exit(1)
