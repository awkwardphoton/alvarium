# AuraField

GPU-rendered loading veil, modelled on the field Pixel phones show over the
wallpaper while the launcher loads after boot: a translucent, milky layer whose
thickness follows two soft octaves of Perlin noise. Thick patches wash the
content behind out; thin ones let it show through. Time moves through the
third noise axis, so the patches reshape in place rather than slide. The
showcase centres the morphing LoadingIndicator over it. No preferred
dimensions: size it with anchors or a layout. All colors default to shell
theme tokens and update live.

```qml
import "components/universal" as Universal

Universal.AuraField {
    anchors.fill: parent
    shown: !shellReady
}
```

`colorA` is the veil color, `Theme.inverseSurface` by default (milky over dark
content, smoky over light); `colorB` (default `colorA`) drifts in across the
field. `colorBg` defaults to transparent so the content behind shows through;
give it a color to draw the field on an opaque surface. `auraOpacity`
(default 0.75) is the veil's opacity at its thickest. `auraScale` controls noise
frequency (default 2.5; larger values give smaller patches). Set `shown` to
false to dissolve the veil and true to bloom it in from its thickest patches.

Optional sparkles, off by default: `sparkleAmount` (0–1) twinkles points of
light over the thickest patches, each a `sparkleCoreColor` core
(`Theme.primaryFixed`) inside a `sparkleColor` halo (`Theme.primary`), with
`sparkleSize` as the core radius (default 2 dp).

`driftSpeed` is the orbital travel rate in radians per second. Zero stops
motion; `running` can pause it. The time loop follows a periodic domain so its
position and velocity match at the boundary. Timing derives from
`Motion.durationExtraLong4`.

The Qt 6 ShaderEffect consumes the bundled baked shader. After editing GLSL,
rebuild it from the Alvarium root:

```sh
/usr/lib/qt6/bin/qsb --qt6 -o components/universal/shaders/ambient-loading.frag.qsb components/universal/shaders/ambient-loading.frag
```

The pack includes SPIR-V, OpenGL, Direct3D, and Metal variants.

`AmbientLoadingBackground` remains as a compatibility alias. The showcase Aura Field page provides a fullscreen overlay preview with Escape and a close button.
