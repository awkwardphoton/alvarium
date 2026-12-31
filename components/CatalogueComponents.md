# Material catalogue component APIs

Import the shared directory as `UI`, and import the root directory for `Units`, `Typography` and `Motion`. Components inherit the current shell palette. Dimensions below are density-independent; measured values use `Units.dp()`. No component performs application actions or persists settings by itself.

## Selection controls

`Checkbox` is a Qt Quick Controls CheckBox with an 18dp rounded box, 2dp corners and a 48dp minimum target. It retains `checked`, `checkState`, `tristate`, `onToggled`, native keyboard activation and ButtonGroup support. `error` changes the enabled outline/fill to `error` and the mark to `onError`. Checked uses `primary`/`onPrimary`; unchecked uses `onSurfaceVariant`. Disabled ink uses `onSurface` at 38%. Mixed state shows a horizontal mark.

`RadioButton` retains native exclusivity, `ButtonGroup`, keyboard activation and checked/toggled semantics. Its visible ring is 20dp with a 10dp selected dot; the target is at least 48dp. Selected ink is `primary`, unselected ink `onSurfaceVariant`, disabled ink `onSurface` at 38%. Both controls provide 40dp hover/focus/pressed state layers and RTL label placement.

```qml
UI.Checkbox { text: "Include subfolders"; checked: true; onToggled: console.log(checked) }
Row {
    UI.RadioButton { text: "Option one"; checked: true }
    UI.RadioButton { text: "Option two" }
}
```

## Icon buttons and FABs

`IconButton` accepts `size` (ExtraSmall, Small, Medium, Large, ExtraLarge), `variant` (`filled`, `tonal`, `outlined`, `standard`), `shape` (Round or Square), `widthStyle` (`narrow`, `default`, `wide`), `symbol` and `accessibleName`. Standard Qt button properties remain available, including `checkable`, `checked`, `enabled`, `action` and click/toggle signals.

| Size | Visible height | Icon | Narrow/default/wide width | Square/pressed corners | Outline |
|---|---:|---:|---|---|---:|
| XS | 32 | 20 | 28 / 32 / 40 | 12 / 8 | 1 |
| S | 40 | 24 | 32 / 40 / 52 | 12 / 8 | 1 |
| M | 56 | 24 | 48 / 56 / 72 | 16 / 12 | 1 |
| L | 96 | 32 | 64 / 96 / 128 | 28 / 16 | 2 |
| XL | 136 | 40 | 104 / 136 / 184 | 28 / 16 | 3 |

All entries are dp. XS/S targets expand to at least 48×48dp. Round buttons become square when selected; square buttons become round. Shape motion uses Motion's fast spatial spring. Selected/unselected token pairs follow the corresponding Material style. `AppBarIconButton` is a compatibility specialization with `variant: "standard"`.

`FloatingActionButton` reuses `ExtendedFab` with no label and a square footprint. Small/medium/large sizes are 56/80/96dp; icons 24/28/36dp; corners 16/20/28dp. Six `colorStyle` values are available: primaryContainer (default), secondaryContainer, tertiaryContainer, primary, secondary and tertiary. `lowered` selects reduced elevation. Supply `accessibleName` for the action.

## Split and segmented buttons

`SplitButton` accepts `text`, optional `symbol`, `size` (the Button five-size enum), `variant` (filled, tonal, outlined or elevated), and `actions: [{text, enabled}]`. `clicked()` is the main action; `actionTriggered(index)` identifies a menu action. `menu` exposes the shared Menu instance for customization. The two buttons have a 2dp gap; inner radii are 4/4/4/8/12dp. The menu arrow rotates when expanded, and the selected trailing button becomes rounded. Its colors do not switch to toggle colors when the menu opens.

`SegmentedButton` provides baseline compatibility; new Expressive interfaces should use `ButtonGroup`. Set `segments: [{text, icon, enabled}]`, `multiSelect`, `selectionRequired` and `selectedIndices`. `currentIndex` reports the first selection, and `activated(index)` reports an interaction. Visible height is 40dp in a 48dp target, with a 1dp outline and joined outside corners. Arrow keys move focus; Space activates. Selection uses `secondaryContainer`/`onSecondaryContainer` with a check mark.

## Date and time pickers

`DatePicker` is a popup. `variant` accepts `modal`, `docked` or `input`. Docked presentation can use `anchorItem` and places itself 2dp below that item, constrained to the window. `range` enables date ranges. `selectedDate`, `endDate`, `minimumDate`, `maximumDate`, `displayedYear`, `displayedMonth` and `firstDayOfWeek` control the calendar. The `view` is `days`, `months`, `years` or `input`.

`open()` starts a draft, `commit()` accepts a valid draft, and `accepted(start, end)` reports the result. Cancel, Escape and outside dismissal emit `rejected()` without committing. Input uses strict `YYYY-MM-DD` parsing: invalid leap days, rolled-over dates, out-of-bounds dates and reversed ranges are rejected. Calendar selection normalizes an end chosen before the start. Range mode scrolls continuously through virtualized months without constructing every day in the allowed year span. Month and year selection are available; the year list opens around the displayed year. Keyboard arrows move calendar focus, and native buttons support activation. Date comparisons use UTC day serials to avoid daylight-saving arithmetic errors. The calendar follows the locale's week start; the explicit input format is ISO.

The surface uses `surfaceContainerHigh`, selected dates `primary`/`onPrimary`, range interior `secondaryContainer`/`onSecondaryContainer`, and today's date a primary outline. The 360dp-wide popup has 28dp modal or 16dp docked corners and scrolls when the available window is short.

`TimePicker` accepts `hour` (0–23), `minute` (0–59), `use24Hour`, `mode` (`dial` or `input`) and `orientation` (Qt.Vertical or Qt.Horizontal). `accepted(hour, minute)` returns a valid committed value; cancellation emits `rejected()`. The clock supports dragging/tapping, selecting hours then minutes, AM/PM, and the inner 24-hour ring. Input validates the hour and minute separately. Horizontal layouts fall back to vertical in narrow windows.

Its dial is 256dp, selector 48dp, center 8dp and hand 2dp. Dial time fields are 96×80dp, or 114×80dp for a vertical 24-hour clock; input fields are 96×72dp. The period selector is 52×80dp (72dp for input), or 216×38dp horizontally. Padding is 24dp. Time selections use `primaryContainer`/`onPrimaryContainer`; the clock hand uses `primary`, and period selection uses `tertiaryContainer`.

## Dialogs, sheets and snackbar

`Dialog` exposes `title`, `supportingText`, optional `symbol`, `fullScreen`, `acceptText`, `rejectText` and `acceptEnabled`. Add content through its default body slot. Use `accept()`/`reject()` or listen to `accepted()`/`rejected()`. Escape rejects the draft. Basic dialogs have 28dp corners, 24dp padding, a 280–560dp width, headline.small title, body.medium supporting text and scrollable body. Icon/title, title/body and body/actions gaps are 16/16/24dp; actions have 8dp spacing. Full-screen dialogs use a 56dp header, close affordance and header action, with square corners.

`BottomSheet` uses the default body slot, `preferredHeight`, `showHandle` and inherited `modal`. A modal sheet dims the background and dismisses on Escape or outside press; a standard sheet leaves other content interactive and persists through outside clicks. The width caps at 640dp, uses `surfaceContainerLow`, and has 28dp top corners. The 32×4dp rounded handle has 22dp above and below it. Dragging follows the pointer; releasing beyond 64dp closes it. A shorter drag springs back using Motion. Body content scrolls independently.

`SideSheet` is a right-edge Drawer with `title`, default body content, `modal`, `showDivider` and an optional `footer` Component slot. The footer reserves a 72dp action area with 16dp top and 24dp bottom insets. It caps its width at 400dp and uses 24dp padding. Modal sheets use `surfaceContainerLow` and a scrim; standard sheets use `surface` and an optional `outlineVariant` divider. Both have a close control, Escape handling and scrollable content. Standard sheets can be positioned/resized by their consuming layout.

`Snackbar.show(message, action)` displays or queues a message. Set `actionText`, `showClose`, `duration` (default 5000ms, minimum 4000ms) and `actionOnNewLine` for a long action. `actionTriggered()` leaves the application action to the caller. It appears 16dp above the window bottom, with a maximum 560dp width and 4dp corners. Colors are inverseSurface/inverseOnSurface with inversePrimary actions. Hovering or focusing an action holds dismissal; subsequent messages wait for the current one to close.

## Navigation, tabs and toolbar

`NavigationBar` uses `destinations: [{text, icon, enabled, showBadge, badgeCount}]`, `currentIndex` and `activated(index, destination)`. Its 64dp surfaceContainer bar has `itemLayout: "vertical"` (default) or `"horizontal"`. Vertical items divide the available width equally and use a 56×32dp indicator. Horizontal items hug their content, with 40dp-high indicators and 16dp inner side padding. Icons are 24dp, icon/label spacing 4dp. Selection uses secondaryContainer/onSecondaryContainer and secondary labels. Arrow keys skip disabled destinations.

`NavigationDrawer` takes the same destination model, plus `title` and optional per-destination `badge` text. It is a 360dp-wide standard surface with 16dp trailing corners, 56dp destinations, 24dp icons and 12dp outer item margins. It exposes `currentIndex` and `activated(index, destination)`. Up/Down and Home/End move focus and keep the destination visible. `ModalNavigationDrawer` wraps it with a scrim, Escape/outside dismissal and automatic close after selection.

`Tabs` accepts `tabs: [{text, icon, enabled, showBadge, badgeCount}]`, `currentIndex`, `variant` (`primary`, `secondary`) and `scrollable`. Fixed tabs divide available width; scrollable tabs retain their content width. Text-only height is 48dp; stacked icon/label tabs are 64dp with 24dp icons. Primary indicators are rounded, 3dp high and at least 24dp wide; secondary indicators span the tab at 2dp high. Left/Right/Home/End skip disabled tabs; activation is reported through `activated(index)`.

`Toolbar` has a default content slot, `variant` (`docked`, `floating`), `colorStyle` (`standard`, `vibrant`), `orientation` `contentPadding`, and optional `leading`/`trailing` Component slots. Its thickness is 64dp, with 8dp default inner padding/gaps. Standard uses surfaceContainer; vibrant uses primaryContainer. Floating bars are fully rounded. Place a FloatingActionButton beside a floating toolbar with an 8dp gap; a working specimen is included. Consumers supply the outside placement/margins and wire actions to their own state.

## Existing component extensions

`Chip` now supports assist/filter/input/suggestion variants, elevated presentation, selected states, a Material `symbol`, SVG `iconSource`, circular `avatarSource`, removal, error-free disabled states and `dragged` state styling. Its visible height is 32dp in a 48dp target, with 8dp corners and 18dp icons. Close actions have a 48dp target. `removed()` reports removal without deleting model data.

`TextField` retains native text editing, validators and editing signals while adding `variant: "filled" | "outlined"`, `label`, `supportingText`, `error`, `maximumCharacters`, `showCounter`, `leadingIcon`, `trailingIcon` and `trailingClicked()`. The field container is 56dp; helper/counter height is added below it. Floating labels, supporting text, counters, focus/error outlines and disabled tokens are provided. Supporting text may wrap.

`Sliders.orientation` now accepts Qt.Horizontal/Qt.Vertical. All existing value, range, steps, stopper, icon, animation and signal options remain available through the orientation facade. Rotated icons and value text stay upright. The internal SliderControl owns the original interaction logic. Value bubbles are at least 48×44dp and use durationShort3 for both their pop and fade.

`Card` has `interactive`, `dragged` and `clicked()` states, and now uses surfaceContainerLow for elevated, surfaceContainerHighest for filled and surface/outlineVariant for outlined. `ListItem` adds `expandedContent`, `expanded`, `expandable`, `swipeEnabled` and `swiped(direction)`. Swipe reports intent; it never removes or mutates application data itself.

`Menu.variant: "baseline"` selects 48dp rows, 24dp icons, 12dp side padding and 4dp container corners. The default remains expressive. `ToolTip` exports the shell's existing plain tooltip through the component module. `RichToolTip.actions` accepts labels/action objects and emits `actionTriggered(index)`, while preserving the requested Alvarium inverse color mapping.
