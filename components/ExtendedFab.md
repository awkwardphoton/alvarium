# ExtendedFab

Expressive extended floating action button for a primary action. Native Qt button pointer, keyboard, focus and accessibility behaviour. Width follows its icon and label.

| Token | Small (default) | Medium | Large |
| --- | --- | --- | --- |
| Height | 56dp | 80dp | 96dp |
| Corner radius | 16dp | 20dp | 28dp |
| Leading/trailing padding | 16dp | 26dp | 28dp |
| Icon size | 24dp | 28dp | 36dp |
| Icon/label gap | 8dp | 12dp | 16dp |
| Typography | title.medium | title.large | headline.small |

- `size`: `ExtendedFab.Small`, `Medium`, `Large`.
- `text`: action label; `symbol`: Material Symbols name, defaults to `edit`.
- `colorStyle`: `primaryContainer` (default), `secondaryContainer`, `tertiaryContainer`, `primary`, `secondary`, `tertiary`. Content uses the matching on-color token. `backgroundColor` and `textColor` can be overridden.
- Rest/focus/press elevation level 3 (6dp), hover level 4 (8dp). `lowered: true` uses level 1 (1dp), hover level 2 (3dp).
- State layer follows content color: hover 8%, focus/press 10%; transitions use Motion.durationShort3 and easingStandard. Keyboard focus has an outside secondary-color ring.
- Recommended placement margin is 16dp (`recommendedMargin`); callers apply this in their layout.
- No toggle or pressed-shape morph. FABs are actions. Native enabled:false is supported defensively (onSurface at 12% container / 38% content, elevation zero); omit unavailable primary actions when appropriate.
- The older baseline extended FAB is not implemented; Material recommends expressive Small instead.

```qml
UI.ExtendedFab {
    text: "Compose"
    symbol: "edit"
    size: UI.ExtendedFab.Medium
    colorStyle: "primaryContainer"
    onClicked: compose()
}
```

Reference: https://m3.material.io/components/extended-fab/specs
