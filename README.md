# Alvarium

A Material 3 Expressive desktop shell for Hyprland, built with Quickshell and
QML: top bar, shelf, Quick Settings, notifications, lock screen, wallpaper
colors, and its own apps (Files, Music, Player, Studio, Jellyfin, Kids Space,
an assistant). It is made for Arch Linux.

How the code is organised: [PROJECT-MAP.md](PROJECT-MAP.md). Settings:
[SETTINGS.md](SETTINGS.md).

## Install

On a fresh Arch install with a user account that can use `sudo`:

```bash
curl -fLO https://raw.githubusercontent.com/awkwardphoton/alvarium/main/install.sh
```

```bash
bash install.sh
```

That puts the newest release in `~/.config/alvarium` and sets it up. Later
releases arrive in Settings › System update. To work on Alvarium itself, clone the
repository there instead and run its `install.sh`; a clone follows `main` until
you update it from Settings.

Or install a whole new system from the Alvarium install ISO, attached to each
[release](https://github.com/awkwardphoton/alvarium/releases) (or build one
with `sudo scripts/build-iso`). Online, it lists the releases on GitHub and
installs the one you pick, with that release's wallpaper. It can encrypt the disk.

Set `ALVARIUM_DIR` to put Alvarium somewhere else, or `ALVARIUM_REPO` to clone it
from somewhere else.

Coming from Strix, Alvarium's earlier name? `scripts/migrate-from-strix` shows
what it would move (your checkout, data and Hyprland config, leaving `strix`
symlinks behind) and `--apply` does it. It never touches the boot splash.

The installer walks you through it in the terminal:

1. **Packages.** Installs what's missing from the list in
   [scripts/alvarium_install.py](scripts/alvarium_install.py) with
   `sudo pacman -S --needed`: Hyprland, Quickshell, awww, PipeWire, grim,
   slurp, wf-recorder, mpv, ffmpeg, the Python modules the scripts import,
   the Roboto and emoji fonts, and so on, plus Firefox if there is no browser
   yet. Nothing comes from the AUR. Alvarium's
   own fonts (Google Sans Flex, Material Symbols) are in `assets/fonts`.
2. **Your account.** Writes `~/.config/hypr/hyprland.lua` from
   [session/adult.lua](session/adult.lua), pointing at your checkout;
   sets up the Python environments (`.venv-colors`, `.venv-icons`, and
   optionally `.venv-cast` and `modules/music/.venv`); adds the Alvarium apps to
   your app launcher; builds and selects Alvarium Cursors; and writes
   `~/.config/kitty/kitty.conf`.
3. **Optional parts**, each asked about separately: the SDDM login screen
   (and keeping it in step with your colors), the Alvarium greeter, the Plymouth
   boot splash, Alvarium for every account (`/opt/alvarium`, grown-up and child
   accounts), Kids Space reading and voice, the Muse gadget, and the Pixel
   Buds output rule.

Then start Hyprland. Super+Shift+R reloads Alvarium and Super+L locks.

Useful options (`scripts/install --help` has them all):

| Option | What it does |
|---|---|
| `--dry-run` | Changes nothing and prints every command and file it would write |
| `--yes` | Takes the defaults without asking |
| `--with sddm,plymouth` / `--without cast` | Chooses parts up front; `--list` lists them |
| `--no-sudo` | Does your part for real and only prints the system (sudo) commands |
| `--prefix DIR` | Writes your files under DIR instead of your home, to try it out |
| `--restore FILE` | Brings back a backup made by `scripts/backup-state` (see below) |

You can run it again at any time. Packages already there are skipped, files
that are already right are left alone, and a file that differs is moved aside
as `NAME.alvarium-backup-DATE` before it is replaced. That includes your
`hyprland.lua`, so after editing it, pass `--without hypr` or copy your
changes into `session/adult.lua`.

### Boot and login changes

SDDM, the greeter and the boot splash change how the computer starts, so they
are off unless you say yes. The splash gets its own systemd-boot entry and is
tried on the next boot only. If that boot hangs, power off and on again and
the normal entry comes back. Once a splash boot has worked, make it the default
with `scripts/install-plymouth-theme --make-default`. If the login screen
won't start, switch to a text console (Ctrl+Alt+F3) and run
`sudo systemctl disable sddm` (or `greetd`).

### Moving to a new computer

On the old computer:

```bash
~/.config/alvarium/scripts/backup-state
```

This saves `~/alvarium-state-DATE.tar.gz`, readable only by you. It holds:
- `settings.json`, Kids Space choices, and the Files, Music and Jellyfin
  preferences
- the Pixel clock and weather fonts you copied into `assets/fonts`
- your monitor layout
- `~/.local/state/alvarium` and `~/.local/share/alvarium`: assistant chats,
  clipboard history, and sign-ins that are kept in files rather than a
  keyring
- `~/.face` and `~/Pictures/Wallpapers`

Add `--dry-run` to list what it would save. On the new computer:

```bash
~/.config/alvarium/install.sh --restore ~/alvarium-state-DATE.tar.gz
```

Sign-ins kept in a keyring (GNOME Keyring) are not in the backup. Add your
calendar again in Settings, sign in to Jellyfin again, and for Muse run
`scripts/muse-gadget token` and `scripts/muse-gadget pair`.

### Not covered

- The Jellyfin server and the local AI model the assistant talks to
  (koboldcpp, in the AUR) are separate installs. The Jellyfin app in Alvarium is
  only the client.
- The Pixel clock and weather fonts are Google's and are not in the
  repository (see `assets/fonts/clock/README.md`). They come back with
  `--restore`, and Alvarium falls back to Google Sans Flex without them.
- NVIDIA drivers and other hardware setup.

The graphical installer, `scripts/alvarium-installer`, does much the same in a
window once you're in a desktop session.

## Licence

Alvarium is free software under the [GNU General Public License v3.0](LICENSE).
Bundled third-party files keep their own licences: the fonts in
[assets/fonts](assets/fonts) (SIL Open Font License and Apache-2.0), the
Material shapes in [assets/shapes](assets/shapes) (Apache-2.0) and
[hypr/hyprbars](hypr/hyprbars) (BSD-3-Clause).
