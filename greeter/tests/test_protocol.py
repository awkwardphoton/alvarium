#!/usr/bin/env python3
"""Exercise the actual greeter protocol adapter with a fake login daemon."""
import json
import os
from pathlib import Path
import socket
import struct
import subprocess
import tempfile
import threading

ROOT = Path(__file__).resolve().parents[2]
QML = '''import QtQuick
import Quickshell
import "greeter" as Login
Scope {
 property int failures: 0
 Timer { interval:200;running:true;onTriggered:auth.begin("fixture-user") }
 Login.AuthController {
  id:auth
  command:["/usr/bin/true"]
  environment:["XDG_SESSION_TYPE=wayland"]
  onPrompt:(message,echo)=>{
   console.log("PROMPT",message);
   if(message==="Verification code:" && !echo)throw new Error("Echo flag lost");
   respond(message==="Verification code:" ? "dummy-code":"dummy-password");
  }
  onFailed:(message,retryable)=>{
   console.log("FAILURE",message,retryable);
   if(!retryable || failures!==0)throw new Error("Unexpected authentication failure");
   failures++;Qt.callLater(()=>auth.begin("fixture-user"));
  }
 }
}
'''


def receive(conn):
    def read(n):
        data = b''
        while len(data) < n:
            part = conn.recv(n-len(data))
            if not part:
                raise EOFError('Greeter disconnected')
            data += part
        return data
    return json.loads(read(struct.unpack('=I', read(4))[0]))


def send(conn, obj):
    data = json.dumps(obj).encode()
    conn.sendall(struct.pack('=I', len(data)) + data)


def main():
    errors = []
    with tempfile.TemporaryDirectory(prefix='alvarium-greetd-wire-') as temp:
        path = Path(temp)
        sock_path = path / 'greetd.sock'
        server = socket.socket(socket.AF_UNIX)
        server.bind(str(sock_path))
        server.listen(1)
        server.settimeout(10)
        def daemon():
            try:
                with server.accept()[0] as conn:
                    conn.settimeout(8)
                    # One failed attempt; a retry with informational and MFA prompts.
                    for attempt in range(2):
                        msg = receive(conn)
                        while msg.get('type') == 'cancel_session':
                            send(conn, {'type':'success'})
                            msg = receive(conn)
                        assert msg == {'type':'create_session','username':'fixture-user'}, msg
                        send(conn, {'type':'auth_message','auth_message_type':'secret','auth_message':'Password:'})
                        msg = receive(conn)
                        assert msg.get('type') == 'post_auth_message_response' and msg.get('response') == 'dummy-password'
                        if attempt == 0:
                            send(conn, {'type':'error','error_type':'auth_error','description':'Incorrect password'})
                    send(conn, {'type':'auth_message','auth_message_type':'info','auth_message':'Checking second factor'})
                    msg = receive(conn)
                    assert msg.get('type') == 'post_auth_message_response' and not msg.get('response')
                    send(conn, {'type':'auth_message','auth_message_type':'visible','auth_message':'Verification code:'})
                    msg = receive(conn)
                    assert msg.get('response') == 'dummy-code'
                    send(conn, {'type':'success'})
                    msg = receive(conn)
                    assert msg == {'type':'start_session','cmd':['/usr/bin/true'],'env':['XDG_SESSION_TYPE=wayland']}, msg
                    send(conn, {'type':'success'})
            except BaseException as error:
                errors.append(repr(error))
        thread = threading.Thread(target=daemon, daemon=True)
        thread.start()
        fd, qml_path = tempfile.mkstemp(prefix='.greeter-wire-', suffix='.qml', dir=ROOT)
        os.close(fd)
        try:
            Path(qml_path).write_text(QML)
            env = dict(os.environ, GREETD_SOCK=str(sock_path), XDG_RUNTIME_DIR=temp, QT_QPA_PLATFORM='offscreen')
            try:
                result = subprocess.run(['quickshell','-p',qml_path], env=env, capture_output=True, text=True, timeout=15)
            except subprocess.TimeoutExpired as error:
                raise AssertionError(str(errors) + '\n' + (error.stdout or b'').decode() + (error.stderr or b'').decode()) from error
            thread.join(timeout=2)
            assert not thread.is_alive(), 'Fake daemon did not complete'
            assert not errors, errors
            assert result.returncode == 0, result.stderr
            assert 'Failed to load configuration' not in result.stderr, result.stderr
            print('ALVARIUM_GREETD_PROTOCOL_PASS: failed-login retry, secret/info/visible prompts, session launch; no real authentication or process launch')
        finally:
            Path(qml_path).unlink()
            server.close()


if __name__ == '__main__':
    main()
