# Alvarium Jellyfin

A Jellyfin client: browse a server's libraries and play them in the same window.

```sh
./scripts/jellyfin            # open (or focus) the app
./scripts/install-jellyfin    # add org.alvarium.Jellyfin.desktop to launchers
```

- **Sign in** with Quick Connect (enter the code on a signed-in device) or a
  password. The server address and user live in `jellyfin-preferences.ini`;
  the access token goes to the Secret Service keyring through
  `scripts/jellyfin-secret`, or to a 0600 file under
  `$XDG_STATE_HOME/alvarium/jellyfin/` when no keyring is running.
- **Pages:** Home (continue watching, next up, recently added per library),
  a paged library grid with sort and an unwatched filter, and a detail page for
  movies, series (seasons and episodes), episodes and collections.
- **Layouts:** the TV button (the rail's footer, or the top bar in TV) picks
  **Automatic** (TV layout while full screen, the default), **Desktop** or
  **TV** (opens full screen). F11 toggles full screen. The TV layout draws
  everything 1.3× larger, puts tabs across the top, the highlighted title's
  artwork and details above rows of posters, and is driven by the arrow keys:
  Enter opens, P or Play plays, Backspace or Escape goes back, Up from the top
  of a page reaches the tabs. Going back returns the highlight to where it was.
  The choice is saved as `layout` in `jellyfin-preferences.ini`.
- **Playback** direct-plays the original file in a built-in player
  (`JellyfinPlayer.qml`), on the same mpv component as Alvarium Player
  (`modules/player/native`). The token goes to mpv as an HTTP header, never in
  argv or URLs. Keys: Left/Right seek 10 s back / 30 s on, Enter, Space, K or
  Play pauses, Down reaches the buttons (subtitles, audio track, full screen,
  close), F full screen, M mute, Back/Backspace/Escape closes. Start, progress
  (every 10 s) and stop are reported to `/Sessions/Playing*`, so resume points
  and watched state stay in sync with other Jellyfin clients. Only positions mpv
  really reached are reported, and a title counts as watched only when closed
  past 90%, so a stall or failed load never wipes a resume point.
- `scripts/launch-alvarium-app` gives Jellyfin the mpv plugin's import path and the
  OpenGL scene graph. Started without them (e.g. plain `quickshell -p
  jellyfin.qml`), the built-in player fails to load and videos go to Alvarium
  Player instead: the client writes `{url, title, startMs, headers}` to
  `$XDG_RUNTIME_DIR/alvarium-jellyfin-play.json`, calls its `openRequest` IPC and
  polls its `status`.

IPC (`quickshell ipc -p jellyfin.qml call jellyfin …`): `open`, `status`,
`showLibrary <index>`, `openFirst`, `back`, `capture <path>`, `setLayout <auto|desktop|tv>`,
`layout`, `tvFocus` (what the TV highlight is on), `player` (the built-in player's
state), `playFirst`, `togglePause`, `seek <ms>`, `closePlayer`.
