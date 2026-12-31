# Dynamic colors

`Colors.qml` supplies shared Material 3 color roles to quick settings, notifications, tooltips, the shelf, keyboard layout chip and default app icons. Per-app/category icon overrides still take precedence. Microphone and recording status colors remain fixed.

## Settings

Edit `ColorSettings.qml`:

- `source`: `"wallpaper"` follows awww; `"manual"` uses `seedColor`.
- `seedColor`: six-digit hex, also used when no wallpaper is available.
- `mode`: `"light"` or `"dark"` for panels. The shelf uses the dark palette in both modes.
- `variant`: `"tonalspot"`, `"vibrant"`, `"expressive"`, `"neutral"`, `"fidelity"`, `"content"`, `"monochrome"`, `"rainbow"`, or `"fruitsalad"`. Fidelity and content keep the source color recognizable; monochrome is grayscale.
- `contrast`: -1 to 1; 0 is standard Material contrast.

Example manual settings:

```qml
property string source: "manual"
property string seedColor: "#566383"
property string mode: "light"
```

The random-wallpaper script prepares and applies the new palette before starting the wallpaper transition. Failed palette preparation leaves the current wallpaper in place. Changes made outside that script are checked every 10 seconds. With multiple wallpapers, the first available output by name supplies the shared palette. Image colors are generated with Material Color Utilities; expensive extraction is cached by file modification time and settings in `.cache/dynamic-colors.json`. Failures retain the previous palette, with built-in fallback colors at startup.

Foreground properties use names such as `primaryText` and `surfaceText`, mapping to Material's `on_primary` and `on_surface` roles. Avoid QML properties named `onSurface` or `onPrimary`, which can be interpreted as signal handlers.

## Dependencies

The generator uses a private Python environment, leaving system packages untouched:

```sh
python3 -m venv --system-site-packages .venv-colors
.venv-colors/bin/pip install -r scripts/color-requirements.txt
```

Recreate the environment after upgrading the system Python version.

## Inspect a palette

```sh
./scripts/dynamic-colors --source manual --seed '#566383'
./scripts/dynamic-colors --source wallpaper
```

These print JSON without changing the settings. Shared library palettes include both light and dark roles. The shell exports the active palette to Kitty and the Alvarium GTK theme. Qt application themes are not connected.
# Live color reference

Run `./scripts/color-reference` to open the light and dark color-role charts.
The window watches the generated palette and updates automatically when it changes.
Click any swatch to copy its hex value. On narrow tiled windows, scroll horizontally
to view the full chart, or maximise the window.

## GTK and browsers

`python3 scripts/gtk-theme --install` registers the generated themes in
`~/.local/share/themes`, preserves unrelated GTK settings, and selects the theme
through GTK settings and GSettings. The shell calls this exporter whenever the
active palette changes, including light/dark mode and workspace colors.
Two theme names, Alvarium-A and Alvarium-B, alternate to notify running GTK applications
of color updates. Generated GTK 3 and GTK 4 CSS lives in `integrations/gtk/themes`.

In Chrome, open `chrome://settings/appearance` and choose **Use GTK**.
In Firefox, open `about:addons`, select **Themes**, and enable **System theme — auto**.
Restart the browser if it does not pick up the newly installed theme. Browser
interfaces may map some colors differently; websites retain their own styling.
Libadwaita applications may ignore the custom GTK theme.

To revert, select your previous GTK theme (Adwaita was selected before installation)
in GSettings and GTK settings, and remove the GTK exporter Timer/Process and its
restart call from `Colors.qml` so the shell does not reapply Alvarium.

## Workspace colors

The Workspace colors quick setting samples the window only when exactly one
open window is on the focused workspace. Empty workspaces and workspaces with
multiple windows use the current wallpaper palette. Opening, closing or moving
windows updates this choice automatically. Floating and pinned windows count;
windows on other workspaces do not, unless pinned.
