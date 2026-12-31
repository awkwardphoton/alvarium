# Button

Material expressive button. Default: small, round, filled, action button.

`variant`: `elevated`, `filled`, `tonal`, `outlined`, `text`.
`size`: `Button.ExtraSmall`, `Small`, `Medium`, `Large`, `ExtraLarge`.
`shape`: `Button.Round` or `Button.Square`.
`symbol`: optional Material Symbols ligature, rendered with the shared variable font.
`checkable` / `checked`: native Qt toggle interaction; text style is intended for actions only.

| Measurement (dp) | XS | S | M | L | XL |
| --- | --- | --- | --- | --- | --- |
| Visible height | 32 | 40 | 56 | 96 | 136 |
| Horizontal padding | 12 | 16 | 24 | 48 | 64 |
| Icon size | 20 | 20 | 24 | 32 | 40 |
| Icon/label gap | 4 | 8 | 8 | 12 | 16 |
| Square corner | 12 | 12 | 16 | 28 | 28 |
| Pressed corner | 8 | 8 | 12 | 16 | 16 |

Round corners are full. Selecting a toggle reverses its resting round/square shape. Both shapes share the pressed radius. Motion uses existing Motion duration/easing settings; springShapeMotion remains available.

XS and S implicit height is 48dp for the hit target. Top/bottom insets keep the visible container at 32/40dp. Larger sizes use their visible height. Explicit caller dimensions override implicit sizing.

Color mapping:

| Style | Default/unselected | Selected toggle |
| --- | --- | --- |
| Elevated | surfaceContainerLow / primary | primary / onPrimary |
| Filled | primary / onPrimary (action); surfaceContainer / onSurfaceVariant (toggle) | primary / onPrimary |
| Tonal | secondaryContainer / onSecondaryContainer | secondary / onSecondary |
| Outlined | transparent / onSurfaceVariant, 1dp outlineVariant border | inverseSurface / inverseOnSurface |
| Text | transparent / primary | not a supported design configuration |

Disabled containers use onSurface at 12%; content uses onSurface at 38%. Outlined/text containers stay transparent. Hover state layer is 8%; focus/press 10%. Keyboard focus has a 3dp secondary outline 4dp outside the button. Elevated style uses shared elevation level 1, hover 2, disabled 0.

`backgroundColor`, `textColor`, `leftCorner`, `rightCorner`, padding and contentItem overrides are preserved. `prominent` remains a filled-treatment compatibility option. A surrounding ButtonGroup supplies size, shape and selection behaviour.

```qml
UI.Button {
    text: "Save"
    symbol: "save"
    variant: "filled"
    size: UI.Button.Medium
    shape: UI.Button.Round
    onClicked: save()
}
```

Reference: https://m3.material.io/components/buttons/specs
