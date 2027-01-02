"""A throwaway world for scripts/alvarium-update: a local "GitHub" repository with
releases fern, ivy and juniper, a checkout of it at fern, the GitHub API's
release list as a file (api/), and fake gh, checkupdates, yay and pacman. Nothing here reaches the network, the real
checkout or the real package manager.

  python3 update_fixture.py DIR   builds it in DIR and prints the environment
                                  (KEY=VALUE lines) to run alvarium-update in.
"""
import json
import os
from pathlib import Path
import subprocess
import sys

RELEASES = [
    # tag, name, publishedAt, prerelease, notes
    ('fern', 'Fern', '2026-10-01T10:00:00Z', False, '## Fern\n\nThe first release.'),
    ('ivy', 'Ivy', '2026-11-01T10:00:00Z', False, '## Ivy\n\n- System update in Settings\n- Faster wallpapers'),
    ('juniper', 'Juniper', '2026-12-01T10:00:00Z', False, '## Juniper\n\n- **Muse** calls\n- A new clock'),
]
UPDATES = 'linux 6.17.1-1 -> 6.17.2-1\nnvidia-utils 580.1-1 -> 580.2-1\nkitty 0.43.0-1 -> 0.43.1-1\n'
AUR = 'yay-bin 12.5.0-1 -> 12.5.1-1 [2d1h]\n'

FAKE_GH = r'''#!/usr/bin/env python3
import json, os, sys
world = os.environ['FIXTURE']
args = sys.argv[1:]
with open(os.path.join(world, 'gh.log'), 'a') as log:
    log.write(' '.join(args) + '\n')
if os.path.exists(os.path.join(world, 'signed-out')) and args[:2] != ['auth', 'git-credential']:
    sys.stderr.write('You are not logged into any GitHub hosts. To log in, run: gh auth login\n')
    sys.exit(1)
releases = json.load(open(os.path.join(world, 'releases.json')))
if args[:2] == ['auth', 'status']:
    sys.exit(0)
if args[:2] == ['release', 'list']:
    print(json.dumps([{k: r[k] for k in ('tagName', 'name', 'publishedAt', 'isLatest', 'isPrerelease')}
                      for r in sorted(releases, key=lambda r: r['publishedAt'], reverse=True)]))
    sys.exit(0)
if args[:2] == ['release', 'view']:
    release = next((r for r in releases if r['tagName'] == args[2]), None)
    if not release:
        sys.stderr.write('release not found\n'); sys.exit(1)
    print(json.dumps({'body': release['body']}))
    sys.exit(0)
sys.stderr.write('fake gh: unexpected ' + ' '.join(args) + '\n')
sys.exit(1)
'''
FAKE_CHECKUPDATES = '#!/bin/sh\ncat "$FIXTURE/updates.txt"\n[ -s "$FIXTURE/updates.txt" ] || exit 2\n'
FAKE_YAY = '#!/bin/sh\n[ "$1" = -Qua ] && cat "$FIXTURE/aur.txt"\nexit 0\n'
FAKE_PACMAN = ('#!/bin/sh\n'
               # -T prints the packages that are not installed.
               'if [ "$1" = -T ]; then shift; for name in "$@"; do case " $(cat "$FIXTURE/installed.txt") " in\n'
               '*" $name "*) ;; *) echo "$name" ;; esac; done; exit 127; fi\n'
               '[ ! -e "$FIXTURE/pacman-fails" ] || { echo "error: failed retrieving file"; exit 1; }\necho "pacman $*" >> "$FIXTURE/pacman.log"\n'
               'echo ":: Starting full system upgrade..."\n: > "$FIXTURE/updates.txt"\n')
# What a release ships for after the update: records being run.
RELEASE_INSTALL = '#!/bin/sh\necho "alvarium-install $*" >> "$FIXTURE/install.log"\n'
# The package list each release ships; juniper needs two new ones.
PACKAGES = {'fern': [('quickshell', 'core'), ('grim', 'recommended')]}
PACKAGES['ivy'] = PACKAGES['fern']
PACKAGES['juniper'] = PACKAGES['ivy'] + [('newcore', 'core'), ('newtool', 'recommended'), ('extra', 'optional')]
RELEASE_RELOAD = '#!/bin/sh\necho reloaded >> "$FIXTURE/install.log"\n'


def git(folder, *arguments):
    subprocess.run(['git', '-C', str(folder), *arguments], check=True, capture_output=True,
                   env=dict(os.environ, GIT_AUTHOR_NAME='Test', GIT_AUTHOR_EMAIL='test@example.invalid',
                            GIT_COMMITTER_NAME='Test', GIT_COMMITTER_EMAIL='test@example.invalid',
                            GIT_CONFIG_GLOBAL='/dev/null', GIT_CONFIG_SYSTEM='/dev/null'))


def executable(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    path.chmod(0o755)


def build(world):
    world = Path(world)
    work = world / 'work'
    work.mkdir(parents=True)
    git(work, 'init', '--quiet', '--initial-branch=main')
    for index, (tag, *_rest) in enumerate(RELEASES):
        (work / 'VERSION').write_text(tag + '\n')
        (work / 'shell.txt').write_text(f'Alvarium {tag}\n')
        (work / 'scripts').mkdir(exist_ok=True)
        (work / 'scripts/alvarium_install.py').write_text(
            f'PACKAGES = {[(name, group, "") for name, group in PACKAGES[tag]]!r}\n')
        if index >= 1:
            executable(work / 'scripts/alvarium-install', RELEASE_INSTALL)
            executable(work / 'scripts/reload-shell', RELEASE_RELOAD)
        if index >= 2:
            (work / 'session').mkdir(exist_ok=True)
            (work / 'session/adult.lua').write_text('-- juniper\n')
        git(work, 'add', '-A')
        git(work, 'commit', '--quiet', '-m', tag)
        git(work, 'tag', tag)
    origin = world / 'origin.git'
    git(world, 'clone', '--quiet', '--bare', str(work), str(origin))
    checkout = world / 'checkout'
    git(world, 'clone', '--quiet', '--branch', 'fern', str(origin), str(checkout))
    # The checkout knows only fern, as if newer ones came out since.
    for tag in ('ivy', 'juniper'):
        git(checkout, 'tag', '-d', tag)
    (world / 'releases.json').write_text(json.dumps([
        {'tagName': tag, 'name': name, 'publishedAt': date, 'isLatest': tag == RELEASES[-1][0],
         'isPrerelease': pre, 'body': notes} for tag, name, date, pre, notes in RELEASES]))
    api = world / 'api/repos/example/alvarium/releases'
    api.parent.mkdir(parents=True)
    api.write_text(json.dumps([
        {'tag_name': tag, 'name': name, 'published_at': date, 'prerelease': pre, 'draft': False, 'body': notes}
        for tag, name, date, pre, notes in reversed(RELEASES)]
        + [{'tag_name': 'draft', 'name': 'Draft', 'published_at': None, 'prerelease': False, 'draft': True, 'body': ''}]))
    (world / 'updates.txt').write_text(UPDATES)
    (world / 'aur.txt').write_text(AUR)
    # grim was turned down when Alvarium was installed.
    (world / 'installed.txt').write_text('quickshell kitty')
    bin_dir = world / 'bin'
    executable(bin_dir / 'gh', FAKE_GH)
    executable(bin_dir / 'checkupdates', FAKE_CHECKUPDATES)
    executable(bin_dir / 'yay', FAKE_YAY)
    executable(bin_dir / 'pacman', FAKE_PACMAN)
    (world / 'pacman-db').mkdir()
    (world / 'state').mkdir()
    return {
        'FIXTURE': str(world),
        'ALVARIUM_UPDATE_CHECKOUT': str(checkout),
        'ALVARIUM_UPDATE_STATE': str(world / 'state'),
        'ALVARIUM_UPDATE_REPO': 'example/alvarium',
        'ALVARIUM_UPDATE_API': (world / 'api').as_uri(),
        'ALVARIUM_UPDATE_SUDO': '',
        'ALVARIUM_UPDATE_PACMAN_DB': str(world / 'pacman-db'),
        'ALVARIUM_UPDATE_SYSTEM_HELPER': str(world / 'no-system-helper'),
        'GIT_CONFIG_GLOBAL': '/dev/null',
        'GIT_CONFIG_SYSTEM': '/dev/null',
    }


if __name__ == '__main__':
    for key, value in build(sys.argv[1]).items():
        print(f'{key}={value}')
