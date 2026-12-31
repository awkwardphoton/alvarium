# Alvarium Cursors

An installable Linux Xcursor theme built from these original five SVGs. The
source artwork is unchanged. Its theme ID is `Alvarium-Cursors`; its displayed name
is **Alvarium Cursors**.

| SVG | Cursor role | Hotspot in the 24×24 source |
| --- | --- | --- |
| arrow.svg | default / left_ptr | 4, 4 |
| hand.svg | pointer / hand2 | 9.5, 3 |
| text.svg | text / xterm | 12, 11 |
| crosshair.svg | crosshair | 12, 12 |
| plus.svg | cell / plus | 12, 12 |

The manifest `theme.json` defines the hotspots, aliases and sizes. Each cursor
contains 16, 24, 32, 40, 48, 64 and 96px variants with proportional hotspots.
Pixels use premultiplied alpha so antialiased edges work correctly. Missing
cursor roles, such as busy and resize, inherit from Adwaita.

From the Alvarium project root:

```sh
scripts/build-cursor-theme
scripts/install-cursor-theme
```

The installer uses `$XDG_DATA_HOME/icons/Alvarium-Cursors`, defaulting to
`~/.local/share/icons/Alvarium-Cursors`. It does not change the active cursor theme.
`--prefix /another/icons/directory` installs elsewhere.

Build outputs:

- `build/Alvarium-Cursors/`: complete theme directory, including relative aliases.
- `build/Alvarium-Cursors.tar.gz`: portable installable archive; extract into your
  user icons directory.
- `build/preview.png`: the supplied artwork shown against light/dark backgrounds.

Requirements for rebuilding: Python, Pillow (`python-pillow`), `rsvg-convert`
(`librsvg`), and `libXcursor`. The builder uses libXcursor's own writer/reader to
compile and validate every image; `xcursorgen` is not required. Installing the
prebuilt archive only requires extracting it.

To try the theme in Hyprland after installation:

```sh
hyprctl setcursor Alvarium-Cursors 24
```

For persistent selection, set `XCURSOR_THEME` to `Alvarium-Cursors` alongside your
existing `XCURSOR_SIZE` environment setting. This package is an Xcursor theme,
including compatibility with applications that draw their own pointers, rather
than a native hyprcursor package.

References: [Xcursor API](https://xorg.freedesktop.org/releases/X11R7.5/doc/man/man3/Xcursor.3.html)
and [Hyprland cursor configuration](https://wiki.hypr.land/hypr-ecosystem/user/hyprcursor/).

To apply the theme consistently across Hyprland and application windows, run
`scripts/activate-cursor-theme` (optionally `--size 32`). This sets GTK 3/4 and
GSettings cursor preferences, the user session activation environment, legacy
Xcursor default lookup, and the Hyprland environment/startup selection. Existing
configuration files are backed up under a printed `/tmp/alvarium-cursor-settings-*`
directory. Applications which already cached their cursor may need reopening;
logging out and in refreshes all existing launcher environments.
