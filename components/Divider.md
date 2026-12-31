# Divider

```qml
UI.Divider {
    variant: "middle-inset" // full (default), inset, middle-inset
}
```

1dp thick, using Theme.outlineVariant. The full variant fills the available width. Inset uses 16dp left and 0dp right; middle-inset uses 16dp on each side. Insets are measured inside the component.

When used in a Qt Quick Layout, default external right and bottom margins are 8dp each. These are separate from the line's insets and can be overridden with `rightMargin` and `bottomMargin`. For a truly edge-to-edge line, set `rightMargin: 0`. Outside a Layout, set width or anchors and supply any external margins in the parent.

Optional `supportingText` appears 4dp below the line using body-small typography and onSurfaceVariant. Without supporting text, implicit height is 1dp; layout bottom margin is external.

`orientation` accepts `"horizontal"` (default) or `"vertical"`. Vertical lines are 1dp wide and fill available layout height; set a parent height or an explicit height. Insets apply along the line: top 16dp for inset, top/bottom 16dp for middle-inset. Supporting text moves to the right with a 4dp gap. External right/bottom margins retain their existing meanings.
