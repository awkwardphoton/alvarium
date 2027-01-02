# Alvarium project map

How the project is organised. This deliberately stops at directories and key files; for an exact file list use `git ls-files`.

## Architecture

`shell.qml` composes the running shell. Root singleton QML files provide shared design tokens, preferences and service state. `components/` provides reusable controls. `modules/` builds product surfaces from those controls and services. `scripts/` handles command-line operations, persistence, palette extraction and compositor/system integration.

Typical flows:

- Settings control → `ShellSettings.qml` → preference singleton and `scripts/save-settings` → `settings.json`.
- Theme source → `Colors.qml` / palette scripts → `components/Theme.qml` → rendered controls; exports update GTK, Kitty and titlebar fragments.
- Media player → `NowPlaying.qml` → metadata/artwork palette → music chip and media popup/card.
- Lyrics → `Lyrics.qml` (`lyrics toggle` IPC, or the lyrics button on the now-playing card) → `scripts/lyrics` (LRCLIB, cached in `~/.cache/alvarium/lyrics`) → `modules/lyrics/LyricsWindow.qml`, a draggable card that keeps the sung line in the middle, its clock interpolated from MPRIS and resynced on seeks. Its place is kept in `~/.local/state/alvarium/lyrics-viewer.json`.
- Night Light toggle/strength → `NightLight.qml` → `scripts/night-light` → Hyprsunset.
- Workspace hover → `WorkspacePreviews.qml` → `scripts/workspace-previews` → screenshot/layout preview.
- Weather → `Weather.qml` (settings `weather.location`, `weather.units`; empty location = wttr.in IP guess) → `scripts/weather` (wttr.in, cached in `~/.cache/alvarium/weather.json`) → desktop weather widget.
- Desktop widgets → `modules/desktop/DesktopWidgets.qml` (Bottom layer; 80dp cells, 32dp gaps, 24dp margins via `DesktopGrid.qml`); Mod+D → `scripts/desktop-peek` shows wallpaper and widgets above windows. Long-press the wallpaper to move and resize widgets (snaps to the grid, limits in `DesktopStyle.qml`); layout saves to settings `desktop.widgets`, with negative cells counted from the far edge.
- Picture-in-picture → `hypr/pip.lua` (loaded from `~/.config/hypr/hyprland.lua`) watches drags on PiP/pop-out windows: release with >30% past a side docks it with a sliver showing (tap to bring back), small overhangs settle inside. Near the bottom target the pointer (and window) is eased onto it and held until pulled ~190px away; release while held closes it, and the target leans toward the window. The shell draws the scrim and red target in `modules/desktop/PipDismissZone.qml` via the `pip` IPC target in `PipDock.qml`; target geometry is shared by constant (120px up, 150px magnet radius).
- Mod+Tab → `scripts/desks-overview` → `modules/bar/DesksOverview.qml` → desk cards with live window thumbnails (Hyprland workspaces); focus, drag to another desk, close, new desk.
- Display settings → `modules/settings/DisplayMonitors.qml` / `DisplayMonitorCard.qml` → `scripts/display` (`hyprctl eval hl.monitor(...)` live; kept settings in `~/.local/state/alvarium/monitors.json` → `~/.config/hypr/alvarium-monitors.lua`, loaded at the end of the Hyprland config). Changes revert after 15 s unless kept.
- System update (opens from the System page; `parent:"system"` keeps it out of the sidebar) → `modules/settings/UpdatePage.qml` / `UpdateService.qml` → `scripts/alvarium-update` (`system-status`, `alvarium-status`, `start system|alvarium TAG`; pacman via pkexec, AUR in a terminal, Alvarium releases through gh) → progress in `~/.local/state/alvarium/update-{system,alvarium}.json`. Tests: `scripts/tests/test_alvarium_update.py`, `run-update-page-runtime` (fixture: `update_fixture.py`).
- Live notifications → anything in progress (`scripts/live-notification`, `scripts/alvarium_live.py`) → `live` IPC → `LiveNotifications.qml` → chip in the top bar and card in the shade, then an ordinary notification. The system update is the first sender. See `docs/LIVE-NOTIFICATIONS.md`.
- Screen sleep → `IdleControl.qml` (settings `idle.screenOffDelay`; no idle daemon) → Hyprland DPMS off/on; `modules/lock/LockScreen.qml` locks after `lockscreen.autoLockDelay`. Mod+Shift+A → `idle toggleKeepAwake` IPC pauses both; shown by the Quick Settings tile, `modules/bar/KeepAwakeIndicator.qml` and a snackbar.
- Mod+Shift+P → `scripts/capture-toolbar` → `modules/bar/CaptureToolbar.qml` → `scripts/screenshot` / `ScreenRecording.qml`.

## Entry points

The lowercase `.qml` files at the root are Quickshell entry points. Installed `.desktop` files and scripts refer to them by path, so moving or renaming one means updating its launcher too.

| File | Launches | Used by |
|---|---|---|
| `shell.qml` | The desktop shell | Quickshell config `alvarium` |
| `file-explorer.qml` | Alvarium Files | `scripts/launch-alvarium-app`, `org.alvarium.Files.desktop` |
| `music-player.qml` | Nebula Music Player | `scripts/launch-alvarium-app`, `org.alvarium.Music.desktop` |
| `video-player.qml` | Alvarium Player | `scripts/launch-alvarium-app`, `org.alvarium.Player.desktop` |
| `showcase.qml` | Component showcase | `scripts/component-showcase`, `scripts/launch-alvarium-app` |
| `greeter.qml` / `greeter-preview.qml` | greetd greeter / windowed preview | `scripts/install-greeter`, `scripts/greeter-preview` |
| `lock-preview.qml` | Lock screen preview | `scripts/lock-screen` |
| `color-reference.qml` | Color scheme reference | `scripts/color-reference` |
| `sound-studio.qml` | Sound Studio, for editing the sound tokens | `quickshell -p sound-studio.qml` |
| `social.qml` / `social-check.qml` | Social demo app / its spec check | `modules/social/README.md` |
| `kids-space.qml` | Kids Space, a full-screen launcher for a young child | `scripts/launch-alvarium-app kids`, `org.alvarium.KidsSpace.desktop` (`scripts/install-kids-space`), `scripts/kids-session`, `modules/kids/README.md` |
| `welcome.qml` | First-login Welcome: is this account for a grown-up or a child? | `scripts/alvarium-welcome`, `modules/accounts/README.md` |
| `installer.qml` | Graphical installer: packages, Hyprland config, your name and photo, login screen, other accounts | `scripts/alvarium-installer`, `modules/installer/README.md` |

`test.html` is a standalone Material 3 generative wallpaper page, not part of the shell.

## Directories

| Directory | Contents |
|---|---|
| `components/` | Reusable Material 3 controls and layouts, with per-component `.md` docs and audits. Registered through `components/qmldir`. |
| `modules/` | Product surfaces: `bar` (top bar, shelf, panels, notifications), `lock`, `login`, `settings`, `colors`, `files`, `music`, `player` (includes a native mpv/MPRIS bridge in `native/`), `social`, `kids` (Kids Space), `accounts` (adult and child accounts, Welcome, polkit prompt). |
| `scripts/` | Helper processes and CLI tools; `scripts/tests/` holds their tests. `LAUNCHING.md`, `SCREEN-RECORDING.md` and `CASTING.md` document the bigger ones. |
| `session/` | Hyprland configs the Alvarium login session picks from: `adult.lua`, `child.lua`, `welcome.lua`. |
| `system/` | Files `scripts/install-alvarium-system` installs outside the checkout: the Alvarium session entry, the accounts polkit policy and helper wrapper. |
| `greeter/` | greetd greeter: QML window plus Python auth transport. |
| `sddm/` | SDDM theme exported from the same design system; `scripts/install-login-sync` keeps the installed copy following the wallpaper and colors (see `sddm/README.md`). |
| `design-system/` | `tokens.json`, the shared token source for the web package, and the sound tokens, checked by `sound.schema.json`, that `scripts/alvarium-sounds` builds into `assets/sounds/`. |
| `alvarium-web/` | Alvarium CSS: a dependency-free CSS framework built from the shared tokens. |
| `integrations/` | Generated GTK and Kitty theme exports. |
| `hypr/` | Project-local Hyprland fragments and hyprbars plugin builds. |
| `themes/` | Custom color theme definitions. |
| `assets/` | Fonts, icons, images, shapes and cursors. |
| `tests/` | Shell-level QML tests. |
| `artifacts/` | Local screenshots and logs written by tests and captures (gitignored). |
| `docs/` | `ALVARIUM-WHITE-PAPER.md`, `LIVE-NOTIFICATIONS.md`. |

## Not in git

Ignored by `.gitignore`: the `.venv*` Python environments (`colors`, `cast`, `icons`, and `modules/music/.venv`), `__pycache__`, `.cache/` (generated palettes, artwork color caches, font instances) and `assets/video/` (a large test clip for the player).

`settings.json` is ignored too: the shell rewrites it whenever a setting changes, and falls back to built-in defaults when it is missing. So is `kids-space.json`, the Kids Space settings.

The VM experiment that used to live in `gbrunch-work/` is now at `~/vm/gbrunch-work`.

## External integration boundaries

The active Hyprland configuration is outside this project at `~/.config/hypr/hyprland.lua`. Its template is `session/adult.lua`: `scripts/install` (the terminal installer, run by `install.sh`; see README.md) and the graphical installer write it from there with `/opt/alvarium` replaced by the checkout, so new Alvarium keybinds and rules belong in `session/adult.lua` too. It sets `ALVARIUM_ROOT`, which `hypr/pip.lua` and `hypr/titlebars.lua` read. `integrations/kitty/kitty.conf` and `integrations/wireplumber/` are the other files the installer copies out; `scripts/backup-state` saves the state that lives outside git. Installed `.desktop` files live in `~/.local/share/applications`. System SDDM/greetd deployment and installed Kitty/GTK settings consume exports from this project rather than live inside it.

## Navigation notes

- Start with `shell.qml` to see what is actually instantiated. A file being in the tree is not proof it participates in the current UI.
- Main design-system sources are `Units.qml`, `Typography.qml`, `Motion.qml`, `ElevationStyle.qml`, `MaterialSymbols.qml`, `Colors.qml` and `components/Theme.qml`.
- Main reusable slider and progress implementations are `components/Sliders.qml` and `components/Progress.qml`.
- Main settings implementation is `modules/settings/SettingsApp.qml`; its local control files wrap the shared library.
- Main Quick Settings implementation is `modules/bar/QuickSettingsPanel.qml`.
- Component documentation contains historical text in places; consult the current QML when exact behaviour matters.
- Preserved corner-rounding plugin binaries in `hypr/hyprbars/` are historical artifacts, not a recommendation to load them.
