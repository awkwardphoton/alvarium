pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI
import "../bar" as Bar

// Desktop widgets on a grid below the windows, plus "peek desktop", which
// draws the wallpaper and widgets above the windows until dismissed.
Scope {
    id: root
    property bool peeking: false
    property bool editing: false
    // The widget picker, shown over the edit grid.
    property bool picking: false
    property string pickerMessage: ""
    readonly property var screens: screenVariants.instances
    readonly property var components: ({weather: weatherWidget, calendar: calendarWidget, bus: busWidget, turntable: turntableWidget, battery: batteryWidget, clock: clockWidget,
        digital: digitalWidget, media: mediaWidget, timers: timersWidget, users: usersWidget})
    // The widget whose settings sheet is open (the bus stop picker), or -1.
    property int configuring: -1
    readonly property string configuringType: DesktopStyle.widgets[configuring]?.type ?? ""
    readonly property string wallpaperUrl: Colors.wallpaper
        ? "file://" + Colors.wallpaper.split("/").map(encodeURIComponent).join("/") : ""

    IpcHandler {
        target: "desktop"
        function peek(): void { root.peeking = !root.peeking; }
        function showDesktop(): void { root.peeking = true; }
        function hideDesktop(): void { root.peeking = false; }
        function edit(): void { root.editing = !root.editing; }
        function widgets(): void { root.openPicker(); }
    }
    onPeekingChanged: if (!peeking) editing = false
    onEditingChanged: { if (!editing) picking = false; else hintDismissed = false; }
    function configure(index) { picking = false; configuring = index; }
    // Saves a widget's own setting, such as the bus stop it watches.
    function setOption(index, key, value) {
        const next = DesktopStyle.widgets.slice();
        if (!next[index]) return;
        next[index] = Object.assign({}, next[index], {[key]: value});
        // An empty value clears the option.
        if (value === "") delete next[index][key];
        ShellSettings.set("desktop", "widgets", next);
    }
    // The edit hint card comes back each time editing opens.
    property bool hintDismissed: false
    function openPicker() { pickerMessage = ""; editing = true; picking = true; }

    // Whether cells fit the size limits and the grid without overlapping another
    // widget. An index past the end checks a new widget.
    function fits(index, cells, grid, widgets) {
        const limits = DesktopStyle.sizeLimits[cells.type] ?? {minColumns: 1, minRows: 1, maxColumns: 8, maxRows: 8};
        if (cells.columns < limits.minColumns || cells.rows < limits.minRows
            || cells.columns > limits.maxColumns || cells.rows > limits.maxRows
            || cells.column < 0 || cells.row < 0
            || cells.column + cells.columns > grid.columns || cells.row + cells.rows > grid.rows) return false;
        return !widgets.some((widget, other) => {
            if (other === index) return false;
            const placed = grid.resolve(widget);
            return cells.column < placed.column + placed.columns && placed.column < cells.column + cells.columns
                && cells.row < placed.row + placed.rows && placed.row < cells.row + cells.rows;
        });
    }
    // Saves a new placement if it fits. An index past the end adds a widget.
    function place(index, cells, grid) {
        if (!fits(index, cells, grid, DesktopStyle.widgets)) return false;
        const next = DesktopStyle.widgets.slice();
        next[index] = grid.anchored(cells);
        ShellSettings.set("desktop", "widgets", next);
        return true;
    }
    // The first free cells of a size, scanning rows from the top and columns from
    // the right, or null when there is no room.
    function freeSpot(type, columns, rows, grid, widgets) {
        for (let row = 0; row + rows <= grid.rows; row++) {
            for (let step = 0; step + columns <= grid.columns; step++) {
                const cells = {type: type, column: grid.columns - columns - step, row: row, columns: columns, rows: rows};
                if (fits(widgets.length, cells, grid, widgets)) return cells;
            }
        }
        return null;
    }
    // Adds a widget in the first free spot; says so in the picker when it does not fit.
    function add(type, columns, rows, grid) {
        const cells = freeSpot(type, columns, rows, grid, DesktopStyle.widgets);
        const index = DesktopStyle.widgets.length;
        if (cells && place(index, cells, grid)) {
            picking = false;
            // Widgets that need settings ask for them straight away.
            if (DesktopStyle.setupRequired.includes(type)) configuring = index;
            return true;
        }
        pickerMessage = "There is no free space for a " + columns + " × " + rows + " widget. Move or remove one, or choose a smaller size.";
        return false;
    }
    // One row per widget, holding its saved entry as JSON. The widget layers
    // repeat over this rather than the saved list, which is replaced on every
    // save: rows only change in place, so moving, resizing or changing a widget
    // keeps every widget as it is, and removing one keeps the rest.
    ListModel { id: placements }
    function syncPlacements() {
        const widgets = DesktopStyle.widgets;
        while (placements.count > widgets.length) placements.remove(placements.count - 1);
        widgets.forEach((widget, index) => {
            const entry = JSON.stringify(widget);
            if (index >= placements.count) placements.append({entry: entry});
            else if (placements.get(index).entry !== entry) placements.setProperty(index, "entry", entry);
        });
    }
    Connections {
        target: DesktopStyle
        function onWidgetsChanged() { root.syncPlacements(); }
    }
    Component.onCompleted: syncPlacements()
    function remove(index) {
        // Drop this widget's own row first, so the widgets after it keep theirs.
        placements.remove(index);
        const next = DesktopStyle.widgets.slice();
        next.splice(index, 1);
        ShellSettings.set("desktop", "widgets", next);
    }
    Connections {
        target: PanelEffects
        function onCloseRequested() { root.peeking = false; }
    }

    Component { id: weatherWidget; WeatherWidget {} }
    Component { id: calendarWidget; CalendarWidget {} }
    Component { id: busWidget; BusWidget {} }
    Component { id: turntableWidget; TurntableWidget {} }
    Component { id: batteryWidget; BatteryWidget {} }
    Component { id: clockWidget; ClockWidget {} }
    Component { id: digitalWidget; DigitalClockWidget {} }
    Component { id: mediaWidget; MediaCard {} }
    Component { id: timersWidget; TimersWidget {} }
    Component { id: usersWidget; UsersWidget {} }

    component WidgetLayer: DesktopGrid {
        id: grid
        Repeater {
            model: placements
            delegate: Item {
                id: placed
                objectName: "placedWidget"
                required property int index
                required property string entry
                readonly property var modelData: JSON.parse(entry)
                property var preview: null // cells while a move or resize is in progress
                readonly property var cells: preview ?? grid.resolve(modelData)
                readonly property rect slot: grid.rect(cells.column, cells.row, cells.columns, cells.rows)
                x: slot.x; y: slot.y; width: slot.width; height: slot.height
                Behavior on x { enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
                Behavior on y { enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
                Behavior on width { enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
                Behavior on height { enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }

                function finish() {
                    if (preview) root.place(index, preview, grid);
                    preview = null;
                }
                // Widgets scale in when they appear, and play their exit before removal.
                property bool entered: false
                property bool removing: false
                Component.onCompleted: entered = true

                UI.Reveal {
                    anchors.fill: parent
                    shown: placed.entered && !placed.removing
                    hiddenScale: 0.8
                    onOpacityChanged: if (opacity === 0 && placed.removing) root.remove(placed.index)
                    Loader {
                        objectName: "widgetLoader"
                        anchors.fill: parent
                        enabled: !root.editing
                        sourceComponent: root.components[placed.modelData.type] ?? null
                        // Widgets with columns and rows lay out by their size in cells.
                        onLoaded: {
                            if (item && "columns" in item && "rows" in item) {
                                item.columns = Qt.binding(() => placed.cells.columns);
                                item.rows = Qt.binding(() => placed.cells.rows);
                            }
                            // Bus widgets watch the stop saved with them.
                            if (item && "stop" in item) item.stop = Qt.binding(() => placed.modelData.stop ?? "");
                            if (item && "line" in item) item.line = Qt.binding(() => placed.modelData.line ?? "");
                            if (item && "action" in item) item.action = Qt.binding(() => placed.modelData.action ?? "next");
                            if (item && item.configureRequested) item.configureRequested.connect(() => root.configure(placed.index));
                            if (item && item.optionChanged) item.optionChanged.connect((key, value) => root.setOption(placed.index, key, value));
                        }
                    }
                }

                // Edit frame: drag the widget to move it, or an edge handle to resize it.
                Rectangle {
                    opacity: frame.opacity
                    visible: frame.visible
                    scale: frame.scale
                    anchors { fill: parent; margins: -Units.dp(6) }
                    radius: DesktopStyle.cardRadius + Units.dp(6)
                    color: "transparent"
                    // White over the wallpaper, as on Android's widget resize frame.
                    border.width: Units.dp(2)
                    border.color: "white"
                }
                MouseArea {
                    property point origin
                    property var start
                    anchors.fill: parent
                    visible: root.editing && !placed.removing
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    Accessible.name: "Move widget"
                    onPressed: mouse => { origin = mapToItem(grid, mouse.x, mouse.y); start = placed.cells; }
                    onPositionChanged: mouse => {
                        if (!pressed) return;
                        const point = mapToItem(grid, mouse.x, mouse.y);
                        const column = Math.round((point.x - origin.x) / grid.step) + start.column;
                        const row = Math.round((point.y - origin.y) / grid.step) + start.row;
                        placed.preview = Object.assign({}, start, {
                            column: Math.max(0, Math.min(grid.columns - start.columns, column)),
                            row: Math.max(0, Math.min(grid.rows - start.rows, row))});
                    }
                    onReleased: placed.finish()
                    onCanceled: placed.preview = null
                }
                // Handles and the remove cross scale in with the frame while editing.
                UI.Reveal {
                    id: frame
                    anchors.fill: parent
                    shown: root.editing && !placed.removing
                    hiddenScale: 1.06
                    speed: "fast"
                    Repeater {
                        model: ["left", "right", "top", "bottom"]
                        delegate: Rectangle {
                            id: handle
                            required property string modelData
                            readonly property bool horizontal: modelData === "left" || modelData === "right"
                            // Round white dots at the middle of each edge.
                            width: Units.dp(14)
                            height: width
                            radius: width / 2
                            x: modelData === "left" ? -Units.dp(6) - width / 2 : modelData === "right" ? placed.width + Units.dp(6) - width / 2 : (placed.width - width) / 2
                            y: modelData === "top" ? -Units.dp(6) - height / 2 : modelData === "bottom" ? placed.height + Units.dp(6) - height / 2 : (placed.height - height) / 2
                            color: "white"
                            scale: handleArea.pressed ? 1.3 : handleArea.containsMouse ? 1.15 : 1
                            Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping } }
                            Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
                            MouseArea {
                                id: handleArea
                                property var start
                                anchors { fill: parent; margins: -Units.dp(12) }
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: handle.horizontal ? Qt.SizeHorCursor : Qt.SizeVerCursor
                                Accessible.name: "Resize widget " + handle.modelData
                                onPressed: start = placed.cells
                                onPositionChanged: mouse => {
                                    if (!pressed) return;
                                    const point = mapToItem(grid, mouse.x, mouse.y);
                                    const next = Object.assign({}, start);
                                    const right = start.column + start.columns, bottom = start.row + start.rows;
                                    if (handle.modelData === "left") { next.column = Math.min(right - 1, grid.columnLine(point.x)); next.columns = right - next.column; }
                                    if (handle.modelData === "right") next.columns = Math.max(1, grid.columnLine(point.x) - start.column);
                                    if (handle.modelData === "top") { next.row = Math.min(bottom - 1, grid.rowLine(point.y)); next.rows = bottom - next.row; }
                                    if (handle.modelData === "bottom") next.rows = Math.max(1, grid.rowLine(point.y) - start.row);
                                    const limits = DesktopStyle.sizeLimits[start.type] ?? {minColumns: 1, minRows: 1, maxColumns: 8, maxRows: 8};
                                    if (next.columns < limits.minColumns || next.columns > limits.maxColumns
                                        || next.rows < limits.minRows || next.rows > limits.maxRows) return;
                                    placed.preview = next;
                                }
                                onReleased: placed.finish()
                                onCanceled: placed.preview = null
                            }
                        }
                    }
                    // Settings: a small gear on the top-left corner, for widgets that have them.
                    Rectangle {
                        objectName: "configureWidget"
                        visible: DesktopStyle.configurable.includes(placed.modelData.type)
                        width: Units.dp(28); height: width; radius: width / 2
                        x: -Units.dp(6) - width * 0.3
                        y: -Units.dp(6) - height * 0.3
                        color: configureArea.containsMouse ? UI.Theme.secondaryContainer : "white"
                        Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                        Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
                        Accessible.role: Accessible.Button
                        Accessible.name: "Widget settings"
                        UI.MaterialIcon {
                            anchors.centerIn: parent
                            icon: "settings"
                            iconSize: Units.dp(18)
                            color: configureArea.containsMouse ? UI.Theme.onSecondaryContainer : "#1f1f1f"
                        }
                        MouseArea {
                            id: configureArea
                            anchors { fill: parent; margins: -Units.dp(4) }
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.configure(placed.index)
                        }
                    }
                    // Remove: a small cross on the frame's top-right corner.
                    Rectangle {
                        objectName: "removeWidget"
                        width: Units.dp(28); height: width; radius: width / 2
                        x: placed.width + Units.dp(6) - width * 0.7
                        y: -Units.dp(6) - height * 0.3
                        // White like the frame and handles; red-tinted on hover.
                        color: removeArea.containsMouse ? UI.Theme.errorContainer : "white"
                        Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                        Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
                        Accessible.role: Accessible.Button
                        Accessible.name: "Remove widget"
                        UI.MaterialIcon {
                            anchors.centerIn: parent
                            icon: "close"
                            iconSize: Units.dp(18)
                            color: removeArea.containsMouse ? UI.Theme.onErrorContainer : "#1f1f1f"
                        }
                        MouseArea {
                            id: removeArea
                            anchors { fill: parent; margins: -Units.dp(4) }
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: placed.removing = true
                        }
                    }
                }
            }
        }
    }

    Variants {
        id: screenVariants
        model: Quickshell.screens
        delegate: Scope {
            id: perScreen
            required property var modelData
            readonly property var peekWindow: peekWindow

            PanelWindow {
                screen: perScreen.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "alvarium-desktop"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.keyboardFocus: root.editing || root.configuring >= 0 ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
                Item {
                    id: desktop
                    anchors.fill: parent
                    focus: true
                    Keys.onEscapePressed: if (root.configuring >= 0) root.configuring = -1; else if (root.picking) root.picking = false; else root.editing = false
                    // Long-press the wallpaper to edit and click it (or Done, or Escape) to
                    // finish; right-click it for the desktop menu.
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        pressAndHoldInterval: 600
                        onPressAndHold: root.editing = true
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) desktopMenu.popup(desktop, mouse.x, mouse.y);
                            else root.editing = false;
                        }
                    }
                    WidgetLayer { id: desktopLayer; anchors.fill: parent }
                    DesktopEditHint {
                        // A 4 × 2 card in the middle of the screen.
                        width: Units.dp(416); height: Units.dp(192)
                        x: (desktopLayer.width - width) / 2; y: (desktopLayer.height - height) / 2
                        shown: root.editing && !root.picking && !root.hintDismissed
                        onCustomizeRequested: root.openPicker()
                        onDismissRequested: root.hintDismissed = true
                    }
                    DesktopEditBar {
                        shown: root.editing && !root.picking
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Units.topBarHeight + Units.dp(16)
                        onWidgetsRequested: root.openPicker()
                        onDoneRequested: root.editing = false
                    }
                    WidgetPicker {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.picking
                        components: root.components
                        cell: desktopLayer.cell
                        gap: desktopLayer.gap
                        message: root.pickerMessage
                        onChosen: (type, columns, rows) => root.add(type, columns, rows, desktopLayer)
                        onClosed: root.picking = false
                    }
                    BusStopPicker {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.configuringType === "bus"
                        onChosen: stop => { root.setOption(root.configuring, "stop", stop); root.configuring = -1; }
                        onClosed: root.configuring = -1
                    }
                    TurntableOptions {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.configuringType === "turntable"
                        action: DesktopStyle.widgets[root.configuring]?.action ?? "next"
                        onOptionChanged: (key, value) => root.setOption(root.configuring, key, value)
                        onClosed: root.configuring = -1
                    }
                    TimerSheet {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.configuringType === "timers"
                        onStarted: seconds => { Timers.start(seconds); root.configuring = -1; }
                        onClosed: root.configuring = -1
                    }
                    DesktopMenu {
                        id: desktopMenu
                        onWidgetsRequested: root.openPicker()
                        onEditRequested: root.editing = true
                    }
                }
            }

            // Peek covers the windows between the top bar and the shelf, which stay usable.
            PanelWindow {
                id: peekWindow
                screen: perScreen.modelData
                property bool shown: false
                // Drives the springs: the wallpaper settles and the widgets rise in.
                property bool open: false
                visible: shown
                anchors { top: true; bottom: true; left: true; right: true }
                margins { top: Units.topBarHeight; bottom: Units.shelfHeight }
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "alvarium-desktop-peek"
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.keyboardFocus: root.peeking ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                Item {
                    id: scene
                    // Lay out in screen coordinates so the wallpaper and grid line up
                    // with the Bottom layer underneath.
                    x: 0; y: -Units.topBarHeight
                    width: perScreen.modelData.width
                    height: perScreen.modelData.height
                    focus: true
                    Keys.onEscapePressed: if (root.configuring >= 0) root.configuring = -1; else if (root.picking) root.picking = false; else if (root.editing) root.editing = false; else root.peeking = false

                    Rectangle { anchors.fill: parent; color: UI.Theme.surface }
                    UI.WallpaperImage {
                        anchors.fill: parent
                        source: root.wallpaperUrl
                        scale: peekWindow.open ? 1 : 1.04
                        Behavior on scale {
                            enabled: !Motion.reducedMotion
                            SpringAnimation { spring: Motion.qtSpring(Motion.springSlowSpatialStiffness); damping: Motion.springSlowSpatialDamping; epsilon: 0.0005 }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        pressAndHoldInterval: 600
                        onPressAndHold: root.editing = true
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) peekMenu.popup(scene, mouse.x, mouse.y);
                            else if (root.editing) root.editing = false;
                            else root.peeking = false;
                        }
                    }
                    UI.Reveal {
                        objectName: "peekWidgets"
                        anchors.fill: parent
                        shown: peekWindow.open
                        hiddenScale: 0.92
                        WidgetLayer { id: peekLayer; anchors.fill: parent }
                    }
                    DesktopEditHint {
                        // A 4 × 2 card in the middle of the screen.
                        width: Units.dp(416); height: Units.dp(192)
                        x: (peekLayer.width - width) / 2; y: (peekLayer.height - height) / 2
                        shown: root.editing && !root.picking && !root.hintDismissed
                        onCustomizeRequested: root.openPicker()
                        onDismissRequested: root.hintDismissed = true
                    }
                    DesktopEditBar {
                        shown: root.editing && !root.picking
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Units.topBarHeight + Units.dp(16)
                        onWidgetsRequested: root.openPicker()
                        onDoneRequested: root.editing = false
                    }
                    WidgetPicker {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.picking
                        components: root.components
                        cell: peekLayer.cell
                        gap: peekLayer.gap
                        message: root.pickerMessage
                        onChosen: (type, columns, rows) => root.add(type, columns, rows, peekLayer)
                        onClosed: root.picking = false
                    }
                    BusStopPicker {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.configuringType === "bus"
                        onChosen: stop => { root.setOption(root.configuring, "stop", stop); root.configuring = -1; }
                        onClosed: root.configuring = -1
                    }
                    TurntableOptions {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.configuringType === "turntable"
                        action: DesktopStyle.widgets[root.configuring]?.action ?? "next"
                        onOptionChanged: (key, value) => root.setOption(root.configuring, key, value)
                        onClosed: root.configuring = -1
                    }
                    TimerSheet {
                        anchors.fill: parent
                        anchors.topMargin: Units.topBarHeight
                        anchors.bottomMargin: Units.shelfHeight
                        shown: root.configuringType === "timers"
                        onStarted: seconds => { Timers.start(seconds); root.configuring = -1; }
                        onClosed: root.configuring = -1
                    }
                    DesktopMenu {
                        id: peekMenu
                        onWidgetsRequested: root.openPicker()
                        onEditRequested: root.editing = true
                    }
                }
                Connections {
                    target: root
                    function onPeekingChanged() {
                        if (root.peeking) {
                            exitMotion.stop();
                            if (!peekWindow.shown) scene.opacity = 0;
                            peekWindow.shown = true;
                            peekWindow.open = true;
                            enterMotion.restart();
                            scene.forceActiveFocus();
                        } else if (peekWindow.shown) {
                            enterMotion.stop();
                            peekWindow.open = false;
                            exitMotion.restart();
                        }
                    }
                }
                NumberAnimation {
                    id: enterMotion
                    target: scene; property: "opacity"; to: 1
                    duration: Motion.duration(Motion.durationMedium2)
                    easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate
                }
                NumberAnimation {
                    id: exitMotion
                    target: scene; property: "opacity"; to: 0
                    // The effects curve settles at the end, so the scene doesn't drop out on its last frames.
                    duration: Motion.duration(Motion.durationMedium2)
                    easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects
                    onFinished: peekWindow.shown = false
                }
            }
        }
    }
}
