# Custom shell theme

Edit `custom.json` directly to build your theme. It contains separate `schemes.light` and `schemes.dark` objects, with Material color roles such as `primary`, `on_primary`, `surface`, and `on_surface`. Set each color to a six-digit hexadecimal value, for example `"primary": "#566383"`. Keep the existing role names; `is_dark` is set automatically when loading each scheme.

The palette tile in Quick Settings enables this file. The dark-mode tile selects its light or dark scheme. Turning Custom theme off restores the configured color source. File edits reload automatically, and invalid edits retain the last valid palette. The shell never generates or overwrites this file.

The starter file is a snapshot of the existing palette, ready to customise.
