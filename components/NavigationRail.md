# Navigation rail

The rail follows the current Material 3 Expressive collapsed and expanded
variants, rather than the older 80dp baseline rail. The caller chooses where a
rail is appropriate; it does not replace application navigation automatically.

## Variants and layout

`NavigationRail.qml` has `variant: "collapsed"` by default, with a 96dp width.
`variant: "expanded"` places labels beside icons and uses `expandedWidth` (280dp
by default), clamped to the specified 220–360dp range. Width changes animate with
`durationMedium2` and `easingEmphasizedDecelerate`.

The container uses `Theme.surfaceContainer`, without elevation or rounding.
Top padding is 44dp, bottom padding 8dp, and destinations have 4dp spacing.
The parent provides the height; a short rail scrolls its destinations while
retaining its header and footer. Alignment can be `top`, `center`, or `bottom`.
`header` and `footer` accept Component slots. `headerSpacing` defaults to 40dp.
`showMenu: true` adds a button that toggles collapsed/expanded state. Optional
FAB or extended FAB content can be supplied through the header slot.
`hideWhenCollapsed: true` hides a collapsed rail instead of showing its icons.

## Destinations

The `destinations` array accepts `text`, `icon`, and optional `enabled`,
`showBadge`, `badgeText`, and `badgeCount`. Use a small number of primary
destinations. Nothing is silently truncated. `currentIndex` is the selected
index; `activated(index, destination)` reports a selection. Invalid and disabled
indices are ignored.

`NavigationRailItem.qml` is independently reusable. Its `orientation` is
`vertical` by default, or `horizontal` for expanded layouts. The complete rail
width remains clickable even where the indicator hugs its content.

Icons use the shared Material Symbols font at 24dp, outlined when inactive and
filled when active. The fully rounded collapsed selection indicator is 56×32dp;
icon-only items use a 56dp circle. Expanded items have a 56dp-high indicator which
hugs icon and label, with 16dp outer leading/trailing space, 16dp indicator
padding, and an 8dp icon/label gap. Expanded labels use `Typography.label.large`;
vertical labels use `Typography.label.medium` and a 4dp icon/label gap. Items grow
for wrapped labels and provide at least a 56dp target height.

The indicator uses `secondaryContainer` and active icons use
`onSecondaryContainer`. Active vertical labels use `secondary`, active horizontal
labels use `onSecondaryContainer`, and inactive icons/labels use `onSurfaceVariant`.
Disabled items have 0.38 opacity. Hover, focus, and pressed layers use
`onSecondaryContainer`. Badges reuse `Badge.qml`, including error/onError colors,
upper trailing icon placement, count limiting, and RTL handling.

Collapsed `labelVisibility` supports `always` (default), `selected`, or `none`.
Expanded destinations always show their label. Hidden labels have tooltips.
Selection width uses Motion's fast spatial spring (1400 stiffness, 0.9 damping,
with the shared QML spring conversion). Label/color fades use `durationShort3`
and `easingStandard`; state layers use `durationShort2`.

Tab focuses destinations. Up/Down skips disabled items, Home/End focuses the
first/last enabled item, and Space/Enter activates. Focus scrolls into view.
Selection and focus are separate. The item exposes selected state to accessibility.

## Modal presentation

`ModalNavigationRail.qml` is a separate Controls.Popup, used explicitly by the
application. It shows an expanded rail over the content with a scrim, 16dp
rounding, `surfaceContainer`, and level-2 elevation. Its width uses the same
220–360dp range, constrained to the available window width. It anchors to the
leading edge in either layout direction. Escape and outside press dismiss it;
selection also dismisses by default (`closeOnActivation: false` disables that).
Its default header contains a Close navigation button. It exposes destinations,
currentIndex, header, footer, and activated in the same way as the inline rail.

```qml
NavigationRail {
    height: parent.height
    showMenu: true
    destinations: [
        {text: "Home", icon: "home"},
        {text: "Music", icon: "library_music", badgeCount: 8},
        {text: "Saved", icon: "favorite"}
    ]
    onActivated: (index, destination) => console.log(destination.text)
}
```

References: [Material specs](https://m3.material.io/components/navigation-rail/specs),
[collapsed tokens](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/NavigationRailCollapsedTokens.kt),
[expanded tokens](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/NavigationRailExpandedTokens.kt),
and the official horizontal/vertical item and color token definitions.
