# ButtonGroup

Invisible horizontal container for shared `Button` components. Color stays on each button.

- `arrangement`: `Connected` (2dp gaps) or `Separated` (Material's standard group).
- `size`: `ExtraSmall`, `Small` (default), `Medium`, `Large`, `ExtraLarge`.
- Heights: 32, 40, 56, 96, 136dp. `buttonHeight` remains overridable.
- Standard gaps: 18, 12, 8, 8, 8dp. `spacing` remains overridable.
- `defaultShape`: `Round` (default) or `Square`.
- `checkedShape`: shape of a selected button; defaults to the inverse of `defaultShape`. Set `Round` on a round connected group for the expressive behaviour where the selected button becomes fully round.
- Square/connected inner radii: 4, 8, 8, 16, 20dp.
- `selection`: `Actions`, `Single`, `Multiple`; `selectionRequired` prevents clearing the last selected button through activation.
- `widthInteraction`: true by default. Standard groups transfer 15% of the pressed button's natural width from its immediate neighbours, with Motion's fast spatial spring. Connected groups never transfer width. This multiplier is a local tuning choice.
- Toggle selection reverses round/square shapes. Press uses the size's square radius; corner transitions use Button's Motion settings.
- `layoutDirection`, `accessibleName`, `checkedButton`, `checkedButtons`, `activated(index,button)`.

Legacy `shape: Standard/Expressive` is retained for source compatibility; use `defaultShape` for the current shape configuration. Existing explicit size, spacing and tile shape overrides continue to work.

```qml
UI.ButtonGroup {
    arrangement: UI.ButtonGroup.Separated
    defaultShape: UI.ButtonGroup.Round
    size: UI.ButtonGroup.Medium
    selection: UI.ButtonGroup.Single
    selectionRequired: true
    UI.Button { text: "Day"; checked: true }
    UI.Button { text: "Week" }
    UI.Button { text: "Month" }
}
```

Reference: https://m3.material.io/components/button-groups/specs
