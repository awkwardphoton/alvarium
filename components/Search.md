# Search

`Search.qml` follows the [Material 3 search specs](https://m3.material.io/components/search/specs).

The unfocused bar is 56dp tall by default. Set `compact: true` for a 48dp desktop adaptation; it also reduces the expanded input bar to 48dp while retaining 48dp icon-button targets, the same typography, and fully rounded corners. The bar is fully rounded, and uses `surfaceContainerHigh`, `onSurfaceVariant` for its hint/icons and `onSurface` for entered text. Text uses `Typography.body.large`. Parent layouts own its width; the implicit width is 360dp. Docked search opens 2dp below the bar and its width is bound directly to the bar’s current width. It aligns with the leading edge, clamped horizontally to the window. Its position is resolved again on each open so layout changes and scrolling do not leave a stale anchor. The view shrinks to the available space below the bar rather than shifting upward. Its view is at least 240dp high when space permits and at most two thirds of the window height. Compact windows can shrink below these minima to avoid overflowing.

`style` accepts `contained` (default) or `divided`. `layout` accepts `auto` (default), `docked`, or `fullScreen`; auto switches at a 600dp window width. Full-screen views use `surfaceContainerLow` and fill the app's overlay. The dock uses the same `surfaceContainerHigh` token as the search bar. Unselected result rows are transparent so there is no separate list surface; interaction state layers and selection remain visible. Docked views contain only results: input, clearing, arrow-key navigation and submission stay in the original search bar. Full-screen contained views retain a rounded input field with 16dp outer insets. Full-screen divided views separate input from results with `outlineVariant`.

Set `inlineSearch: true` to edit directly in the bar without opening a result overlay (for example, filtering the launcher app grid). Call `open()` to focus inline input; `editing` reports keyboard editing and `dismissRequested()` is emitted on inline Escape.

Set `busy: true` to show the shared LoadingIndicator while results are being fetched. Use `statusText` for search progress, empty states or backend errors above the result list.

Properties: `text`, `placeholderText`, `leadingIcon`, `actions` (objects with `icon` and `name`), `avatarSource`, `suggestions` (strings or objects with `text`, `supportingText`, `icon`, and optional application data), `filterSuggestions` (default true), and `resultsContent` (optional custom Component). Suggestions are local examples/data supplied by the caller; the component does not perform network searches or voice recognition.

Signals: `searchRequested(query)`, `resultActivated(result)`, `actionTriggered(index)`, `avatarClicked()`. Methods: `open()`, `close()`, `clear()`. `expanded` is read-only. Up/down select suggestions, Enter selects or submits, and Escape, Back or outside clicks dismiss the view. Clear retains input focus. Opening and dismissing use Motion's short emphasized transitions. Disabled search cannot open.

```qml
UI.Search {
    Layout.fillWidth: true
    Layout.maximumWidth: Units.dp(720)
    placeholderText: "Search files"
    layout: "docked"
    suggestions: [{text: "Downloads", icon: "folder", path: "/home/user/Downloads"}]
    onSearchRequested: query => fileModel.search(query)
    onResultActivated: result => fileModel.openFolder(result.path)
}
```

Custom results can use the shared `Lists`/`ListItem` components through `resultsContent`; the caller handles querying, loading/empty states and selection in that case. Set `filterSuggestions: false` when supplying results already filtered by a backend.
