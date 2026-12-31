# Material shape library

35 canonical SVG silhouettes corresponding to every label in the supplied Material reference. Filenames use lowercase kebab-case. Preview order matches the reference, five columns by seven rows.

| Row | Shapes / filename stems |
|---|---|
| 1 | circle, square, slanted, arch, semicircle |
| 2 | oval, pill, triangle, arrow, fan |
| 3 | diamond, clamshell, pentagon, gem, very-sunny |
| 4 | sunny, 4-sided-cookie, 6-sided-cookie, 7-sided-cookie, 9-sided-cookie |
| 5 | 12-sided-cookie, 4-leaf-clover, 8-leaf-clover, burst, soft-burst |
| 6 | boom, soft-boom, flower, puffy, puffy-diamond |
| 7 | ghost-ish, pixel-circle, pixel-triangle, bun, heart |

Each SVG has a 100 × 100 viewBox, a transparent background, and #1D1B20 fill. Paths are code-generated vector geometry; there are no embedded raster images or external resources.

Template data is adapted from [Google's MaterialShapes source](https://github.com/material-components/material-components-android/blob/master/lib/java/com/google/android/material/shape/MaterialShapes.java), licensed under Apache-2.0 (see LICENSE). The generator uses analytic circular fillets and cubic paths; Android's smoothing is approximated rather than exported from its rendering library. The SVGs should therefore be treated as matching silhouettes, not exact Android path exports.

Regenerate with `python3 assets/shapes/generate.py`. `preview.svg` is the labelled contact sheet. `ShapeGeometry.qml` contains the canonical `names`, compatibility `aliases`, and 256 equal-distance boundary samples per outline for QML shape morphing.

Earlier names remain available as compatibility SVGs and outline keys: `rounded-burst` → `12-sided-cookie`, `clover` → `4-leaf-clover`, `starburst` → `burst`, `soft-starburst` → `soft-burst`. The corrected `flower` now represents Flower; the old flower silhouette is named `8-leaf-clover`. The settings picker lists only canonical names. Saved avatar/icon names are normalized when preferences load.
