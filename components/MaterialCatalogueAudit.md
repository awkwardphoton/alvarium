# Alvarium Material component catalogue audit

Reference: [Material 3 component catalogue](https://m3.material.io/components). Reviewed 19 October 2026, including the current Expressive variants and the baseline variants identified on those pages.

## Outcome

All 36 catalogue families have an Alvarium implementation and a working showcase specimen. Sixteen previously missing families were implemented through 17 new reusable types; a further `ToolTip` export makes the existing plain tooltip available through the component module. Related families share showcase pages rather than duplicating their implementations.

This audit checks component structure, the documented geometry/color/typography options, and interaction behavior. The implementation remains Qt Quick/QML, using the shared Theme, Units, Typography and Motion tokens. The official pages describe several platform-specific implementations; Alvarium does not pretend to be an Android implementation.

## Complete catalogue coverage

| Official family / specification | Alvarium types | Work completed / checked | Showcase page |
|---|---|---|---|
| [App bars](https://m3.material.io/components/app-bars/specs) | AppBar, AppBarIconButton | Retained small/centered, medium/large flexible and search configurations, subtitles and on-scroll color. App-bar actions now share IconButton's keyboard, disabled, tooltip and state handling. | App bars |
| [Badges](https://m3.material.io/components/badges/specs) | Badge | Checked 6dp small, 16dp large, 34dp maximum width, 3/8dp corners, four-character/999+ content limit, error/onError colors and upper trailing placement. Reused in new navigation/tabs. | Badges; Navigation bar; Tabs |
| [Button groups](https://m3.material.io/components/button-groups/specs) | ButtonGroup, Button | Checked connected/separated, five sizes, single/multiple/required selection, joined corners and 2dp connected gap. Existing width-transfer interaction retained. | Buttons and groups |
| [Buttons](https://m3.material.io/components/buttons/specs) | Button | Checked five sizes, round/square shape, pressed morph, default/toggle colors, five styles, disabled states and focus indication. Existing runtime tests retained. | Buttons and groups |
| [Cards](https://m3.material.io/components/cards/specs) | Card | Corrected elevated fill to surfaceContainerLow, filled to surfaceContainerHighest, outlined border to outlineVariant. Added optional activation, pointer/keyboard states, disabled handling and dragged state/elevation. Retained 12dp corners, 16dp padding and 8dp recommended spacing. | Cards |
| [Carousel](https://m3.material.io/components/carousel/specs) | Carousel | Checked existing layouts, masking, 28dp corners, spacing, item sizing and interaction examples. Existing runtime tests passed. | Carousel |
| [Checkbox](https://m3.material.io/components/checkbox/specs) | **Checkbox — new** | 18dp box/2dp corners, 48dp minimum target, 40dp state layer, checked/mixed/unchecked, error and disabled tokens, RTL labels and native group/keyboard semantics. | Checkbox |
| [Chips](https://m3.material.io/components/chips/specs) | Chip | Replaced the generic chip-only styling with assist/filter/input/suggestion configurations. Added 8dp corners, 18dp Material icons, 24dp circular avatar, optional elevation, selection, removal, 48dp targets and state/disabled tokens. Existing SVG/color overrides remain. | Chips |
| [Date pickers](https://m3.material.io/components/date-pickers/specs) | **DatePicker — new**, RangeCalendarMonth | Modal/docked/input, month/year/day views, locale week start, strict date validation, bounds, draft/commit/cancel, ranges and a virtualized continuous month list. Constrained/scrollable popup, today's outline and range selection colors. | Date and Time pickers |
| [Dialogs](https://m3.material.io/components/dialogs/specs) | **Dialog — new** | Basic and full-screen presentation; 28dp basic corners, 280–560dp basic width, 24dp padding, title/body/action spacing, icon, scrollable body, confirm validation and cancellation semantics. | Dialogs |
| [Divider](https://m3.material.io/components/divider/specs) | Divider | Checked 1dp outlineVariant, full/inset/middle-inset, supporting-text spacing, horizontal/vertical and caller margin controls. | Divider |
| [Extended FAB](https://m3.material.io/components/extended-fab/specs) | ExtendedFab | Checked existing 56/80/96dp variants, label/icon sizes, six color schemes, corner/padding tables, normal/lowered elevation and keyboard/focus behavior. Existing runtime tests passed. | Buttons and groups |
| [FAB menu](https://m3.material.io/components/fab-menu/specs) | FabMenu | Checked existing action pills, close affordance, anchor update, selection and keyboard/dismissal behavior. Existing runtime tests passed. | Buttons and groups |
| [Floating action button](https://m3.material.io/components/floating-action-button/specs) | **FloatingActionButton — new** | Reuses ExtendedFab's geometry, six color schemes, normal/lowered elevation and states with square icon-only 56/80/96dp footprints. Explicit accessible action name. | Floating action buttons; Toolbars |
| [Icon buttons](https://m3.material.io/components/icon-buttons/specs) | **IconButton — new** | Five sizes, three widths, round/square, four color styles, selected shape reversal, 48dp minimum small targets, 1/2/3dp outlines, fast spatial spring and disabled/focus/hover/press states. | Icon buttons |
| [Lists](https://m3.material.io/components/lists/specs) | Lists, ListItem | Checked standard/segmented and selection modes. Corrected trailing padding to 24dp. Added expansion content/state and horizontal swipe intent signals, with animated expansion and dragged state. Existing content/media/action slots remain. | Lists |
| [Loading indicator](https://m3.material.io/components/loading-indicator/specs) | LoadingIndicator | Checked primary and contained onPrimaryContainer/primaryContainer roles. Added a proportional 48dp layout footprint around the existing reference-tuned animation; retained the requested shape sequence and motion. | Loading and progress |
| [Menus](https://m3.material.io/components/menus/specs) | Menu, MenuItem, MenuSeparator | Kept expressive standard/vibrant/grouped menus; added explicit baseline geometry (4dp container, 48dp rows, 24dp icons and 12dp horizontal padding). Corrected focus layer opacity. Existing keyboard/submenu tests passed. | Menus |
| [Navigation bar](https://m3.material.io/components/navigation-bar/specs) | **NavigationBar — new** | Flexible 64dp bar, equally distributed vertical or content-sized horizontal destinations, 56×32dp vertical / 40dp-high horizontal indicators, selection/badges/disabled states and keyboard navigation. | Navigation bar |
| [Navigation drawer](https://m3.material.io/components/navigation-drawer/specs) | **NavigationDrawer, ModalNavigationDrawer — new** | Standard/modal, 360dp width, 56dp items, 24dp icons, 12dp outer padding, trailing corners, selection, badges, scrolling, keyboard focus and modal dismissal. | Navigation drawer |
| [Navigation rail](https://m3.material.io/components/navigation-rail/specs) | NavigationRail, NavigationRailItem, ModalNavigationRail | Checked existing collapsed/expanded/modal configurations, header/FAB slots, badges, selection, label visibility, width range and keyboard navigation. | Navigation rail |
| [Progress indicators](https://m3.material.io/components/progress-indicators/specs) | Progress | Checked existing linear/circular, determinate/indeterminate, flat/wavy, variable thickness, rounded ends, track gap, stop and seeking examples. Kept explicitly requested wave and cycle tuning. | Loading and progress |
| [Radio button](https://m3.material.io/components/radio-button/specs) | **RadioButton — new** | 20dp ring, 10dp selected dot, 40dp state layer and 48dp minimum target; correct selected/unselected/disabled colors, native exclusive groups and keyboard activation. | Radio Button |
| [Search](https://m3.material.io/components/search/specs) | Search | Checked contained/divided and docked/full-screen, 56dp default, same-width anchored results and results state styling. Retained the requested 48dp compact extension and 2dp dock separation. Existing runtime tests passed. | Search |
| [Bottom sheets](https://m3.material.io/components/bottom-sheets/specs) | **BottomSheet — new** | Modal and nonmodal presentation, 640dp width cap, responsive edge/top margins, surfaceContainerLow, rounded top corners, 32×4dp handle, drag/return/dismiss and scrolling. | Sheets |
| [Side sheets](https://m3.material.io/components/side-sheets/specs) | **SideSheet — new** | Standard/modal surface mapping, 400dp cap, 24dp body padding, optional divider, title/close control and independently scrolling content. | Sheets |
| [Sliders](https://m3.material.io/components/sliders/specs) | Sliders, SliderControl, SliderValueLabel | Checked all five size tables, standard/centered/range, stops/steps, disabled track opacity and inset icons. Added working vertical orientation with shared interaction logic, upright icon/label text, and at least 48×44dp value bubbles. Corrected pop duration to durationShort3. | Sliders |
| [Snackbar](https://m3.material.io/components/snackbar/specs) | **Snackbar — new** | Inverse surface/content/action roles, bottom placement, optional action/close, wrapped content and long-action arrangement, timed dismissal with hover/focus hold and queueing. | Snackbar |
| [Split button](https://m3.material.io/components/split-button/specs) | **SplitButton — new** | Five sizes/four styles, 2dp gap, official inner-corner/padding/icon tables, main action plus shared menu, selected trailing shape and arrow rotation. | Split buttons |
| [Segmented buttons](https://m3.material.io/components/segmented-buttons/specs) | **SegmentedButton — new** | Baseline compatibility: joined 40dp segments/48dp targets, 1dp outline, selected secondaryContainer/check mark, single/multiple/required selection and keyboard focus. Expressive replacement is identified in the specimen. | Segmented buttons |
| [Switch](https://m3.material.io/components/switch/specs) | Switch | Retained 52×32dp track and 16/24/28dp thumb sizes. Corrected off thumb to 24dp when an icon exists; removed selected outline, added 48dp target, 40dp state layer, disabled per-part colors and native adjacent labels/RTL. | Switch |
| [Tabs](https://m3.material.io/components/tabs/specs) | **Tabs — new** | Primary/secondary, fixed/scrollable, label and icon+label, 48/64dp heights, 24dp icons, 3/2dp indicators, divider, badges, disabled items and keyboard selection. | Tabs |
| [Text fields](https://m3.material.io/components/text-fields/specs) | TextField | Added filled/outlined 56dp containers, body.large text, floating labels, leading/trailing icons, supporting/error text, counter, maximum characters, native validation and disabled/focus states. Supporting content adds its own height. | Text Fields |
| [Time pickers](https://m3.material.io/components/time-pickers/specs) | **TimePicker — new** | Dial/input, 12/24-hour, responsive horizontal/vertical, 256dp clock, 48dp selector, 2dp hand, correct field/period dimensions and typography, AM/PM, input validation and draft commit/cancel. | Date and Time pickers |
| [Toolbars](https://m3.material.io/components/toolbars/specs) | **Toolbar — new** | Docked/floating, standard/vibrant, horizontal/vertical, 64dp thickness, rounded floating shapes and custom action content. Includes paired floating-toolbar/FAB specimen. | Toolbars |
| [Tooltips](https://m3.material.io/components/tooltips/specs) | ToolTip, RichToolTip, StyledToolTip | Exported the existing plain tooltip, retained its shared positioning/dismissal/motion system, and added rich action content/signals. Checked 24dp plain height and rich 12/8/16dp padding. | Tooltips |

## Shared implementation changes

- `qmldir` registers all additions. `CatalogueExamples.qml` supplies working specimens; `Showcase.qml`, `ShowcaseExamples.qml` and `ComponentGallery.qml` integrate the pages.
- `AppBarIconButton` now specializes IconButton, preserving its public symbol/iconColor/accessibleName interface.
- The original slider engine moved to `SliderControl.qml`. `Sliders.qml` forwards its public values/options/signals and handles orientation. Existing manually rotated volume sliders remain compatible.
- Card, switch and text-field documentation was updated. [CatalogueComponents.md](CatalogueComponents.md) contains APIs, geometry, behavior and usage for the additions.
- Existing application code is not bulk-replaced with new controls in unrelated flows. Shared controls already used by the apps receive the fixes automatically.

## Deliberate Alvarium choices retained

These are not silently represented as exact official defaults:

- Sliders still default to Medium, as used throughout the shell, rather than changing all existing call sites to the official XS default. Explicit sizing remains available. Value bubbles retain the requested horizontal/vertical padding and grow for content.
- Loading indicator geometry, seven-shape order, spring response, rotation and 1.1 pulse retain the user's video-reference tuning. Its layout now reserves a 48dp footprint at the default specimen size; changing `size` scales this proportionally.
- Progress retains the requested circular amplitude, wavelengths, seek thumb sizing, easing and long indeterminate pause. These are application extensions/tuning, rather than a replacement with a platform's stock animation.
- ButtonGroup retains its documented 15% local width-transfer tuning. Motion spring constants continue through the existing QML spring-unit conversion.
- Search retains the optional compact mode and the requested dock separation/alignment behavior.
- Rich tooltips retain the explicitly requested inverse-surface color mapping shared with plain tooltips, rather than changing existing shell tooltips to a different rich surface. The requested 1.5-second hover-out delay and above-target offsets remain.
- Existing divider margins and shelf/shell-specific components are retained; they are not separate families in the Material catalogue.
- Deprecated baseline designs are not made the preferred defaults. Segmented buttons and baseline menus are available explicitly; Expressive navigation/app-bar replacements remain the defaults already used by Alvarium.

## Validation

`scripts/tests/run-material-catalogue-runtime` exercises pointer/keyboard input, mixed/disabled/exclusive selection, five icon sizes, switch pressed size, segmented selection rules, field input limits, chip removal, tab/navigation focus, horizontal/vertical slider movement, range values, list expansion, strict leap-day/bounds validation, range normalization, time input validation and AM/PM values, confirmation gates, Escape dismissal, snackbar queueing and split-menu activation.

All eight runtime suites passed: the new catalogue suite and the existing button, button-group, extended-FAB, FAB-menu, carousel, menu and search suites. Settings, Music, Files and Video also loaded successfully in application smoke checks. Light-theme specimens were rendered; the running dark-theme showcase on workspace 9 was checked separately.

The checks cover the QML interactions and rendered specimens; they do not constitute a screen-reader/platform accessibility certification or a pixel comparison of every state at every density. Date input is explicitly ISO, although calendar names/week start are localized. Application-specific actions, data persistence, destructive-operation confirmation and adaptive placement belong to consuming apps.

