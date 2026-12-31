# Alvarium components

Shared QML controls for the settings app and future shell surfaces. Import with an
alias to distinguish them from Qt Quick Controls:

```qml
import "../../components" as UI

UI.SettingsSection {
    Layout.fillWidth: true
    UI.SettingsRow {
        title: "Icon spacing"
        description: ShelfStyle.iconSpacing + "dp"
        UI.Slider {
            from: 0
            to: 64
            stepSize: 1
            value: ShelfStyle.iconSpacing
            Accessible.name: "Icon spacing"
            onMoved: ShellSettings.set("shelf", "iconSpacing", Math.round(value))
        }
    }
}
```

Adjust the relative import path for your file. Import QtQuick.Layouts when using
Layout attached properties.

## Components

[New catalogue component APIs](CatalogueComponents.md) · [Complete audit](MaterialCatalogueAudit.md)

| Type | Use |
| --- | --- |
| `ButtonGroup` | Connected or separated button container, with standard or expressive shapes. |
| `Button` | Text action; set `prominent: true` for the primary action. |
| `Chip` | 32dp label with optional `iconSource`; customise `backgroundColor` and `textColor`. |
| `StatusPill` | Fully rounded chip for status text; supports the same properties and `onClicked`. |
| `TextField` | Editable text, with standard Qt validators and editing signals. |
| `ComboBox` | Select from a model using standard Qt `onActivated` and index properties. |
| `Sliders` | Five sizes; standard, centered and range; steps, stops, labels, icons and horizontal/vertical orientation. |
| `Slider` | Horizontal value control; use `onMoved` for mouse and keyboard changes. |
| `SettingsRow` | Wrapping title and optional description, with trailing controls. |
| `SettingsSection` | Rounded surface with padded, vertically arranged content. |
| `Theme` | Shared control colors, typography, dimensions, state timing and disabled opacity. |

Controls inherit Qt Quick Controls keyboard handling, focus and accessibility.
Give fields, dropdowns and sliders an `Accessible.name` describing their purpose.
Settings rows expose their title and description as an accessible group. Buttons
use their text. `enabled: false` dims controls and disables interaction; keyboard
focus has a visible outline. Buttons and slider handles have hover and pressed
state overlays.

`Theme` binds to the existing `Colors`, `Units` and `Motion` singletons, so palette
and scale changes propagate without a second settings store. The controls follow the selected light or dark shell palette. Fonts use the existing installed Roboto
and bundled Google Sans Flex families.

Components contain presentation and interaction only. Keep persistence, IPC,
processes and system services in the consuming page. Set text-field values on
`onEditingFinished`, dropdown values on `onActivated`, and slider values on
`onMoved`, rather than writing settings from binding updates.

## Preview

Run `scripts/component-showcase` to test the controls using local sample values in the separate showcase app.
The same `ComponentGallery` can also run as a standalone preview:

```bash
quickshell -p ~/.config/alvarium/components/Showcase.qml
```

It exercises buttons, text fields, dropdowns, slider values, focus and disabled
states without changing saved preferences. Close the window to finish the preview.

## Migration

Wallpaper & style imports these components directly. The old `SettingsButton`,
`SettingsField`, `SettingsCombo`, `SettingsRow` and `SettingsSection` files are thin
compatibility wrappers, so remaining pages share the same implementation.

Add new controls when a real page needs them. Reuse Theme tokens and preserve Qt
control semantics rather than recreating keyboard interaction with MouseArea.

## Button groups

Define the arrangement and shape once on the container. Put `UI.Button` children
inside it; their existing click handlers and `prominent` styling still work.

```qml
UI.ButtonGroup {
    arrangement: UI.ButtonGroup.Connected // or Separated
    shape: UI.ButtonGroup.Expressive      // or Standard
    selection: UI.ButtonGroup.Single      // or Actions / Multiple
    accessibleName: "Calendar view"
    UI.Button { text: "Day"; checked: true }
    UI.Button { text: "Week" }
    UI.Button { text: "Month" }
    onActivated: (index, button) => console.log(index, button.text)
}
```

The defaults are Connected, Standard and Actions. Actions are ordinary buttons;
Single makes sibling buttons exclusive; Multiple allows independent toggles.
Read `checkedButton` in Single mode or `checkedButtons` for selected buttons.
Set initial selection with `checked: true` on a child. All selection and actions
remain local unless the consumer explicitly saves them.

Connected groups round their outside ends and use smaller inside corners.
Separated groups use individual rounded buttons. Expressive groups animate their
corners to a softer square shape when pressed or selected. Shape variants and
corner calculations live in `ButtonGroup.qml`; `Button.qml` renders them. These
are Alvarium's Material-style variants, rather than a complete implementation of
the Material Expressive motion specification.

Use `buttonHeight`, `spacing` and `layoutDirection` to configure size, gaps and
right-to-left order. Keep buttons as direct children, including buttons produced
by a Repeater. Groups size to their content; larger containers can stretch them
using normal Layout properties on their buttons.

The Components page currently contains one card with an extra-small slider. Reference: [Material button groups](https://m3.material.io/components/button-groups/overview).

## Extra-small slider

Use `UI.Sliders` with the same value, range, step and `onMoved` API as
`Slider`. The horizontal track is 16dp high with an 8dp corner radius. Its 44dp
high, 4dp wide handle has a 6dp gap to each track segment. All dimensions use
`Units.dp`. Before-track color is `Theme.primary`, handle color is
`Theme.primary`, and after-track color is `Theme.onSecondaryContainer`. Track segments clamp to zero at the range endpoints. Right-to-left
layouts reverse their positions while preserving before/after colors.

## Color tokens

Theme exposes every generated Material color role with its canonical camelCase
name, mapped directly to the selected shell scheme. For example, `primary` pairs with
`onPrimary`, `secondary` with `onSecondary`, and `secondaryContainer` with
`onSecondaryContainer`. Each foreground role is distinct from its container role.

Use `onSurface` for surface text, `onSurfaceVariant` for secondary surface text,
and explicit `surfaceContainerLow`, `surfaceContainerHigh` or
`surfaceContainerHighest` roles for surfaces. The ambiguous `text`,
`secondaryText`, `container` and `control` color aliases have been removed.
The same canonical roles are available from Colors for the selected shell mode,
and with a `dark` prefix for explicitly dark surfaces. Old Colors `*Text` names
remain compatibility aliases for external configurations.

## Medium slider inset icon

Set `insetIcon` on `UI.Sliders` to a Material icon name, such as
`"music_note"`. It defaults to empty. Set `insetIconOnActiveTrack: true` (default) for the primary track or `false` for
the inactive secondary-container track. The icon sits near the handle and hides
when its selected segment is too short. `insetIconSize` (24dp),
`insetIconPadding` (8dp), and `insetIconColor` (`Theme.onPrimary` for active, `Theme.onSecondaryContainer` for inactive) are configurable.
`insetIconRotation` defaults to `-rotation` to keep the icon upright when rotating
the slider, including the volume popup’s −90° rotation.

Medium-slider icons default to sticky positioning (`insetIconSticky: true`): they
stay fixed at the maximum end of the inactive track, then move to the active side
of the handle as it approaches. `insetIconSwitchDistance` controls the remaining
inactive-track length at which this happens (default icon size plus two inset
paddings, currently 40dp). The threshold never drops below the space needed for
the icon. Moving back restores the inactive position. RTL and rotation are
handled automatically. Set `insetIconSticky: false` to use the manual
`insetIconOnActiveTrack` option instead.

All slider sizes share `UI.Sliders`. Set `size` to `UI.Sliders.ExtraSmall`,
`UI.Sliders.Small`, or `UI.Sliders.Medium` (default). All sizes support `stopper` and the optional inset icon.

```qml
UI.Sliders {
    size: UI.Sliders.Small
    stopper: "both"
}
```

Slider `variant` accepts `"standard"` (default), `"centered"`, or `"range"`.
Centered defaults to -1…1 with value 0; set symmetric `from` and `to` for another signed range.
Range uses `first.value` and `second.value`, with `first.onMoved` and `second.onMoved`
for user changes. The active track is the interval between the two handles.

Set `stopper` to `"none"` (default), `"start"`, `"end"`, or `"both"`.
Start and end follow the slider direction. Indicators use the corresponding track
foreground token and hide when covered by the handle gap. `showStopper: true` remains
a compatibility shortcut for `stopper: "end"`.

Use `steps: [1, 2, 3, 4, 5]` for discrete values with equally spaced 4dp markers.
The array should contain increasing numbers. The range defaults to the first and last
entries, and `value` reports the selected number. An empty array restores continuous movement.

Sizes `UI.Sliders.Large` and `UI.Sliders.ExtraLarge` use track/handle/radius/icon dimensions
56/68/16/24dp and 96/108/28/32dp respectively. Medium icons are 24dp; inset icons
are available only for Medium, Large, and ExtraLarge.

Set `showLabel: true` to show the current value 4dp above a pressed handle. Range sliders
show the label only for the handle being pressed. Labels use 12pt Roboto, inverse surface colors,
12dp vertical padding and 16dp horizontal padding. Labels float above the slider without changing its implicit height.

Animations use the canonical durationShort/Medium/Long/ExtraLong tokens and
easingEmphasized/Standard/Legacy/Linear curves from `Motion.qml`. Use
`Easing.BezierSpline` with `easing.bezierCurve: Motion.easingStandard`, for example.

`UI.QuickSettingsTile` provides the quick settings tile shape, animated state colors,
Material or SVG icon, optional mirrored icon, hover state, and tooltip. It works
inside `UI.ButtonGroup` and defaults to 56dp tall with 8dp horizontal padding.
Use `symbol`, `iconSource`, `checkable`, `checked`, `prominent`, and
`Accessible.name`; override `tooltipText` if the tooltip should differ from the name.
Device actions remain with the caller.

```qml
UI.QuickSettingsTile {
    symbol: "wifi"
    checkable: true
    Accessible.name: "Wi-Fi"
    onToggled: console.log(checked)
}
```

## Standalone showcase

Run `scripts/component-showcase`, or click the Widgets tile in Quick Settings (fourth row, second button). The separate `showcase.qml` entry point uses `components/Showcase.qml` for the scrollable category navigation and `ShowcaseExamples.qml` for local component demos. `ComponentGallery.qml` supplies the slider and progress tables. Reopening focuses the existing instance.

The official Material catalogue families now have working specimens, with related families grouped into pages. See [Material catalogue audit](MaterialCatalogueAudit.md) for the complete mapping, verified changes and retained Alvarium choices. The media-card preview is read-only and uses current MPRIS metadata. The app uses shared theme/typography tokens, a selected navigation indicator, keyboard-focusable destinations and scrollable content. Design reference: https://m3.material.io/foundations/ and https://m3.material.io/foundations/layout/canonical-examples/overview.

The launcher uses [SheetMotion](SheetMotion.md) for bottom-sheet motion and drag dismissal.
