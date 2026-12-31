# Alvarium Material styles audit

Reviewed 19–20 October 2026 against the rendered Material 3 Styles guidance. This is the styles follow-up to `MaterialCatalogueAudit.md`.

## Scope and interpretation

Reviewed color, elevation, icons, motion, shape, spacing and typography. Changes apply to shared tokens, reusable components and their consumers in Settings, Showcase, Files, Nebula, Video, launcher, shell panels and lock-screen presentation. Material permits product customization; previous explicit Alvarium dimensions, icon defaults, loading choreography and pinned light/dark contexts remain deliberate overrides.

This is an implementation audit, not a certification of every screen, translation or accessibility configuration. Validation and remaining platform differences are recorded below.

## Additions and corrections

### Logical dimensions and scalable text

- `Units.dp()` now returns logical coordinates with an optional product-density multiplier, default 1. It no longer multiplies by screen DPR. Qt already applies device scaling to its scene graph.
- Fractional dimensions are preserved instead of rounded globally. This matters for 1.6dp wave amplitudes, tracking and fractional display scaling; integer properties still round where their own API requires it.
- `Units.sp()` adds independent text scaling. Display settings expose 80–150% text size and persist it through `ShellSettings`.
- `Units.fullRadius(width,height)` and `nestedRadius(outer,padding)` resolve full and optically nested corners from actual dimensions.
- The old `Units.displayLarge` compatibility font size also observes text scaling.

### Typography

- Replaced fifteen repeated font definitions with `TypeStyle.qml`, retaining the existing `Typography.body.medium.font` and `md.sys.typescale["body-medium"]` APIs.
- Font sizes now use logical pixels scaled through `Units.sp()`. Previously the nominal Material numbers were assigned to Qt point sizes, producing a larger physical font at typical desktop DPI.
- Corrected Display Large tracking to −0.25. All fifteen baseline sizes, weights, tracking and nominal line heights follow the scale below.
- Added fifteen emphasized styles at `Typography.emphasized` and `Typography.md.sys.typescale.emphasized`. Emphasis is optional, rather than silently making every component bold.
- Exposed independently configurable brand/plain font families; both default to the bundled Google Sans Flex. Material allows a branded typeface; Roboto remains the official baseline, not a requirement to discard Alvarium branding.
- Emphasized display/headline/title-large/body styles use weight/wght 500. Emphasized title-medium/title-small/labels expose static weight 700 and variable wght 600, following the published distinction.
- Added `TypeText.qml`, which applies the token's line height as well as its font. Adopted it in 229 existing text items, plus shared card and settings-row text. Conditional/custom display fonts remain explicit.
- Added configurable script-height support: small ×1, medium ×1.07, large ×1.3, extra-large ×2. Locale heuristics select a conservative category; applications can override it for their actual script/font, particularly Nastaliq.
- Migrated remaining ordinary text in recording options, cast/power dialogs, quick audio controls, notification bodies and Files headings to named type styles. Custom large clock presentation and icon glyph sizes remain separate.
- Time-picker numerical fields use the same independent font scaling. Video's subtitle-size selector labels nominal sizes as sp rather than pt.

| Style | Size (sp) | Line height (sp) | Baseline weight | Tracking (sp) |
|---|---:|---:|---:|---:|
| Display large | 57 | 64 | 400 | −0.25 |
| Display medium | 45 | 52 | 400 | 0 |
| Display small | 36 | 44 | 400 | 0 |
| Headline large | 32 | 40 | 400 | 0 |
| Headline medium | 28 | 36 | 400 | 0 |
| Headline small | 24 | 32 | 400 | 0 |
| Title large | 22 | 28 | 400 | 0 |
| Title medium | 16 | 24 | 500 | 0.15 |
| Title small | 14 | 20 | 500 | 0.1 |
| Body large | 16 | 24 | 400 | 0.5 |
| Body medium | 14 | 20 | 400 | 0.25 |
| Body small | 12 | 16 | 400 | 0.4 |
| Label large | 14 | 20 | 500 | 0.1 |
| Label medium | 12 | 16 | 500 | 0.5 |
| Label small | 11 | 16 | 500 | 0.5 |

Compatibility note: `TypeStyle.pointSize` is retained as the nominal Material number for existing consumers; it is no longer passed to `Qt.font.pointSize`. New code should use the complete `.font` or `.pixelSize`/`.lineHeightPixels` as appropriate.

### Color roles and state layers

- Added coherent HCT tonal-spot baseline light/dark schemes generated from #6750A4 at standard contrast. These replace the unrelated fallback colors previously mixed across the startup palette.
- Palette loading merges with the fallback for the selected mode, so a missing/unready dark palette has dark role values immediately.
- All 48 supported generated role keys are validated for both schemes before accepting a custom, wallpaper or workspace palette. Malformed/incomplete data retains the previous valid palette. Metadata is not mistaken for a color role.
- Existing role aliases and deprecated compatibility roles remain available to avoid breaking consumers; surface-container roles remain the preferred surface hierarchy.
- Added shared sRGB relative-luminance and contrast calculations, semantic on-color pair diagnostics and `Colors.contrastWarnings`. The showcase displays ratios; warnings below 4.5:1 are advisory rather than silently rejecting a chosen contrast setting. The Material role-pair minimum is 3:1; normal-size AA text has the stronger 4.5:1 requirement.
- The palette-reference swatches now choose emergency black/white ink using gamma-correct contrast rather than a simple RGB brightness threshold. Explicit foreground-role mappings still win.
- Removed fixed icon/shadow defaults in favor of onSurface/shadow roles. Recording status now uses error/onError; microphone status uses tertiary/onTertiary. Artwork shading uses the scrim token with explicit alpha.
- Lock-screen surfaces, text and selection colors now derive from dark role values instead of fixed hex colors. Password dots retain the requested secondaryFixed role.
- Added shared state opacities: hover .08, focus/press .10, drag .16, disabled content .38 and disabled container .12. Common buttons, switch and menu state layers consume the helper; Theme's former .4 disabled alias is corrected to .38.

### Shape

- Completed the ten-step corner vocabulary: none 0; extra-small 4; small 8; medium 12; large 16; large-increased 20; extra-large 28; extra-large-increased 32; extra-extra-large 48; full resolved from dimensions.
- Replaced matching literal rectangle radii throughout shared components and shell/app consumers with the existing `Units.md.sys.shape.corner` tokens, preserving their rendered values.
- Added `ShapeStyle.corners()` for uniform and asymmetric top/start/end presets. Start/end mirror for RTL. Added `ShapeStyle.inset()` for nested corners.
- Existing 35 named shape outlines/SVG specimens and compatible aliases already cover the expressive shape library; they were retained. The custom loading indicator's morph sequence and geometry are preserved.
- Cut corners are an optional product customization in the guidance, not a replacement for Alvarium's rounded family. No global cut-corner renderer was introduced.

### Spacing

- Added `Spacing.qml` and canonical `md.sys.measurement.space*` access: space100 = 8dp; nested 25/50/75/125 = 2/4/6/10dp; whole steps through space900 = 72dp.
- Added local space150/space250 extensions for existing 12/20dp spacing, plus content/section aliases.
- Migrated matching gaps/padding in components, app screens and layouts to these tokens. Layout breakpoints remain logical 600/840dp; canonical margins and pane gaps consume spacing tokens.
- User-defined distances such as shelf's 22dp divider margins, panel offsets and launcher arrangement remain explicit product specifications.

### Elevation

- Confirmed six levels with 0/1/3/6/8/12dp nominal heights. Added an explicit level-to-height API and a separate surface-container hierarchy helper.
- Existing dual ambient/key shadow geometry was retained. Shadow color now uses the active semantic shadow role rather than selecting the dark scheme directly.
- Elevation does not automatically tint every surface. The legacy surfaceTint role is retained only for compatibility; no new tint overlays were added.
- Existing component elevations from the preceding component audit remain in place. Hyprland window shadows remain disabled as previously requested.

### Icons

- Retained the requested variable Material Symbols Outlined font and global defaults: FILL 1, wght 400, GRAD 0, opsz 24.
- Added normalization to the supported axes: fill 0–1, weight 100–700, grade −50–200 and optical size 20–48. Both font-cache keys and rendered font weights use normalized values.
- `MaterialIcon` defaults to onSurface instead of a fixed pale hex. Slider inset icons now use this shared renderer.
- Showcase examples demonstrate 20/24/40/48 optical sizes. Automatic negative dark-mode grade was not imposed over the explicit grade-0 preference. App/source artwork and brand SVGs remain artwork.

### Motion

- Confirmed the existing Standard profile, then added a selectable Expressive profile. Display settings persist the selection. Standard remains the default and keeps existing spring values.
- Standard spatial fast/default/slow: damping .9, stiffness 1400/700/300. Expressive spatial: .6/800, .8/380, .8/200. Both effects families use damping 1 and stiffness 3800/1600/800.
- Existing flat spring names now resolve through the active profile; canonical `md.sys.motion.spring` composites are exposed. The independently tuned loading spring remains unchanged.
- Added the missing two-segment emphasized curve, official non-overshooting effects fallbacks and the published standard/expressive curve-duration fallback table via `Motion.fallback()`.
- Kept all sixteen existing duration tokens and custom requested timings. `Motion.duration()` provides duration scaling and immediate finite transitions under reduced motion.
- Finite shared/app/shell transitions use the policy; reusable Behaviors respect reduced motion. Loader/aura decorative motion pauses, wavy drift pauses, indeterminate progress uses a stationary specimen, and scrollbar/seek jumps bypass spring interpolation when reduced motion is active. Direct dragging remains attached to input.
- Added a persistent Reduce motion setting. The showcase's preview switch is local to that process.

Important platform boundary: Qt `SpringAnimation.spring` and `damping` are not the same physical units/ratio as Android's mass–spring system. Existing spatial animation tuning is retained in a named `Motion.qtSpring()` adapter instead of scattered `/100` expressions. This is a visual compatibility mapping, not a claim of identical physical trajectories. Official curve fallbacks are available for non-interactive transitions. Replacing Qt's integrator with a velocity-preserving physical solver would be a separate behavioral change requiring animation review.

## Showcase

Added **Styles and tokens** to the standalone showcase navigation. It contains live semantic color pairs/contrast ratios, symmetric and asymmetric corner specimens, spacing samples, all fifteen baseline/emphasized type pairs, six elevation levels, icon optical sizes and standard/expressive motion specimens. Screenshots were reviewed on workspace 9.

## Deliberate overrides and limits

- The top bar's normal light colors, full-screen dark colors and Video's light-theme subtitle colors remain pinned as requested.
- Files icons retain the specifically requested primaryContainer-on-onPrimary pairing. That is a product override, not the normal Material onPrimaryContainer/primaryContainer semantic pair; arbitrary dynamic schemes can reduce its contrast.
- Custom shelf/top-bar sizing, slider geometry, progress waves, tooltip timing and loading-indicator choreography remain product choices. They are not represented here as official component defaults.
- The separate greeter can bootstrap without the shell's Quickshell color service. Its password helper exposes semantic color overrides; shell wrappers supply tokens. Greeter fallback literals are still present for isolated startup.
- Language-height support does not establish that every fixed-height control has been tested in every script or at maximum font scaling. Conditional/custom font content and platform-native dialogs need further locale/accessibility QA.
- Motion preferences do not rewrite compositor configuration or synchronize OS accessibility settings automatically.
- Full color-vision, screen-reader and physical HiDPI-monitor testing were not performed. A 2× Qt scale test verifies logical-unit behavior.

## Validation

The new styles suite checks both font scales, type metadata, RTL corners, spacing, elevation, contrast, palette rejection, icon bounds, motion selection and reduced-motion updates. Existing catalogue/interaction suites are retained; a stale Files test assertion was corrected to match its existing `nested needle.txt` fixture.


## Sources

- [Styles index](https://m3.material.io/styles)
- [Color system](https://m3.material.io/styles/color/system/how-the-system-works), [roles](https://m3.material.io/styles/color/roles)
- [Typography scale and tokens](https://m3.material.io/styles/typography/type-scale-tokens), [applying type](https://m3.material.io/styles/typography/applying-type)
- [Corner scale](https://m3.material.io/styles/shape/corner-radius-scale), [shape morph](https://m3.material.io/styles/shape/shape-morph)
- [Spacing](https://m3.material.io/styles/spacing/overview), [spacing tokens](https://m3.material.io/styles/spacing/tokens)
- [Elevation tokens](https://m3.material.io/styles/elevation/tokens), [applying elevation](https://m3.material.io/styles/elevation/applying-elevation)
- [Applying icons](https://m3.material.io/styles/icons/applying-icons)
- [Motion physics specifications](https://m3.material.io/styles/motion/overview/specs), [legacy easing/duration](https://m3.material.io/styles/motion/easing-and-duration/applying-easing-and-duration)
- [Qt high-DPI coordinates](https://doc.qt.io/qt-6.8/highdpi.html), [Qt spring parameters](https://doc.qt.io/qt-6/qml-qtquick-springanimation.html)
