"""Live notifications from scripts: a small client for the shell's `live` IPC target.

From Python:

    from alvarium_live import Live
    live = Live('backup')
    live.post(title='Backing up', text='Photos', progress=0.4)   # as often as you like
    live.end(title='Backup finished', text='212 files')

From a terminal: scripts/live-notification (see --help). The fields are
described in docs/LIVE-NOTIFICATIONS.md.
"""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import threading
import time

SHELL = Path(__file__).resolve().parent.parent / 'shell.qml'


def call(function, name, fields=None, shell=SHELL):
    """One call to the shell: 'ok', 'dismissed' or 'error: …'. Never raises: a
    shell that isn't running is no reason for the work itself to stop."""
    command = ['quickshell', 'ipc', '-p', str(shell), 'call', 'live', function, name]
    if fields is not None:
        command.append(json.dumps(fields))
    try:
        result = subprocess.run(command, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=5)
    except (OSError, subprocess.TimeoutExpired) as error:
        return f'error: {error}'
    if result.returncode != 0:
        return 'error: ' + ((result.stdout + result.stderr).strip() or 'the Alvarium shell is not running')
    return result.stdout.strip()


class Live:
    """Posts in the background, newest state only and at most every `every`
    seconds, so a busy loop can post each step. It also posts again every
    `heartbeat` seconds, and the shell drops it after `timeout` without one,
    so nothing is left behind if this process dies."""
    def __init__(self, name, shell=SHELL, every=0.4, heartbeat=30, timeout=100):
        self.name, self.shell, self.every, self.heartbeat, self.timeout = name, shell, every, heartbeat, timeout
        self.fields, self.fresh, self.ended, self.thread = None, False, False, None
        self.changed = threading.Condition()

    def post(self, **fields):
        with self.changed:
            self.fields, self.fresh = {'timeout': self.timeout, **fields}, True
            self.changed.notify()
            if not self.thread:
                self.thread = threading.Thread(target=self._send, daemon=True)
                self.thread.start()

    def end(self, **fields):
        with self.changed:
            self.ended = True
            self.changed.notify()
        if self.thread:
            self.thread.join()
        return call('end', self.name, fields, self.shell)

    def _send(self):
        # Whatever an earlier run left, its dismissal included, isn't this one's.
        call('remove', self.name, shell=self.shell)
        while True:
            with self.changed:
                self.changed.wait_for(lambda: self.fresh or self.ended, self.heartbeat)
                if self.ended:
                    return
                fields, self.fresh = self.fields, False
            call('post', self.name, fields, self.shell)
            time.sleep(self.every)


def main(arguments=None):
    parser = argparse.ArgumentParser(prog='live-notification', description='Show something in progress in the top bar '
                                     'and the notification shade.')
    parser.add_argument('command', choices=('post', 'update', 'end', 'remove'),
                        help='post shows or replaces it, update changes the given fields, end finishes it')
    parser.add_argument('id', help='your name for it, such as backup')
    parser.add_argument('--title')
    parser.add_argument('--text')
    parser.add_argument('--chip', help='a few characters for the top bar (default: the percentage)')
    parser.add_argument('--icon', help='a Material Symbols name')
    parser.add_argument('--app', help='who it is from')
    parser.add_argument('--progress', help='0 to 1, or "unknown" for a bar without an end in sight')
    parser.add_argument('--timeout', type=float, help='drop it after this many seconds without a post')
    parser.add_argument('--failed', action='store_true', default=None, help='with end: it went wrong')
    parser.add_argument('--json', default='{}', help='any other fields, as a JSON object')
    options = vars(parser.parse_args(arguments))
    command, name, extra = options.pop('command'), options.pop('id'), options.pop('json')
    try:
        fields = json.loads(extra)
        if not isinstance(fields, dict):
            raise ValueError('expected an object')
        if options['progress'] is not None:
            options['progress'] = {} if options['progress'] == 'unknown' else float(options['progress'])
    except ValueError as error:
        parser.error(str(error))
    fields.update({key: value for key, value in options.items() if value is not None})
    answer = call(command, name, None if command == 'remove' else fields)
    print(answer, file=sys.stderr if answer.startswith('error') else sys.stdout)
    return 1 if answer.startswith('error') else 0
