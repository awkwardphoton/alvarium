# Material Symbols Outlined

`MaterialSymbolsOutlined.ttf` is Google's variable font downloaded from:
https://raw.githubusercontent.com/google/material-design-icons/master/variablefont/MaterialSymbolsOutlined%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf

License: Apache 2.0, included in `LICENSE-MaterialSymbols`.

`MaterialSymbols.qml` loads the font once and provides shared defaults: FILL 1, wght 400, GRAD 0, opsz 24. Its `axes` property exposes all four together. `MaterialIcon` exposes `fill` (0–1), `weight` (100–700), `grade` (-50–200), and `opticalSize` (20–48) for individual overrides. Slider inset icons use the same font and shared defaults.

Qt's direct variable-axis rendering produced distorted icon outlines. The singleton now requests an instance from `scripts/material-font-instance`, which uses fontTools in `.venv-icons` to bake the requested coordinates from the original variable font. Instances are cached under `.cache/material-fonts` and have unique family names to isolate Qt's glyph caches. Changing axis values automatically requests a matching instance. Install the helper dependency with `.venv-icons/bin/pip install -r scripts/material-font-requirements.txt` if rebuilding the environment.

Example:

```qml
MaterialIcon {
    icon: "mobile"
    iconSize: Units.dp(20)
    fill: 1
    weight: 400
    grade: 0
    opticalSize: 20
}
```

The standalone login scene uses `AlvariumSymbols-Filled400.ttf`, baked from the same
canonical variable font with FILL=1, wght=400, GRAD=0, opsz=24 by
`scripts/material-font-instance`. This matches the shell's Qt rendering workaround
and avoids distorted variable glyphs without requiring fontTools at login.
