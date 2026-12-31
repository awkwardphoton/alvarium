# Alvarium installer

A graphical installer for Alvarium, built from the same Material components as the shell. It walks through seven steps: Welcome, This computer (packages), You (name and photo), Options, Review, Install and Done.

## Running it

```bash
scripts/alvarium-installer              # install for real
scripts/alvarium-installer --dry-run    # change nothing; each step says what it would do
scripts/alvarium-installer --prefix DIR # write your files under DIR; system steps are only described
```

Run it as yourself, not with sudo. If Quickshell, Python or polkit is missing, the launcher installs them first with `sudo pacman` in the terminal, and then opens the window. The log goes to `~/.local/state/alvarium/installer.log`.

## What it can set up

- **Packages**: the missing ones from the list in `scripts/alvarium_install.py` (needed, recommended and optional), installed with `pacman --needed`.
- **Hyprland**: writes `~/.config/hypr/hyprland.lua` from `session/adult.lua`, pointing at this checkout, if you don't have one. If you already have one, it can replace it, keeping a dated `.alvarium-backup-` copy beside it.
- **You**: your display name and photo for the shell (`lockscreen.userName` and `userImage` in `settings.json`), with the photo cropped to a centred 512 px square in `~/.local/share/alvarium/avatar.png` and copied to `~/.face`. Optionally (needs the administrator password) it also sets your account's full name (`usermod --comment`) and picture (`/var/lib/AccountsService/icons/<you>`), so login screens and other apps show them.
- **Apps and cursors**: the per-app `install-*` launchers and `install-cursor-theme`.
- **Python environments**: `.venv-colors`, `.venv-icons` and `.venv-cast`.
- **Login screen**: `install-sddm` (with optional login-theme sync, the system half of `install-login-sync`) or `install-greeter`. These take effect at the next boot.
- **Everyone on this computer**: `install-alvarium-system`, with the children you tick.

## How it works

`installer.qml` → `modules/installer/Installer.qml` builds a plan from your choices. `scripts/alvarium-install` (run as you) carries it out and streams JSON lines back to the window (see `scripts/alvarium_install.py`). All the root work goes in a single batch to `scripts/alvarium-install-root` through `pkexec`, so you are asked for the password once. Alvarium's `PolkitPrompt` shows that prompt, or the shell's own prompt does if the shell is running. The root helper acts only for the account that ran pkexec, installs only packages on the list, and reuses the existing `install-*` scripts. If a step fails, the install stops there and shows the log. **Try again** reruns the plan and skips the steps that already finished.

## Tests

- `python3 -m unittest test_alvarium_install` (in `scripts/tests`, and part of `scripts/run-tests`): plans, the root batch, the profile merge and the generated Hyprland config.
- `scripts/tests/run-installer-runtime`: walks every page against a throwaway prefix, then tests a failure and Try again. It needs a Wayland session. `INSTALLER_CAPTURE=<dir>` saves a screenshot of each page.
