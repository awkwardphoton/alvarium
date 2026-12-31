# Alvarium Player

An mpv frontend with an embedded libmpv OpenGL video surface and QML controls.
The video and UI share one native window; no separate mpv window is launched.
Aspect ratio is preserved. The bottom overlay has a full-width seek bar with
4×24dp vertical thumb, plus translucent grouped controls like the supplied reference.

```sh
./scripts/video-player
./scripts/video-player "/path/to/video.mp4"
```

Desktop registration: `./scripts/install-video-player`. This installs the
per-user `org.alvarium.Player.desktop` entry in XDG_DATA_HOME/applications, refreshes
the application database, and makes Alvarium Player available in launchers and
Open With/default-video-player lists. The entry passes local files to the
launcher using `%f`; an existing player instance is reused. The native window
identifies itself as org.alvarium.Player for desktop grouping and icons.
Registration does not explicitly write MIME defaults. A desired explicit
association can be set with, for example:

```sh
xdg-mime default org.alvarium.Player.desktop video/mp4 video/x-matroska video/webm
```

The app runs in its own process, independently of the main Alvarium shell.
The desktop entry points to this checkout, so rerun the installer if it moves.

Requires mpv/libmpv, CMake, a C++ compiler and Qt 6 Quick/QML/OpenGL development
files. The launcher builds the small native plugin when missing or out of date,
sets its QML import path and selects Qt's OpenGL backend for this app only.
To rebuild manually: `./scripts/build-video-player`. Restart the player after
native code changes; QML edits reload normally. Build output stays under
`modules/player/native/build/`.

Controls: play/pause, back/forward ten seconds, elapsed/total time, volume/mute,
subtitle selection, playback speed, settings and fullscreen. Subtitle/audio
choices come from mpv's track list. Settings offers a chooser when multiple
audio tracks exist and opens another file. Subtitles reserve 64dp above the
bottom edge when controls are hidden, or 64dp above the toolbar when shown.
The margin follows the toolbar fade and window resizing; mpv OSD uses the same
margin. The narrower layout moves speed/subtitle access into Settings.
Settings also offers subtitle sizes from each medium typography token: Label
(12pt), Body (14pt), Title (16pt), Headline (28pt, initial selection), and Display
(45pt). Text subtitle sizes follow Qt's resolved font size rather than growing
with the window. Bitmap subtitles and authored ASS styling may retain their
own sizes.
Subtitle text uses the light-scheme `surfaceBright` token and its outline uses
the light-scheme `onSurface` token, regardless of the shell's light/dark mode.
Both still follow changes to the palette.

Keyboard: Space play/pause, Left/Right seek 5 seconds, M mute, F fullscreen,
Escape exit fullscreen, Ctrl+O open. Double-click video toggles fullscreen.
Files can also be dragged into the window. At EOF Play restarts the video.
Controls fade after three seconds of playback inactivity and remain visible
while paused, seeking or interacting with menus. Shared Motion tokens drive
fade and seek animation; dragging stays direct.

Over-video controls use the theme's dark surface/on-surface roles, preserving
contrast against video in either shell theme. Menus use the active theme.
Shared icons, Lists, Sliders, Progress and typography are reused.

Native type: Alvarium.Mpv.MpvVideo, a QQuickFramebufferObject using libmpv's render
API. mpv events are delivered to the GUI thread; rendering and render-context
cleanup stay on the Qt scene-graph thread. A shared backend lifetime keeps mpv
alive until render resources are released. mpv config and OSC are disabled so
user mpv scripts/config cannot conflict with frontend controls. Hardware
 decoding is requested with auto-safe; mpv can fall back to software decoding.

Entry: video-player.qml. IPC target video-player supports open(source), play(),
pause(), seek(ms), speed(rate-string), subtitle(track-id), status(), capture(path).
Status reports backend, tracks, current position, duration and playback errors.
There is no playlist UI or external-subtitle picker yet.

References: https://mpv.io/manual/stable/ and installed mpv render/client headers.

## Media card integration

Alvarium Player publishes `org.mpris.MediaPlayer2.AlvariumVideo` using the shared
`MprisService.qml` and `scripts/mpris-bridge` (Python GObject/Gio). It exposes
embedded title/artist/album metadata, with a filename fallback for title, plus
duration, playback position/state and a cached local cover or video thumbnail.
Remote controls support play/pause/stop, seek, volume, playback rate, track repeat,
opening a supported URI and raising the player window. Previous/next and shuffle
are unavailable because this player has no queue. Position and duration are
converted from the QML millisecond units to MPRIS microseconds. PropertiesChanged
and Seeked signals keep clients in sync. The helper exits with its owning app.

The component sets the app id to `org.alvarium.Player` unless `ALVARIUM_APP_ID` is
set (Alvarium Jellyfin embeds it as `org.alvarium.Jellyfin`). `ALVARIUM_MPV_LOG=<path>`
writes mpv's own log. libmpv only starts with the C numeric locale, so the
component sets `LC_NUMERIC=C` before creating the player (with an en_GB locale,
mpv 0.42 otherwise refuses to start and every video sits on "loading").

