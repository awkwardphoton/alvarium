# AppBar

Based on the current expressive specification:
https://m3.material.io/components/app-bars/specs

`variant` accepts `small` (default), `search`, `medium-flexible`, or
`large-flexible`. Centre alignment is a configuration of small, not a separate
variant. Older baseline medium/large variants are not included.

| Variant | Minimum height | With subtitle | Title | Subtitle |
|---|---|---|---|---|
| Small | 64dp | 64dp, grows if needed | title.large | label.medium |
| Search | 64dp | — | body.large hint | — |
| Medium flexible | 112dp | 136dp | headline.medium | label.large |
| Large flexible | 120dp | 152dp | display.small | title.medium |

Typography uses the shared Alvarium typescale. Flexible bars grow to accommodate
wrapped titles, subtitles or larger fonts, with a 64dp upper action row and
12dp below text. Headline side insets are 16dp. Small title text elides instead
of wrapping. `titleAlignment` is `leading` or `center`; centred small titles
reserve balanced space for unequal leading/trailing actions to avoid collisions.
RTL layouts mirror navigation/actions and leading-aligned text.

Surface defaults to Theme.surface, changing to Theme.surfaceContainer when
`scrolled` is true. Bind `flickable` to derive that state from its scroll offset,
or set `scrolled` explicitly. Leading icons/title use onSurface; action icons
and subtitle use onSurfaceVariant. The search capsule is surfaceContainer,
changing to surfaceContainerHighest on scroll. All colors can be overridden.

Leading/action buttons have 48dp targets and 24dp Material Symbols, with 4dp
outer edge spacing. Up to three `actions` appear. Each action is an object
`{icon: "search", name: "Search"}` (strings are also accepted). Buttons expose
accessible names, keyboard interaction and tooltips. `leadingIcon` defaults
to arrow_back; use an empty string to omit it. `leadingAccessibleName` defaults
to Back. Signals: `leadingClicked()`, `actionTriggered(index)`, `searchRequested()`.

Search uses a 56dp fully rounded capsule with 24dp horizontal text padding.
It requests the owning app's search view on click; the AppBar does not implement
search results or a search-view component. The showcase opens a search dialog.

Optional Component slots `leading`, `trailing`, and `titleContent` allow custom
controls, a filled action button, an avatar or a logo. Slot content owns its
accessibility and interaction. No preferred width: size using a layout or parent.
This version supports on-scroll color changes; automatic collapse and
scroll-driven hiding are not implemented.

```qml
UI.AppBar {
    Layout.fillWidth: true
    variant: "medium-flexible"
    title: "Library"
    subtitle: "Your saved items"
    actions: [{icon: "search", name: "Search"}]
    flickable: itemList
    onLeadingClicked: navigation.goBack()
    onActionTriggered: index => search.open()
}
```

Flexible height/subtitle typography cross-checked against AndroidX's generated
AppBarSmallTokens, AppBarMediumFlexibleTokens and AppBarLargeFlexibleTokens.
