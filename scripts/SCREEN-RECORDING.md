# Screen recording

Mod+Shift+P (`scripts/capture-toolbar`, IPC target `capture`) opens the capture
toolbar: choose window, region or whole screen, then Record or Screenshot. Drag to
select a region (drag inside it to move, corners to resize) and press the chip or
Enter; in window mode click a window; in screen mode click anywhere. The settings
button toggles device audio and microphone for recordings. Escape closes it.

Open Quick Settings → Screen record. Choose a screen or select a region, optionally
enable system audio, and start. The panel closes before capture starts. Region
selection can be cancelled with Escape; the top-bar recording chip cancels a
countdown or stops and saves an active recording.

Recordings are timestamped MP4 files in `~/Videos/Recordings`. The completion
notification offers **Open video** and **Open folder**. The backend uses H.264 at
30 fps and AAC when system audio is enabled. This version captures system output,
not the microphone.

Dependencies: `wf-recorder`, `slurp` for region selection, `pactl` (usually supplied
by `libpulse`) for system audio, and `notify-send` for completion notifications.

`ScreenRecording.qml` exposes `directory` and `frameRate` preferences.

The detached Python worker owns the encoder and accepts commands over a private
Unix socket in `$XDG_RUNTIME_DIR/alvarium-recording`. QML reloads reconnect to it;
they do not stop or duplicate a recording. Stop sends SIGINT to the owned recorder
so it can finalize the video. Logs are in the same runtime directory.

CLI equivalents:

```sh
./scripts/screen-record start --mode screen --output HDMI-A-1 --delay 3
./scripts/screen-record start --mode region --audio --delay 3
./scripts/screen-record status
./scripts/screen-record stop
```

`--directory` overrides the save folder and `--fps` selects 1–60 fps.
