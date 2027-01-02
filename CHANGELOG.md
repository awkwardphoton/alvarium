# Changelog

Each release is a tag on `main` (v1.0, v1.1, …) named after a plant, in
alphabetical order. `scripts/release` takes a version's notes from its section
here for the GitHub release. The install ISO isn't part of a release: it
downloads the release you pick from GitHub.

## Alvarium 1.0 · Agapanthus

The first public release, after the rename from Strix, with agapanthus as
the default wallpaper.

- A Material 3 Expressive desktop shell for Hyprland: top bar, shelf, Quick
  Settings, notifications, lock and login screens, and colors from your wallpaper.
- Its own apps: Files, Music, Player, Studio, Jellyfin, Kids Space and the Muse
  assistant.
- An install ISO that sets up Arch Linux with Alvarium, Tailscale and a
  firewall, can encrypt the disk, and lets you pick a release from GitHub without
  signing in.
- Settings › System update for system packages and Alvarium releases, including
  any new packages a release needs.
- A new account starts on the release's wallpaper, with Firefox, Kitty and Files on
  the shelf and a display scale that suits the screen.
- Coming from Strix: `scripts/migrate-from-strix` moves your account over.
