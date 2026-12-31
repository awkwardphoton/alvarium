# Loading indicator

```qml
UI.LoadingIndicator {
    running: busy
    shapeContainer: true
    size: Units.dp(80) // Optional; defaults to 28dp.
}
```

Matched to the supplied Material loading-indicator video: cycles through Soft burst → 9-sided cookie → Pentagon → Pill → Sunny → 4-sided cookie → Oval → Soft burst. The cycle is the same seven-shape loop, starting at Soft burst as in the clip. Uses the 4-sided cookie rather than the previously selected 4-leaf clover.

Each shape transition begins every 650ms (`Motion.durationLong4 + Motion.durationShort1`). Geometry and a 90° clockwise turn share a physical damped-spring response using Motion.springLoadingSpatialDamping (0.6) and Motion.springLoadingSpatialStiffness (200). Morph geometry clamps at the destination; spring overshoot drives a subtle scale response up to 1.1×. A slow continuous clockwise rotation is layered underneath, with one revolution every 4666.67ms (`Motion.durationExtraLong4 × 14/3`). The spring is normalized at the cycle boundary so endpoints match exactly.

`size` controls the settled shape diameter and defaults to 28dp in both contained and uncontained forms. The container scales proportionally (38dp at the default size). The existing `diameter` property remains available as an override. `peakScale`, `color`, and `running` can also be overridden. The layout footprint reserves diameter × 48/28, including space around the contained circle. `shapeContainer: true` supplies a stationary fully rounded primaryContainer background, with onPrimaryContainer for the active shape; otherwise the shape is primary. Showcase specimens use `size: Units.dp(80)`.

Outlines are normalized inside a rotational circle and matched by cyclic boundary-point alignment before interpolation. Hidden or paused indicators stop advancing their single frame clock. Accessibility announces Loading / In progress.

Reference motion was checked against the supplied local video and [AndroidX LoadingIndicator source](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/LoadingIndicator.kt). This is a QML adaptation using Alvarium's generated shape outlines, rather than an exact Android Morph-path export.

The layout footprint now reserves 48dp at the default 28dp specimen diameter (scaled proportionally by `size`), leaving margins around the 38dp contained circle. The existing reference-tuned shape diameter and motion are preserved.
