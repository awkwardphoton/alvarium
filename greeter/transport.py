#!/usr/bin/env python3
"""Serialized greetd IPC adapter. Responses exist only in stdin/socket memory.

Quickshell 0.3.2 marks cancelSession inactive before the daemon acknowledgement;
this adapter exposes Inactive only after that acknowledgement has been read.
"""
import json
import os
import socket
import struct
import sys

MAX_FRAME = 1024 * 1024


def emit(event, **values):
    print(json.dumps(dict(event=event, **values)), flush=True)


def read_exact(stream, count):
    data = bytearray()
    while len(data) < count:
        part = stream.recv(count - len(data))
        if not part:
            raise ConnectionError('Login service disconnected.')
        data.extend(part)
    return bytes(data)


def exchange(stream, request):
    payload = json.dumps(request).encode()
    if len(payload) > MAX_FRAME:
        raise ValueError('Login response is too large.')
    stream.sendall(struct.pack('=I', len(payload)) + payload)
    length = struct.unpack('=I', read_exact(stream, 4))[0]
    if not 0 < length <= MAX_FRAME:
        raise ValueError('Invalid login service response.')
    return json.loads(read_exact(stream, length))


def main():
    path = os.environ.get('GREETD_SOCK')
    if not path:
        emit('unavailable')
        return
    with socket.socket(socket.AF_UNIX) as stream:
        stream.connect(path)
        emit('connected')
        state = 0
        for line in sys.stdin:
            action = json.loads(line)
            kind = action.get('type')
            if kind == 'create_session':
                if state != 0:
                    emit('error', message='Cancel the previous login first.')
                    continue
                state = 1
                emit('state', state=state)
            elif kind == 'post_auth_message_response':
                if state != 1:
                    emit('error', message='No login response is pending.')
                    continue
            elif kind == 'start_session':
                if state != 2:
                    emit('error', message='Authentication has not completed.')
                    continue
                state = 3
                emit('state', state=state)
            elif kind != 'cancel_session':
                emit('error', message='Unknown login action.')
                continue
            reply = exchange(stream, action)
            # No credential payload survives between requests or enters an event.
            action.clear()
            del line
            if kind == 'cancel_session':
                if reply.get('type') != 'success':
                    raise ConnectionError('Could not cancel the previous login.')
                state = 0
                emit('state', state=state)
                continue
            while reply.get('type') == 'auth_message':
                message_type = reply.get('auth_message_type')
                if message_type in ('secret', 'visible'):
                    emit('prompt', message=reply.get('auth_message', ''), echo=message_type == 'visible')
                    break
                if message_type not in ('info', 'error'):
                    raise ValueError('Unknown authentication prompt.')
                emit('information', message=reply.get('auth_message', ''), error=message_type == 'error')
                reply = exchange(stream, {'type': 'post_auth_message_response'})
            else:
                if reply.get('type') == 'success':
                    if kind == 'start_session':
                        state = 4
                        emit('state', state=state)
                        emit('launched')
                        return
                    state = 2
                    emit('state', state=state)
                    emit('ready')
                elif reply.get('type') == 'error':
                    message = reply.get('description', 'Could not sign in.')
                    retryable = reply.get('error_type') == 'auth_error'
                    # Drain cancellation before announcing a retryable failure.
                    canceled = exchange(stream, {'type': 'cancel_session'})
                    if canceled.get('type') != 'success':
                        raise ConnectionError('Could not reset the login service.')
                    state = 0
                    emit('state', state=state)
                    emit('failure' if retryable else 'error', message=message)
                else:
                    raise ValueError('Invalid login service message.')


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError):
        # Never include input data, protocol frames or tracebacks in the UI/log.
        emit('fatal', message='The connection to the login service failed. Return to user selection to retry.')
        sys.exit(1)
