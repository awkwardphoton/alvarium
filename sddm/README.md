# Alvarium SDDM theme (Qt 6)

The idle screen shows the wallpaper with the lock screen's large clock (sized by
the lock screen's clock scale setting). Any key or click opens a frosted,
lockscreen-style panel: 1382×776dp maximum, 28dp corners, blurred wallpaper behind
it. With a single account the picker is skipped and the password field opens
directly; with several, accounts appear as circular avatar tiles with name pills
and an arrow returns to them. The password column holds the 320×56dp field (with a
visibility toggle), inline status and errors (with a short shake on failure), a
Caps Lock warning, a full-width Sign in button and a desktop-session chip menu.
Below 640dp panel width it stacks. A keyboard-layout chip sits bottom left and
confirmed Restart/Shut down icon buttons bottom right. Blur and shadows are skipped
under software rendering so nothing disappears.
No guest or account-creation actions are shown because SDDM does not provide them.

The independent `tokens/` adapter provides semantic colors, density, typography,
spacing, shapes, state layers and Motion. `scripts/export-sddm-theme` refreshes
Motion, typography, state layers and spacing from canonical Alvarium sources, bundles
fonts/assets, snapshots the cached light/dark palette and saved appearance/motion/
font-scale preferences, and copies the current desktop wallpaper (as recorded by
the palette generator) into the export. It never requires
the greeter to access the user's home or run Quickshell/system services. Re-export
and install after changing shell settings. User avatars come from SDDM's user model;
configure per-user public faces through SDDM rather than sharing one private photo.

## Preview and validation

```sh
scripts/export-sddm-theme /tmp/alvarium-sddm-preview
sddm-greeter-qt6 --test-mode --theme /tmp/alvarium-sddm-preview
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software /usr/lib/qt6/bin/qmltestrunner -input sddm/tests
scripts/render-login [out-dir]
```

`scripts/render-login` exports the theme, loads the real `Main.qml` and `theme.conf`
with stand-ins for SDDM's context objects, and saves a screenshot of every state
(idle, password, failed, accounts, session menu, power dialog, compact) to
`/tmp/alvarium-login-render` by default. It fails if the wallpaper does not load, any
visible text renders as pure black, or the single/multiple account flows break.
Rendering is software-only, so blur and shadows are absent from the screenshots.
`sddm/tests/tst_theme_tokens.qml` checks every login color role against the palette.

Tests cover account selection, credential clearing, correct account/session
submission, busy-state protection, failed-login recovery, responsive layout and
screenshot rendering. Real PAM authentication and multi-monitor behaviour need
validation at an actual login; test mode does not authenticate.

## Arch installation

Run `scripts/install-sddm`. It requests sudo, installs Arch's Qt 6 SDDM package,
exports the portable Alvarium theme, backs up an existing Alvarium installation under
`/var/backups/alvarium-sddm/`, and enables SDDM for the next boot without starting it
or interrupting the current session. It refuses to replace another enabled display
manager. Select Hyprland at login; SDDM remembers the session selection. The greeter
uses SDDM's default display server, independently of the Hyprland Wayland session.

Recovery from a text console: `sudo systemctl disable sddm.service`.

## Shared presentation

The presentation now lives in `modules/login/LoginScene.qml` with styles in
`modules/login/styles/`. `sddm/Main.qml` only adapts SDDM's user/session/authentication
models. The Quickshell/greetd implementation and the shell's lock screen use the
same scene; see `greeter/README.md` and `modules/lock/README.md`. Existing SDDM exports remain a fallback for the greetd rollout.

## Keeping it in sync

`scripts/install-login-sync` (run as your normal user, after `install-sddm`) makes
the installed theme follow the shell's wallpaper, colors, light/dark mode and
lock-screen clock scale. It installs:

- `/usr/local/libexec/alvarium-sddm-sync`, a root helper (from `sddm/alvarium-sddm-sync`)
  that reads one JSON object on stdin and never reads your files. It keeps only
  hex color roles, a light/dark mode, a clock scale between 0.5 and 3 and PNG/JPEG
  wallpaper bytes, refuses symlinked targets, and atomically rewrites only
  `Palette.js`, the mode line of `Theme.qml`, `theme.conf` and `wallpaper.png`.
- `/etc/sudoers.d/alvarium-sddm-sync`, allowing your user to run only that helper,
  with no arguments, without a password.
- A user `alvarium-login-sync.path` unit watching `.cache/dynamic-colors.json`,
  `settings.json` and `themes/custom.json`, which runs `scripts/sync-login-theme`.
  The script skips the helper when nothing relevant changed
  (`--force` to push anyway, `--dry-run` to see what it would send).

QML changes still need `scripts/install-sddm`. To undo:
`systemctl --user disable --now alvarium-login-sync.path` and
`sudo rm /etc/sudoers.d/alvarium-sddm-sync /usr/local/libexec/alvarium-sddm-sync`.
