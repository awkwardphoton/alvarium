# Carousel

`Carousel.qml` implements the six layouts in the [Material carousel specs](https://m3.material.io/components/carousel/specs). It uses Alvarium Theme, Units, Typography and Motion tokens. Carousels are horizontal collections; the caller supplies the model and decides what activation does.

## Layouts

- `multiBrowse` (default): fits large items, a medium preview and a small preview to the available width. The maximum preferred large-item width determines how many focal items fit. Items interpolate continuously through large, medium and small keylines during scrolling. At the end, the layout transitions towards mirrored trailing keylines so the last items can become focal.
- `hero`: one large item plus a small preview, adapting to the available width.
- `centerAlignedHero`: a centred large item with smaller previews on either side, when there are neighbouring items.
- `uncontained`: equal-width items that retain their width and bleed to the viewport edges while scrolling.
- `uncontainedMultiAspect`: fixed-height items whose widths follow each model entry's `aspectRatio`, retaining their shape while scrolling.
- `fullScreen`: one edge-to-edge item filling the component, with 16dp between pages. The caller can make the component fill an entire window.

The default gaps are 8dp, horizontal padding 16dp, vertical padding 8dp, and corner radius 28dp. Small previews adapt within 40–56dp. Full-screen removes padding and rounded item corners and uses 16dp gaps. Extremely narrow containers may clip content; supply enough width for the intended layout. Disabled items use reduced opacity and cannot be activated.

## API

`model` accepts an array or a ListModel. Default items accept `title`, `subtitle`, `source` (image URL), `icon` (Material Symbols name), `enabled`, `aspectRatio`, `containerColor` and `contentColor`. Default surfaces and text fall back to Theme roles. Images crop without stretching and are masked to the changing item shape; captions disappear on narrow previews.

Optional `delegate: Component` replaces item content. Its root must accept `modelData` and `index`, plus normal Item width/height. The carousel supplies these and handles masks, activation, disabled state and scrolling. Custom interactive controls should be placed outside the delegate because the carousel owns pointer activation over each item.

Sizing/control properties: `itemHeight` (default 200dp), `maximumItemWidth` (default 240dp), `spacing`, `horizontalPadding`, `verticalPadding`, `cornerRadius`, `accessibleName`, and `mirrored`. Width belongs to the parent layout; implicit width is 360dp. The implicit height is itemHeight plus vertical padding.

`count`, `currentIndex`, `position`, `atBeginning`, `atEnd` and `moving` are read-only. `goTo(index, animated = true)`, `next()` and `previous()` navigate, with bounds clamping. `activated(index, item)` reports activation. The model is not modified.

Drag/flick motion follows the pointer directly. Contained layouts snap when movement finishes; uncontained layouts preserve free scrolling. Programmatic navigation uses `Motion.durationMedium2` and `Motion.easingEmphasizedDecelerate`. Left/right keys, Home/End and Shift+wheel also navigate. Enter activates the current item. Visual order and keyboard navigation can be mirrored.

```qml
UI.Carousel {
    Layout.fillWidth: true
    itemHeight: Units.dp(240)
    layout: "hero"
    model: [
        {title: "Mountains", source: "images/mountains.jpg"},
        {title: "Forest", source: "images/forest.jpg"},
        {title: "Coast", source: "images/coast.jpg"}
    ]
    onActivated: (index, item) => openCollection(index)
}
```

The showcase includes a layout selector, previous/next controls, a disabled specimen and a demo cycling through every layout. It uses theme-colored icon artwork, so no remote media is required.
