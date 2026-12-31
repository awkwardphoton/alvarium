# Progress

Seek-enabled linear progress indicators use the fast spatial spring for value
transitions (`Motion.springFastSpatialStiffness`: 1400,
`Motion.springFastSpatialDamping`: 0.9). Track clicks emit
`seekRequested(requestedValue)`; connect this signal to the owning value or
playback position. Thumb dragging preserves the grab offset and updates the
visual immediately, interrupting any spring animation. The media card and
showcase connect this signal to their seek controls. Non-seek indicators retain
their durationMedium1 / easingStandard value animation.

```qml
import "components" as UI

UI.Progress {
    width: Units.dp(190)
    style: "linear"
    behaviour: "determinate"
    thickness: Units.dp(4)
    shape: "wavy"
    seek: true
    value: 0.65
}
```

Options are `style` (linear or circular), `behaviour` (determinate or indeterminate), `thickness` (4dp or 8dp), `shape` (flat or wavy), and `seek` (false or true). Defaults are linear, determinate, 4dp, flat, and false.

Linear determinate rendering supports flat and wavy shapes. Circular determinate rendering supports flat and wavy rings, with a 4dp opening between its rounded start and finish. Track and progress use the chosen thickness (4dp by default). Circular indicators have no stop or seek thumb. Linear indeterminate rendering moves a segment across the track, growing from 12.5% width to 50% at the middle and shrinking back to 12.5% before exiting completely, waiting `Motion.durationExtraLong4` (1000ms), and repeating. It uses two times `Motion.durationExtraLong4` with `Motion.easingLegacyInOut` for a symmetric eased start and finish. Both flat and wavy shapes are supported; seek thumbs and stops are hidden. Circular indeterminate rendering continuously rotates clockwise around a full ring, growing and shrinking smoothly between 12.5% and 50% of its circumference. There is no fixed start/end opening or restart pause. A 4dp gap remains between the moving active arc and the inactive arc on either side. Rotation uses `Motion.easingLinear` over twice `Motion.durationExtraLong4` (2000ms); cosine growth provides matching smooth expansion and contraction. Both thicknesses and shapes are supported. Circular diameter defaults to 40dp for a 4dp stroke and 44dp for an 8dp stroke. Both strokes start at twelve o’clock and proceed clockwise, ending to the left of the start with a 4dp opening. Explicit width and height can override the diameter.

Linear indicators have no default width: set it explicitly or let the parent layout provide it. Both flat and wavy containers add 6dp to the track thickness, giving 10dp or 14dp. Flat tracks are vertically centred with no wave. Wavy tracks have a 40dp wavelength and the full wave fits inside. `motionEnabled: false` freezes wave motion.

`from`, `to`, and `value` define the progress range. The indicator and stop use primary; the inactive track uses secondary container. All ends are fully rounded. The stop defaults to a 4dp circle inset 2dp from the far edge, and can be hidden with `stop: false`. The default gap is 4dp.

`seek: true` shows a primary thumb with diameter equal to the track thickness plus 8dp (12dp for a 4dp track, 16dp for an 8dp track). The indicator reaches its centre; the inactive track leaves a gap after its edge. Seeking input is supplied by a surrounding Slider, as on the media card.

Circular wavy rings use 1.6dp radial amplitude and a 15dp wavelength on the active indicator only; the inactive track stays a smooth circular arc. Wavy diameters are 48dp for a 4dp stroke and 52dp for an 8dp stroke. The radius is inset by that amplitude so the wave and stroke fit within the 48dp/52dp wavy diameter. Start and end remain fixed to preserve the opening.

The circular inactive track begins 4dp beyond the active indicator, accounting for the rounded caps. The active wave tapers to the base radius at its ends to preserve that gap.

Changes in progress animate with `Motion.durationMedium1` (250ms) and `Motion.easingStandard`, for both linear and circular indicators. `animateProgress: false` makes updates immediate; the media card uses this while dragging so the thumb follows the pointer. Wave motion is controlled separately.

Indeterminate linear tracks leave a 4dp gap before and after the moving segment. Both inactive track pieces and the indicator retain fully rounded ends.

At the linear indeterminate exit, the gap closes gradually as the visible active segment disappears, allowing the inactive track to reach the edge continuously.

Before each linear indeterminate journey, the active indicator grows from zero to 12.5% width at the left edge over `Motion.durationMedium1` (250ms), using `Motion.easingStandard`, then begins travelling.

Determinate wave motion uses four times `Motion.durationExtraLong4`, giving a 4000ms wave cycle. Indeterminate wave motion retains its 3200ms cycle.
