# Card

`Card` provides `elevated`, `filled` (default), and `outlined` variants.
All use 12dp corners, 16dp left/right padding, and start-aligned labels.
Vertical padding defaults to 16dp and is configurable. Child content is arranged
in a column and can use Qt Quick Layout attached properties.

Elevated cards use `Theme.surfaceContainerLow`; filled cards use `Theme.surfaceContainerHighest`. Elevated cards use
level-1 (1dp) elevation from the shared elevation system. Outlined cards use
`Theme.surface` with a 1dp `Theme.outlineVariant` border. Labels use
`Typography.title.medium` and `Theme.onSurface`.

Place cards with at most 8dp between them; `recommendedSpacing` exposes this
value for parent layouts. Width is determined by content or the parent layout.

```qml
RowLayout {
    spacing: Units.dp(8)
    UI.Card {
        Layout.fillWidth: true
        variant: "elevated"
        label: "Example"
        Text {
            text: "Supporting content"
            font: Typography.body.medium.font
            color: UI.Theme.onSurfaceVariant
        }
    }
}
```

Set `interactive: true` to enable pointer/keyboard activation and `clicked()`, hover/focus/pressed states and hover elevation. `dragged` exposes the dragged state layer and level-4 elevation. Disabled interactive cards ignore activation.
