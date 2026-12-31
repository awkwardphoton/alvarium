# Switch

```qml
UI.Switch {
    checked: false
    icons: ["cross", "tick"]
    Accessible.name: "Example setting"
    onToggled: saveSetting(checked)
}
```

Track: 52×32dp, full corners, 2dp outline using Theme.outline while off; the selected track has no outline. The layout/touch target is 52×48dp around the 52×32dp track. Off thumb: 16dp without an icon, 24dp with an icon; on thumb: 24dp; pressed thumb: 28dp. The thumb is fully rounded, with centres at 16dp and 36dp along the track (mirrored by the underlying Qt control in RTL).

Off colors: surfaceContainerHighest track, outline thumb, surfaceContainerHighest icon. On colors: primary track, onPrimary thumb, primary icon. Optional `icons` is `[off, on]`, with empty array by default. Icons use Material Symbols at 16dp; cross/tick map to close/check. State changes animate with Motion.durationShort3 and easingStandard. Native Qt Quick Controls Switch supplies pointer, drag, keyboard and checked/toggled semantics. Labels can be supplied by a surrounding SettingsRow.

Disabled track/outline use onSurface at 12%, and the thumb uses onSurface at 38%. A 40dp hover/focus/press state layer follows the thumb. Native `text` is supported as an adjacent onSurface label, including RTL placement.
