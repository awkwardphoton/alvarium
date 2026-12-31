# Desktop casting

Quick settings row 2, tile 2 opens Alvarium's Cast desktop dialog. Choose a screen,
then a receiver. Close hides the menu without stopping the session; Stop casting
ends capture and receiver playback. The active tile indicates an ongoing session.

The background service discovers Google Cast video receivers with PyChromecast,
captures the selected Hyprland output with wf-recorder, and serves a bounded live
HLS stream to the receiver. No browser or external application window is launched.
Desktop audio is enabled by default and captured from the current default output's
monitor as AAC, alongside H.264 video. Uncheck Share desktop audio for video only.
Enable Play audio only on cast device to route current and new playback streams
through a silent virtual output. The original default and per-app outputs are
restored when casting stops or fails. The routing journal also permits recovery
if the casting service crashes and restarts. The microphone is not captured. Streaming has several seconds of latency.
Changing the default audio output during a session requires restarting casting.
Miracast is not implemented; it requires a separate Wi-Fi Direct/source backend.

Dependencies: wf-recorder, FFmpeg with libx264 and AAC, pactl, Hyprland, Python 3.11+.
Create the local environment with `python3 -m venv .venv-cast`, then install with
`.venv-cast/bin/pip install -r scripts/cast-requirements.txt`.

CLI (run from the Alvarium directory):

- `.venv-cast/bin/python scripts/cast-desktop scan`
- `.venv-cast/bin/python scripts/cast-desktop status`
- `.venv-cast/bin/python scripts/cast-desktop start --device UUID --output HDMI-A-1` (add `--no-audio` for video only, or `--cast-only` for receiver-only audio)
- `.venv-cast/bin/python scripts/cast-desktop stop`
- `.venv-cast/bin/python scripts/cast-desktop shutdown` (stop and exit daemon)

The receiver and desktop must share a reachable LAN. An HTTP server binds the LAN
interface selected by the route to the receiver, on an ephemeral port; the firewall
must allow the receiver to reach it. Requests are restricted to the receiver's IPv4
address and an unguessable session path. Private Unix control socket permissions
are 0600. Stream segments are limited to a rolling window and deleted at session
end. Runtime files/logs live in `$XDG_RUNTIME_DIR/alvarium-cast/`.

Tests: `.venv-cast/bin/python scripts/tests/test_cast_desktop.py`.
