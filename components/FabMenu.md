# FabMenu

Expressive FAB menu: a launcher opens a trailing-aligned stack of 2–6 related actions and a circular close button. The component reserves only its launcher's size in the layout; the stack uses the window's popup overlay.

- `actions`: array of `{text, symbol, enabled}` objects (`icon` is also accepted for the symbol). At most six actions render, in array order from top to bottom.
- `text`, `symbol`: launcher label and Material icon (defaults to icon-only `add`). `accessibleName` defaults to its label or “Open actions”.
- `size`: ExtendedFab.Small / Medium / Large, affects the launcher only.
- `colorSet`: `primary` (default), `secondary`, `tertiary`. Actions use the corresponding container/on-container tokens; close uses color/on-color tokens.
- `open()`, `close()`, `toggle()`, readonly `opened`, `count`, and `triggered(index, action)`.

Actions use medium Buttons: 56dp height, full resting corners, 24dp horizontal padding, 24dp icons, 8dp icon/label gap, title.medium typography. Gaps between actions are 4dp; the close button has an 8dp gap above it. The close button is always 56dp with full corners.

The close button shares the launcher's top trailing corner. The menu grows upward from that anchor. Larger launchers leave extra space beneath the close button. Place the launcher 16dp from the viewport edge; the popup additionally clamps itself within a 16dp viewport margin. Short viewports scroll the menu instead of clipping actions. LayoutMirroring supports trailing-edge placement for RTL.

Opening fades and expands around the launcher's top trailing point using Motion.durationShort3 / durationMedium2 with easingEmphasizedDecelerate. Closing uses durationShort2 with easingEmphasizedAccelerate. Action presses use Button's existing shape and state transitions.

Opening focuses the first enabled action. Up/Down cycle enabled actions. Tab follows native control focus. Space activates, Escape closes, pressing outside closes, and closing restores launcher focus. Selecting an action closes the popup before emitting triggered. Empty or disabled menus cannot open. FAB menus are actions, not selection controls.

```qml
UI.FabMenu {
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: Units.dp(16)
    text: "Create"
    symbol: "add"
    colorSet: "primary"
    actions: [
        {text: "Document", symbol: "description"},
        {text: "Folder", symbol: "create_new_folder"}
    ]
    onTriggered: (index, action) => createItem(index)
}
```

Implements the expressive stacked menu, rather than the separate baseline web-menu presentation.
Reference: https://m3.material.io/components/fab-menu/specs
