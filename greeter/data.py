#!/usr/bin/env python3
"""Public login accounts and installed Wayland sessions; no shadow/PAM access."""
import configparser
import json
import os
from pathlib import Path
import pwd
import shlex
import shutil


def accounts():
    result = []
    try:
        profiles = json.loads((Path(__file__).resolve().parent.parent / 'greeter-config.json').read_text()).get('profiles', {})
    except (OSError, ValueError):
        profiles = {}
    bundle = Path(__file__).resolve().parent.parent / 'assets' / 'users'
    for entry in pwd.getpwall():
        if not 1000 <= entry.pw_uid < 65534 or entry.pw_shell.endswith(('nologin', '/false')):
            continue
        candidates = [bundle / (entry.pw_name + '.face'),
                      Path('/var/lib/AccountsService/icons') / entry.pw_name,
                      Path(entry.pw_dir) / '.face.icon', Path(entry.pw_dir) / '.face']
        icon = ''
        for candidate in candidates:
            try:
                if candidate.is_file() and os.access(candidate, os.R_OK):
                    icon = candidate.resolve().as_uri()
                    break
            except OSError:
                pass
        result.append({'name': entry.pw_name, 'realName': profiles.get(entry.pw_name, {}).get('displayName') or entry.pw_gecos.split(',')[0] or entry.pw_name, 'icon': icon})
    return sorted(result, key=lambda item: item['realName'].casefold())


def desktop_session(path):
    config = configparser.ConfigParser(interpolation=None, strict=False)
    config.read(path)
    section = config['Desktop Entry']
    if section.getboolean('Hidden', fallback=False) or section.getboolean('NoDisplay', fallback=False):
        return None
    command = shlex.split(section.get('Exec', ''))
    if not command or any('%' in arg for arg in command):
        return None
    required = section.get('TryExec', command[0])
    if not shutil.which(required):
        return None
    # UWSM owns the session bus itself. Bare compositor sessions get a fresh bus.
    if Path(command[0]).name not in ('uwsm', 'dbus-run-session'):
        command = ['/usr/bin/dbus-run-session', '--'] + command
    desktop = section.get('DesktopNames', path.stem).split(';')[0]
    return {'name': section.get('Name', path.stem), 'id': path.name, 'command': command,
            'environment': ['XDG_SESSION_TYPE=wayland', 'XDG_CURRENT_DESKTOP=' + desktop,
                            'XDG_SESSION_DESKTOP=' + desktop]}


def sessions():
    # /usr/local overrides identically named distro entries.
    found = {}
    for folder in ('/usr/share/wayland-sessions', '/usr/local/share/wayland-sessions'):
        for path in sorted(Path(folder).glob('*.desktop')):
            try:
                item = desktop_session(path)
                if item:
                    found[path.name] = item
            except (OSError, ValueError, KeyError, configparser.Error):
                continue
    return sorted(found.values(), key=lambda item: (item['id'] != 'hyprland.desktop', item['name']))


if __name__ == '__main__':
    print(json.dumps({'users': accounts(), 'sessions': sessions()}))
