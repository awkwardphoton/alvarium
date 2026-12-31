# Menus

The shared vertical menu follows the [Material 3 expressive menu specs](https://m3.material.io/components/menus/specs). `Menu`, `MenuItem` and `MenuSeparator` build on Qt Quick Controls, retaining keyboard navigation, actions, checkable/exclusive choices, submenus, RTL, Escape and outside-click dismissal.

`Menu.vibrant` defaults to false. Standard menus use `surfaceContainerLow`, `onSurface` labels and `onSurfaceVariant` secondary text/icons. Selected items use `tertiaryContainer` and `onTertiaryContainer`. Vibrant menus use `tertiaryContainer` and `onTertiaryContainer`, with `tertiary` and `onTertiary` for selection. Set vibrant explicitly on a submenu when needed.

`Menu.layout` accepts `standard` (default) or `grouped`. Grouped menus have separate filled item groups; insert `MenuSeparator { style: "gap" }` to create a 2dp gap. Separator style `divider` (default) draws a 1dp `outlineVariant` line with 8dp padding above and below. Width defaults to 280dp and can be overridden.

Items are at least 44dp high, with 16dp horizontal padding, 8dp vertical padding, 12dp between elements, and 20dp Material icons. Primary text uses `Typography.label.large`; label and supporting text use `Typography.body.small`. Items grow to accommodate wrapped supporting text. Default item corners are 4dp, outer group corners 12dp and selected corners 12dp. The parent container changes from 12dp to 8dp while its submenu is active. Shape transitions and entrance/exit fades use Motion tokens. The focus outline is 3dp in `secondary`.

`MenuItem` adds `leadingIcon`, `trailingIcon`, `labelText`, `supportingText`, `trailingText` and `badgeText`. The badge reuses the shared Badge component and its four-character limit. Standard `text`, `enabled`, `checkable`, `checked`, `action`, `onTriggered`, and submenu behaviour remain available. Selected items with a leading icon also show a trailing check mark.

```qml
UI.Button {
    text: "Options"
    onClicked: options.popup()
    UI.Menu {
        id: options
        layout: "grouped"
        UI.MenuItem { text: "Copy"; leadingIcon: "content_copy"; trailingText: "Ctrl+C"; onTriggered: copySelection() }
        UI.MenuItem { text: "Favourite"; leadingIcon: "favorite"; checkable: true }
        UI.MenuSeparator { style: "gap" }
        UI.MenuItem { text: "New messages"; badgeText: "8" }
        UI.Menu {
            title: "Move to"
            UI.MenuItem { text: "Archive" }
        }
    }
}
```

The shared `ComboBox` also uses this menu for its choices, keeping dropdown styling consistent across Settings, recording/casting options and the media apps.

This component covers vertical menus. `variant: "baseline"` uses surfaceContainer and adds the older 48dp rows, 24dp icons, 12dp side padding and 4dp container radius; expressive remains the default. Horizontal menus are not listed as an available component variant in the referenced specification.
