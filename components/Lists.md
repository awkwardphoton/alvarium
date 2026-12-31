# Lists and ListItem

Extracted from the supplied local “Lists – Material Design 3.html”, including
the embedded common tokens and expressive list measurements. Colors map to
Alvarium Theme roles, sizes to Units.dp, typography to shared Typography tokens.

`Lists` arranges `ListItem` children vertically. `style` is `standard` (default)
or `segmented` (2dp gaps). `selectionMode` is `single-action` (default),
`multi-action`, `single-select`, or `multi-select`. `activated(item)` reports
row activation. Single-select keeps exactly one item selected after activation;
multi-select toggles items independently. Keyboard Space activates focused rows.

ListItem uses `text` as its required label and supports `overline`,
`supportingText`, `trailingText`, `leadingIcon`, `trailingIcon`, `avatarText`,
and `imageSource`. Custom Component slots are `leading`, `content`, `trailing`.
`checked` (also `selected`) controls selection; `enabled` controls interaction.
`divider` adds a 1dp outlineVariant divider with 16dp side insets.

Minimum heights: one line 56dp, two lines 72dp, three lines 88dp. `lines` can
override automatic classification. Rows grow to fit wrapped text or slots.
Horizontal padding 16dp; vertical padding 10dp; slot spacing 12dp.
Leading/trailing expressive icons 20dp, avatars 40dp. Images 56×56dp;
`mediaType: "small-video"` uses 100×56dp, `"large-video"` uses 114×64dp.
Media is displayed as a thumbnail; the component does not play video.
Three-line rows top-align slots; shorter rows centre-align them.

Segmented outer corners 16dp, inner corners 4dp. Selected corners all 16dp,
animated with durationMedium1 / easingStandard. Standard rows are square
unless selected. Unselected surfaces use surface; selected use secondaryContainer.
Label uses onSurface; supporting text and icons use onSurfaceVariant.
Selected content uses onSecondaryContainer. Avatars use primaryContainer /
onPrimaryContainer. Disabled foreground opacity .38, disabled state layer .10.
Hovered state layer .08; focused/pressed .10, colored onSurface. Focus ring
uses secondary, thickness 3dp, inset 3dp. Text uses body.large (label),
body.medium (supporting), label.small (overline/trailing), title.medium (avatar).

Custom interactive slots must provide accessible names and suitable targets.
Only use one selection interaction per item. Slots remain responsible for their
own state and accessibility. Expand/collapse, swipe-to-reveal and reordering
are described in the reference page but are not implemented in this first component.

```qml
UI.Lists {
    Layout.fillWidth: true
    style: "segmented"
    selectionMode: "single-select"
    UI.ListItem { text: "First"; leadingIcon: "inbox"; checked: true }
    UI.ListItem { text: "Second"; supportingText: "Supporting text" }
}
```
