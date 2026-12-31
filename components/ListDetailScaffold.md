# Canonical list-detail scaffold

`LayoutTokens` is a singleton containing shared layout defaults.
`ListDetailScaffold` is instantiated separately for each window, keeping its
navigation state and pane content independent.

Width classes: compact below600dp, medium600–839dp, expanded840–1199dp, large1200–1599dp, extraLarge1600dp and up.
Defaults: 16dp compact margins, 24dp medium-and-larger margins, 24dp pane spacing,
320dp list width, and 360dp minimum detail width. All dimensions use Units.dp.
Two panes appear only when the expanded breakpoint and minimum pane widths fit.
Otherwise the list occupies the available width until `showDetail()` is called.
A small AppBar is shown in single-pane mode, using `listTitle` (default Browse)
or `detailTitle` (default Details). Its leading Back icon appears when detail
is open. The app bar Back action, Back key, or Alt+Left calls `goBack()`.
The app bar is hidden in the two-pane layout. Settings and showcase bind its
titles to their navigation/page names and hide duplicate page headings in
single-pane mode.

Both panes remain instantiated when hidden. Resizing never destroys their
content; a detail viewed in a wide window remains visible when narrowing.
Selection belongs to the application, so it survives Back and resizing.
`showList()` explicitly returns to the list; `canGoBack`, `listVisible`,
`detailVisible`, `expanded`, and `widthClass` expose the current layout state.
`backRequested()` fires after the scaffold handles a back action.

`detailKey` identifies the current detail page. Changes trigger a shared
`ViewTransition`: the incoming pane pans in and fades from transparent to opaque
using `Motion.durationMedium2` (300ms) and `Motion.easingEmphasizedDecelerate`.
Travel is 8% of the pane width, capped at 48dp. Forward detail movement enters
from the trailing side; returning to the list enters from the leading side.
Directions mirror in RTL. Existing pane instances and their state are retained.
Rapid page changes continue from the current animation position rather than
resetting to the start. `transitionsEnabled: false` disables scaffold motion.

`ViewTransition` is also reusable independently: put anchored content inside it
and bind `viewKey` to the current view identifier. Its `direction`,
`travelDistance`, and `motionEnabled` can be configured. `running` reports motion.

```qml
UI.ListDetailScaffold {
    id: scaffold
    anchors.fill: parent
    listPane: Component {
        UI.Lists {
            UI.ListItem {
                text: "Display"
                onClicked: { settings.page = "display"; scaffold.showDetail(); }
            }
        }
    }
    detailPane: Component { SettingsContent {} }
}
```

For existing windows whose outer scope references IDs inside the panes,
`listContent` and `detailContent` accept inline Items instead of Components:

```qml
listContent: Item { anchors.fill: parent /* navigation */ }
detailContent: Item { anchors.fill: parent /* content */ }
```

Use either a Component slot or inline content for each pane. Inline children
should fill their host with anchors. Component slots are automatically sized
by their persistent Loaders. Applications own pane surfaces, scrollbars,
selection and content; the scaffold owns pane arrangement and Back navigation.

Settings and the component showcase use the scaffold, retaining their existing
280dp / 296dp navigation widths and pane padding. Their minimum window widths
are now 360dp to enable single-pane layouts. They override scaffold margins
and spacing to zero because the panes already provide their own padding.

Reference: https://developer.android.com/develop/ui/views/layout/canonical-layouts

Resizable panes, persistence and the complete layout foundation contract are documented in [MaterialLayoutAudit.md](MaterialLayoutAudit.md).
