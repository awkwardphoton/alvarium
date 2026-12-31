# ScrollBar

A reusable scrollbar bound to a Flickable. Defaults are `visibility: "interact"`,
`style: "standard"`, and `orientation: "vertical"`.

## Visibility

- `interact`: appears when the content scrolls, while dragging, or during a track-click
  spring animation. Remains visible for `hideDelay` after interaction stops (default
  Motion.durationExtraLong4, 1000ms), then fades out. Entrance uses durationShort3
  (150ms) / easingEmphasizedDecelerate; exit uses durationShort2 (100ms) /
  easingEmphasizedAccelerate. The hidden bar does not intercept pointer events.
- `fixed`: always rendered, including when all content fits. Dragging is disabled
  when there is no scroll range.

Interactive scrollbars are positioned as overlays, as siblings of the viewport,
not inside its scrolling content or as an extra column in a layout. `overlay`
reports whether interact mode is selected, and raises the bar's z value to 10.
The component cannot remove space allocated by an external layout: use the
anchored placement below. Settings and showcase use overlay placement throughout.

## Style

- `standard`: thumb only, using Theme.surfaceContainerHighest by default.
- `expressive`: Theme.primary thumb, split Theme.outlineVariant track, with 4dp
  gaps around the thumb and fully rounded segment ends.

`trackColor` and `thumbColor` can override the style's theme colors.

## Geometry and interaction

The vertical track fills its parent's height, 6dp wide; horizontal fills the
parent's width, 6dp tall. The thumb is 8dp thick, fully rounded, proportional
in length to the visible content fraction, with a 52dp minimum capped to fit.
It extends 1dp beyond the track at each extreme. When all content fits, it
fills the track. `thumbHeight` can override the calculated length for either
orientation; `thumbWidth` sets thickness. `minimumThumbLength`, `endOverhang`,
`handleGap`, and explicit dimensions are configurable.

Clicking the track centres the thumb using springFastSpatialStiffness (1400)
and springFastSpatialDamping (0.9). Dragging remains direct, preserves the grab
position and interrupts spring movement. Wheel notches move 64dp (`wheelStep`).
Content stays within its scroll bounds.

```qml
Item {
    Flickable {
        id: content
        anchors.fill: parent
        // ... scrollable content ...
    }
    UI.ScrollBar {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.rightMargin: Units.dp(1) // allow for the wider thumb
        flickable: content
        visibility: "interact"
        style: "standard"
        accessibleName: "Content scroll bar"
    }
}
```

The launcher explicitly retains fixed/expressive appearance and its 544dp height.
The scrollbar showcase has selectors for both visibility modes and both styles.
