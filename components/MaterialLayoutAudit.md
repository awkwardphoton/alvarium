# Material layout implementation and Alvarium contracts

Reviewed 20 October 2026 against the current Material layout foundation, including all overview/adaptive-design/parts pages, scaffold bars/rails/panes, grids/spacing/density, all five breakpoints, bidirectionality and the three canonical examples.

## Breakpoints and dimensions

These are **available client-window widths**, in logical dp, not monitor dimensions or physical pixels. Qt handles device pixel ratio; Units.dp must not multiply it again.

| Class | Width | Default horizontal margin | Typical panes |
| --- | --- | --- | --- |
| compact | below 600dp | 16dp | 1 |
| medium | 600–839dp | 24dp | 1; optional 2 for low-density content |
| expanded | 840–1199dp | 24dp | 2; focused media may use 1 |
| large | 1200–1599dp | 24dp | 2 |
| extraLarge | 1600dp and up | 24dp | 2; optional third |

`LayoutTokens.widthClass(width)` returns these names. Use `isExpanded(width)` for **all widths >=840**, rather than equality with `"expanded"`. Nebula’s rail logic has been corrected accordingly. Pane spacers are 24dp. `fixedPaneWidth(width)` returns 360dp below large and 412dp at large/extra-large. Supporting content can explicitly retain 360dp, as Nebula’s queue does.

The old 320dp list width remains an Alvarium navigation default, not a claim that content panes should be 320dp. Settings/showcase retain their 280/296dp navigation widths and zero scaffold gap because those are continuous navigation surfaces, not separate content cards. Their content rulers now use 16dp compact /24dp otherwise; internal card padding remains independent. Existing shell panel, launcher, top-bar and shelf dimensions are intentional product specs and are not globally scaled.

## Reusable components

### LayoutScaffold

Window scaffold with Component slots `topBar`, `bottomBar`, `leadingRail`, `trailingRail`, and inline default `content`. Bars reserve their implicit heights; rails reserve implicit widths. The remaining `contentItem` flexes. `safeTop/Bottom/Left/Right` default to zero and are supplied by the host platform. Desktop compositor work areas already exclude shell UI: do not reserve the shell bar twice. `mirrored` swaps logical rails in RTL. Persistent hosts preserve child state.

### LayoutPane

An explicitly contained pane: surfaceContainerLow, large corners, 16dp padding by default. `contained:false` removes surface/rounding; `color`, `radius`, `padding`, `maximumContentWidth`, `accessibleName` are configurable. Content is horizontally centered within the maximum width. Use max width for text-heavy pages (roughly 40–60 characters per line); do not cap grids, tables or video to a prose measure. The value is a product decision, not a single mandatory dp width.

### ListDetailScaffold

Existing parent-child scaffold, now with five width classes and reduced-motion handling. Compact/medium use a single pane and an AppBar with Back; expanded+ show both only if minimum widths fit. Hidden panes remain instantiated. `showDetail`, `showList`, `goBack`, titles, detailKey and existing content/Component slots remain supported.

Optional `resizable:true` adds `PaneResizeHandle`, `minimumListWidth`, `preferredListWidth`, and fit-clamped `effectiveListWidth`. Tapping the handle collapses the navigation pane; Back restores it. Arrow keys resize by 16dp (mirrored in RTL), Home/End choose limits, Space/Return toggles. Visual marker is 4x48dp in a 48dp-wide hit region, centered in the gutter. Direct dragging follows the pointer without easing; release snaps within 16dp of 360 or 412dp. `preferenceKey` opts into saving width and collapsed state in layout-preferences.ini; each window should use its own stable key. Defaults retain existing app layouts. Do not use custom free-resize widths for optional medium two-pane layouts: those should use equal halves; this scaffold intentionally retains the recommended single-pane medium behavior.

### SupportingPaneScaffold

Contextual main/support content, distinct from list-detail navigation. `mainPane/supportingPane/extraPane` Component slots or `mainContent/supportingContent/extraContent` inline slots. Main is flexible. Support stacks **below** at compact/medium and sits at logical trailing (or `supportLeading:true`) at expanded+ when both minimum widths fit. Insets default to the breakpoint margin; spacer24dp; fixed support360/412dp. `stackedMainFraction` defaults0.6 and can be tuned to content. `supportingVisible` hides context without destroying it. `extraVisible` reveals an optional third pane only at extraLarge and only when all widths fit; never more than three panes. Third pane uses the same configurable support width here; use SideSheet for the separate 400dp-default-max sheet convention. Resizes are temporary; this scaffold does not persist contextual widths.

### FeedLayout

Adaptive GridLayout for card/list feeds. Compact is one column; larger widths use as many columns as fit `minimumItemWidth` (240dp default) plus `itemSpacing` (24dp). Children/delegates set Layout.fillWidth and an appropriate height. Source order remains reading order, and RTL mirrors horizontal flow. This is a grid, not a masonry engine. Wrap it in a scroll container and use ScrollBar’s default standard/interact overlay mode.

### LayoutRulers

Noninteractive debug overlay for margin, title and arbitrary content alignment lines. `margin`, `titleRuler`, `contentRulers` and token-based `rulerColor` are configurable. No input interception or reserved space. New Layouts showcase page demonstrates width presets, RTL, resizable list-detail, two/three supporting panes, rulers and a feed.

## Density, adaptation, accessibility and RTL

Density is opt-in and must not silently change on window resizing. `densityHeight(height,level)` supports 4dp reductions for levels0..-3 while retaining at least48dp targets; font sizes remain unchanged. This helper is not applied to menus/dialogs/snackbars or to the user’s deliberately compact shell controls. Existing fontScale remains independent.

Use reveal/reflow/reposition rather than indiscriminately scaling the UI. Showcase specimens are scaled **only for demonstration**, to fit a preview card; production layouts use actual window dimensions. Preserve scroll/selection state through reflow. App-specific modal/floating panes continue using Dialog/SideSheet focus and dismissal behavior. Co-planar context stays in normal focus order.

Mirror leading/trailing regions, list and feed flow, resize key direction and directional navigation. Do not mirror logos, clock rotation or media transport/timelines. Nebula’s playback controls retain LTR ordering. The new support scaffold places main/support/third in non-overlapping mirrored geometry. Full-app RTL translation and bidi text auditing remain separate work, not a claim of this patch.

## Nebula Now Playing feature

Click the playback-bar artwork (64dp wide,48dp in compact windows) to open the hero + queue supporting view. Return with Back, Escape or the artwork button. The artwork geometry interpolates from the thumbnail to the square hero using Motion.durationMedium4 (400ms) and easingEmphasizedDecelerate. Reduced motion settles immediately. Hero inner radius is max(0,outer radius-padding), using Units.nestedRadius. Embedded cover extraction now caches up to1024px artwork for the hero instead of320px, with a new cache key; originals are never modified.

ArtworkPalette invokes the existing local dynamic-colors generator for the active artwork, with stale-result protection and current scheme/contrast settings. Canvas uses album surfaceContainerLow; queue uses surfaceContainer; selection uses primaryContainer/onPrimaryContainer. Missing artwork/generator errors fall back to shell tokens. It does not recolor the whole shell or borrow another MPRIS app’s palette.

The active playback queue supports click-to-play, drag_indicator trailing-slot reorder, keyboard Up/Down on the handle, notification-style swipe-to-remove and Delete-key removal. Queue transformations retain the current **occurrence**, including duplicate URLs; moving another song never restarts playback. Removing the playing item selects the next surviving item and preserves playing/paused intent; clearing stops playback. Titles/bodyMedium, artists/bodySmall and durations/labelSmall use shared type tokens. Hover8%, pressed12% as specifically requested for this view. Add tracks returns to Songs in append mode; choose songs, then Done returns to Now Playing without replacing the queue.

## Scope and verification

Implemented desktop/QML layout foundations and concrete app integration. Android edge-to-edge/IME/fold-hinge insets, fold posture APIs, XR spatial panels/orbiters, platform back gestures and mobile ergonomics are documented host responsibilities, not simulated desktop features. No blanket migration of every shell popup to generic dimensions. Video remains a focused immersive single pane; Files retains its existing table/sidebar model rather than risking its navigation/search operations in an unrelated rewrite.

Runtime tests cover every breakpoint edge, feed column count, safe region geometry, compact Back navigation, collapse/restore, supporting-pane reflow/RTL/third pane, keyboard resize, queue identity/removal and hero geometry. Existing Nebula and Material catalogue regressions are run as well. Native showcase and music view are inspected on workspace9.

## Official sources

- [Layout overview and adaptive design](https://m3.material.io/foundations/layout/layout-overview/overview)
- [Scaffold panes](https://m3.material.io/foundations/layout/scaffold/panes), [bars](https://m3.material.io/foundations/layout/scaffold/bars), [rails](https://m3.material.io/foundations/layout/scaffold/rails)
- [Grids](https://m3.material.io/foundations/layout/grids-spacing/grids), [spacing](https://m3.material.io/foundations/layout/grids-spacing/spacing), [density](https://m3.material.io/foundations/layout/grids-spacing/density)
- [Breakpoints](https://m3.material.io/foundations/layout/breakpoints/overview), [compact](https://m3.material.io/foundations/layout/breakpoints/compact), [medium](https://m3.material.io/foundations/layout/breakpoints/medium), [expanded](https://m3.material.io/foundations/layout/breakpoints/expanded), [large and extra-large](https://m3.material.io/foundations/layout/breakpoints/large-extra-large)
- [List-detail](https://m3.material.io/foundations/layout/canonical-examples/list-detail), [supporting pane](https://m3.material.io/foundations/layout/canonical-examples/supporting-pane), [feed](https://m3.material.io/foundations/layout/canonical-examples/feed)
- [Bidirectionality and RTL](https://m3.material.io/foundations/layout/bidirectionality-rtl)

The queue now uses expressive segmented styling and stable live drag previews.
