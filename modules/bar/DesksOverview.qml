pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../../components" as UI

// Desks overview: one card per Hyprland workspace on the focused monitor, with
// live window thumbnails. Click a window to focus it, drag it onto another desk
// to move it, or use the last card to start a new desk.
PanelWindow {
    id: root
    readonly property var monitor: Hyprland.focusedMonitor
    readonly property var desks: Hyprland.workspaces.values
        .filter(workspace => workspace.id > 0 && workspace.monitor === monitor)
        .sort((a, b) => a.id - b.id)
    readonly property int nextDeskId: {
        const used = Hyprland.workspaces.values.map(workspace => workspace.id);
        let id = 1;
        while (used.includes(id)) ++id;
        return id;
    }
    property bool shown: false
    property var dragged: null // HyprlandToplevel being dragged

    visible: false
    screen: Quickshell.screens.find(screen => screen.name === monitor?.name) ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-desks"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "desks"
        function open(): void { root.open(); }
        function close(): void { root.close(); }
        function toggle(): void { if (root.shown) root.close(); else root.open(); }
    }

    function open() {
        if (shown) return;
        releasing = [];
        Hyprland.refreshToplevels();
        Hyprland.refreshWorkspaces();
        PanelEffects.closeRequested();
        exitMotion.stop();
        shown = true;
        visible = true;
        content.opacity = 0;
        content.scale = Motion.reducedMotion ? 1 : 0.96;
        enterMotion.restart();
        Qt.callLater(() => {
            // Open on the active desk without scrolling to it.
            jumping = true;
            centerActiveDesk();
            jumping = false;
            keys.forceActiveFocus();
        });
    }
    property bool jumping: false
    readonly property int activeDeskIndex: desks.findIndex(desk => desk.id === monitor?.activeWorkspace?.id)
    onActiveDeskIndexChanged: if (shown) centerActiveDesk()
    function centerActiveDesk() {
        deskList.currentIndex = Math.max(0, activeDeskIndex);
    }
    function close() {
        if (!shown) return;
        shown = false;
        dragged = null;
        enterMotion.stop();
        exitMotion.restart();
    }

    function address(toplevel) {
        const raw = String(toplevel?.address ?? "");
        if (!/^(0x)?[0-9a-f]+$/i.test(raw)) return "";
        return raw.toLowerCase().startsWith("0x") ? raw : "0x" + raw;
    }
    function dispatch(request) {
        Quickshell.execDetached(["hyprctl", "eval", request]);
    }
    function switchTo(id) {
        dispatch("hl.dispatch(hl.dsp.focus({workspace = " + Math.floor(id) + "}))");
        close();
    }
    function focusWindow(toplevel) {
        const target = address(toplevel);
        if (!target) return;
        // Same as WindowFocus: focus without warping the pointer to the window.
        dispatch('local previous = hl.get_config("cursor.no_warps"); '
            + 'hl.config({cursor = {no_warps = true}}); '
            + 'local ok, err = pcall(function() hl.dispatch(hl.dsp.focus({window = "address:' + target + '"})) end); '
            + 'hl.config({cursor = {no_warps = previous}}); '
            + 'if not ok then error(err) end');
        close();
    }
    function moveWindow(toplevel, id) {
        const target = address(toplevel);
        if (!target || toplevel.workspace?.id === id) return;
        dispatch("hl.dispatch(hl.dsp.window.move({workspace = " + Math.floor(id) + ", window = 'address:" + target + "', follow = false}))");
    }
    // Stop capturing a window before closing it; a capture that outlives its
    // toplevel is a Wayland protocol error that disconnects the whole shell.
    property var releasing: []
    function closeWindow(toplevel) {
        if (!address(toplevel) || releasing.includes(toplevel)) return;
        releasing = releasing.concat([toplevel]);
        releaseDelay.restart();
    }
    Timer {
        id: releaseDelay
        interval: 100
        onTriggered: {
            for (const toplevel of root.releasing) {
                const target = root.address(toplevel);
                if (target) root.dispatch("hl.dispatch(hl.dsp.window.close({window = 'address:" + target + "'}))");
            }
            // Keep them uncaptured until the overview reopens; the window may
            // take a moment to unmap.
        }
    }
    function newDesk() {
        // Keep the overview open; the new, empty desk stays while it is active
        // and the list re-centres on it when it appears.
        dispatch("hl.dispatch(hl.dsp.focus({workspace = " + nextDeskId + "}))");
    }
    function deskName(desk) {
        return /^\d+$/.test(desk.name) ? "Desk " + desk.name : desk.name;
    }
    function windowSize(toplevel) {
        const size = toplevel?.lastIpcObject?.size;
        return size && size[0] > 0 && size[1] > 0 ? size : [16, 10];
    }

    // Justified rows: keep each window's aspect ratio and pick the row count
    // that gives the thumbnails the most area. Heights include the title bar.
    function arrange(windows, width, height, gap, header) {
        const count = windows.length;
        if (!count || width <= 0 || height <= 0) return [];
        const aspects = windows.map(window => { const size = windowSize(window); return size[0] / size[1]; });
        let best = null;
        for (let rows = 1; rows <= count; ++rows) {
            const perRow = Math.ceil(count / rows);
            const groups = [];
            for (let i = 0; i < count; i += perRow)
                groups.push(aspects.slice(i, i + perRow).map((_, k) => i + k));
            const rowHeight = Math.min((height - gap * (groups.length - 1)) / groups.length, height * 0.7);
            const heights = groups.map(group => {
                const total = group.reduce((sum, i) => sum + aspects[i], 0);
                return Math.min(rowHeight, (width - gap * (group.length - 1)) / total + header);
            });
            const area = groups.reduce((sum, group, row) => sum + group.reduce(
                (rowSum, i) => rowSum + aspects[i] * Math.pow(heights[row] - header, 2), 0), 0);
            if (!best || area > best.area * 1.001) best = {area, groups, heights};
        }
        const rects = [];
        let y = (height - best.heights.reduce((sum, h) => sum + h, 0) - gap * (best.groups.length - 1)) / 2;
        best.groups.forEach((group, row) => {
            const h = best.heights[row];
            const widths = group.map(i => aspects[i] * (h - header));
            let x = (width - widths.reduce((sum, w) => sum + w, 0) - gap * (group.length - 1)) / 2;
            group.forEach((i, k) => { rects[i] = Qt.rect(x, y, widths[k], h); x += widths[k] + gap; });
            y += h + gap;
        });
        return rects;
    }

    // Returns the desk id under a window-space point, -1 for the new desk chip, or 0.
    function deskAt(point) {
        for (let i = 0; i < deskList.count; ++i) {
            const card = deskList.itemAtIndex(i);
            if (!card) continue;
            const local = card.mapFromItem(null, point.x, point.y);
            if (card.contains(local)) return card.deskId;
        }
        for (const chip of deskStrip.children) {
            if (chip.deskId !== undefined && chip.visible && chip.contains(chip.mapFromItem(null, point.x, point.y)))
                return chip.deskId;
        }
        return 0;
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.close()
        // Arrows scroll between desks; Enter switches to the one in the middle.
        Keys.onLeftPressed: deskList.decrementCurrentIndex()
        Keys.onRightPressed: deskList.incrementCurrentIndex()
        Keys.onReturnPressed: if (root.desks[deskList.currentIndex]) root.switchTo(root.desks[deskList.currentIndex].id)
        Keys.onEnterPressed: if (root.desks[deskList.currentIndex]) root.switchTo(root.desks[deskList.currentIndex].id)

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.5)
            opacity: content.opacity
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }

        Item {
            id: content
            anchors.fill: parent
            transformOrigin: Item.Center
            readonly property real cardWidth: Math.min(root.width * 0.6, (root.height - Units.dp(280)) * root.width / root.height)
            readonly property real cardHeight: cardWidth * root.height / root.width

            // Desk bar: every desk is reachable here, so windows can be dropped on
            // desks that are scrolled out of view.
            Row {
                id: deskStrip
                anchors.horizontalCenter: parent.horizontalCenter
                y: Units.topBarHeight + Units.dp(24)
                spacing: Units.dp(8)
                Repeater {
                    model: root.desks
                    delegate: UI.Button {
                        required property var modelData
                        readonly property int deskId: modelData.id
                        readonly property bool current: root.monitor?.activeWorkspace?.id === deskId
                        readonly property bool dropTarget: root.dragged !== null && root.dragged.workspace?.id !== deskId
                            && root.deskAt(ghost.pointer) === deskId
                        variant: current ? "filled" : "tonal"
                        symbol: "desktop_windows"
                        text: root.deskName(modelData)
                        backgroundColor: dropTarget ? UI.Theme.tertiaryContainer : containerToken
                        textColor: dropTarget ? UI.Theme.onTertiaryContainer : contentToken
                        Accessible.name: "Switch to " + text
                        onClicked: root.switchTo(deskId)
                    }
                }
                UI.Button {
                    readonly property int deskId: -1
                    readonly property bool dropTarget: root.dragged !== null && root.deskAt(ghost.pointer) === -1
                    variant: "outlined"
                    symbol: "add"
                    text: "New desk"
                    backgroundColor: dropTarget ? UI.Theme.tertiaryContainer : containerToken
                    textColor: dropTarget ? UI.Theme.onTertiaryContainer : contentToken
                    onClicked: root.newDesk()
                }
            }

            ListView {
                id: deskList
                objectName: "deskList"
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
                    verticalCenterOffset: Units.dp(36) }
                height: content.cardHeight
                orientation: ListView.Horizontal
                spacing: Units.dp(24)
                // The current desk stays centred; flicking snaps between desks.
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (width - content.cardWidth) / 2
                preferredHighlightEnd: preferredHighlightBegin + content.cardWidth
                // The view keeps this invisible highlight centred, so springing it to the
                // current desk scrolls the desks; flicks move it directly.
                highlightFollowsCurrentItem: false
                highlight: Item {
                    width: content.cardWidth
                    height: content.cardHeight
                    x: deskList.currentItem ? deskList.currentItem.x : 0
                    Behavior on x {
                        enabled: !Motion.reducedMotion && !root.jumping && !deskList.dragging && !deskList.flicking
                        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
                    }
                }
                interactive: root.dragged === null
                onModelChanged: if (root.shown) Qt.callLater(root.centerActiveDesk)
                boundsBehavior: Flickable.StopAtBounds
                model: root.desks
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property int deskId: modelData.id
                    readonly property bool current: root.monitor?.activeWorkspace?.id === deskId
                    readonly property bool dropTarget: root.dragged !== null && root.dragged.workspace?.id !== deskId
                        && dropProbe.over
                    readonly property var windows: modelData.toplevels.values
                    readonly property var rects: root.arrange(windows, windowArea.width, windowArea.height,
                        Units.dp(16), Units.dp(32))
                    width: content.cardWidth
                    height: content.cardHeight
                    radius: Units.md.sys.shape.corner.extraLarge
                    color: Qt.rgba(UI.Theme.surfaceContainer.r, UI.Theme.surfaceContainer.g, UI.Theme.surfaceContainer.b, 0.92)
                    border.width: current || dropTarget ? Units.dp(2) : 0
                    border.color: dropTarget ? UI.Theme.tertiary : UI.Theme.primary

                    QtObject {
                        id: dropProbe
                        readonly property bool over: root.dragged !== null && root.deskAt(ghost.pointer) === card.deskId
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.switchTo(card.deskId)
                    }
                    UI.Button {
                        id: deskChip
                        x: Units.dp(16); y: Units.dp(12)
                        variant: card.current ? "filled" : "tonal"
                        size: UI.Button.ExtraSmall
                        symbol: "desktop_windows"
                        text: root.deskName(card.modelData)
                        Accessible.name: "Switch to " + text
                        onClicked: root.switchTo(card.deskId)
                    }
                    UI.TypeText {
                        anchors.centerIn: windowArea
                        visible: card.windows.length === 0
                        text: "No windows"
                        color: UI.Theme.onSurfaceVariant
                        typescale: Typography.body.large
                    }
                    Item {
                        id: windowArea
                        anchors { fill: parent; topMargin: deskChip.y + deskChip.height + Units.dp(8)
                            leftMargin: Units.dp(24); rightMargin: Units.dp(24); bottomMargin: Units.dp(24) }
                        Repeater {
                            model: card.windows
                            delegate: WindowTile {
                                required property var modelData
                                required property int index
                                toplevel: modelData
                                readonly property rect slot: card.rects[index] ?? Qt.rect(0, 0, 0, 0)
                                x: slot.x; y: slot.y; width: slot.width; height: slot.height
                                live: root.shown
                                opacity: root.dragged === modelData ? 0.35 : 1
                            }
                        }
                    }
                }
            }
        }

        // Drag proxy, drawn above every card so it can travel between desks.
        WindowTile {
            id: ghost
            property point pointer: Qt.point(-1, -1)
            property point grab: Qt.point(0, 0)
            visible: root.dragged !== null
            toplevel: root.dragged
            live: visible
            closable: false
            x: pointer.x - grab.x
            y: pointer.y - grab.y
            opacity: 0.9
        }
    }

    component WindowTile: Item {
        id: tile
        property var toplevel: null
        property bool live: false
        property bool closable: true
        readonly property var entry: DesktopEntries.heuristicLookup(toplevel?.wayland?.appId ?? toplevel?.lastIpcObject?.class ?? "")
        readonly property real headerHeight: Units.dp(32)
        Accessible.role: Accessible.Button
        Accessible.name: toplevel?.title ?? ""

        Rectangle {
            id: header
            width: parent.width
            height: tile.headerHeight
            topLeftRadius: Units.md.sys.shape.corner.medium
            topRightRadius: Units.md.sys.shape.corner.medium
            color: tile.toplevel?.activated ? UI.Theme.primaryContainer : UI.Theme.surfaceContainerHighest
            Image {
                id: appIcon
                x: Units.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                width: source.toString().length ? Units.dp(18) : 0; height: Units.dp(18)
                sourceSize: Qt.size(width * 2, height * 2)
                source: Quickshell.iconPath(tile.entry?.icon ?? "", true)
            }
            UI.TypeText {
                anchors { left: appIcon.right; leftMargin: Units.dp(8); right: closeButton.left; rightMargin: Units.dp(4)
                    verticalCenter: parent.verticalCenter }
                text: tile.toplevel?.title || tile.entry?.name || ""
                elide: Text.ElideRight
                color: tile.toplevel?.activated ? UI.Theme.onPrimaryContainer : UI.Theme.onSurface
                typescale: Typography.label.medium
            }
            Rectangle {
                id: closeButton
                readonly property bool hovered: pointer.containsMouse
                    && contains(mapFromItem(pointer, pointer.mouseX, pointer.mouseY))
                visible: tile.closable && pointer.containsMouse
                anchors { right: parent.right; rightMargin: Units.dp(4); verticalCenter: parent.verticalCenter }
                width: Units.dp(24); height: width; radius: width / 2
                color: hovered ? Qt.rgba(UI.Theme.onSurface.r, UI.Theme.onSurface.g, UI.Theme.onSurface.b, 0.12) : "transparent"
                UI.MaterialIcon {
                    anchors.centerIn: parent
                    icon: "close"
                    iconSize: Units.dp(18)
                    color: UI.Theme.onSurfaceVariant
                }
            }
        }
        Rectangle {
            id: frame
            anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
            bottomLeftRadius: Units.md.sys.shape.corner.medium
            bottomRightRadius: Units.md.sys.shape.corner.medium
            color: UI.Theme.surfaceContainerLowest
            clip: true
            ScreencopyView {
                anchors.fill: parent
                readonly property bool capturing: tile.live && !root.releasing.includes(tile.toplevel)
                captureSource: capturing ? (tile.toplevel?.wayland ?? null) : null
                live: capturing
            }
        }
        MouseArea {
            id: pointer
            anchors.fill: parent
            enabled: tile.closable
            hoverEnabled: true
            preventStealing: true // keep the list from flicking while a window is dragged
            cursorShape: root.dragged === tile.toplevel ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            property point pressPoint
            onPressed: mouse => pressPoint = Qt.point(mouse.x, mouse.y)
            onPositionChanged: mouse => {
                if (!pressed) return;
                const point = mapToItem(null, mouse.x, mouse.y);
                if (root.dragged !== tile.toplevel && Math.hypot(mouse.x - pressPoint.x, mouse.y - pressPoint.y) > Units.dp(8)) {
                    // A small proxy keeps the desk chips it is dropped on visible.
                    const factor = Math.min(1, Units.dp(220) / tile.width);
                    ghost.width = tile.width * factor;
                    ghost.height = tile.height * factor;
                    ghost.grab = Qt.point(pressPoint.x * factor, pressPoint.y * factor);
                    root.dragged = tile.toplevel;
                }
                if (root.dragged === tile.toplevel) ghost.pointer = point;
            }
            onReleased: mouse => {
                if (root.dragged !== tile.toplevel) return;
                const target = root.deskAt(mapToItem(null, mouse.x, mouse.y));
                if (target === -1) root.moveWindow(tile.toplevel, root.nextDeskId);
                else if (target > 0) root.moveWindow(tile.toplevel, target);
                root.dragged = null;
                ghost.pointer = Qt.point(-1, -1);
            }
            onCanceled: root.dragged = null
            onClicked: mouse => {
                if (closeButton.visible && closeButton.hovered)
                    root.closeWindow(tile.toplevel);
                else root.focusWindow(tile.toplevel);
            }
        }
    }

    // Opening scales on the spatial spring and fades on the effects curve; closing
    // fades on the fast effects curve, which settles instead of dropping out.
    readonly property var enterFade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var exitFade: Motion.fallback("fast", "effects", Motion.scheme)
    ParallelAnimation {
        id: enterMotion
        SpringAnimation { target: content; property: "scale"; to: 1; spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.001 }
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: root.enterFade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.enterFade.curve }
    }
    ParallelAnimation {
        id: exitMotion
        NumberAnimation { target: content; property: "scale"; to: 0.96; duration: root.exitFade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.exitFade.curve }
        NumberAnimation { target: content; property: "opacity"; to: 0; duration: root.exitFade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.exitFade.curve }
        onFinished: root.visible = false
    }
}
