# Badge

Use a badge as a child of an icon, or set `target` to its icon Item. It anchors at the upper trailing corner and mirrors for RTL.

```qml
UI.Badge { target: notificationIcon; variant: "large"; count: 1200 }
```

Small (default): 6×6dp, radius 3dp, no label. Large: 16dp high, radius 8dp, 16dp wide for one character and up to 34dp for longer content, with 4dp horizontal text padding. `text` accepts labels or numeric text; optional `count` takes precedence. Counts above 999 display 999+; other labels are limited to four Unicode codepoints. Colors default to error and onError.

The badge's bottom leading corner is 6dp down and 6dp inward from the icon's top trailing corner for small badges; 14dp down and 12dp inward for large. The anchor is inside the icon bounds; longer badges can extend beyond them. Parent clipping must allow that overflow. Typography uses label.small and fits down where necessary inside the specified maximum width.
