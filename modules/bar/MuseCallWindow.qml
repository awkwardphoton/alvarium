pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import "../.."

// A call with your Muse in its own floating window: the phone-shaped call
// screen (MuseCallCard, about 9:18) over the desktop, on the monitor that
// was focused when the call started. Drag it anywhere; where it was left is
// kept in ~/.local/state/alvarium/muse-call-window.json. Minimise swaps it for
// the call bar (MuseCallBar). Only the card takes input.
PanelWindow {
    id: root
    property string monitorName: ""
    readonly property bool shown: MuseCall.shown && !MuseCall.minimised
    readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
        + "/alvarium/muse-call-window.json"
    // Where the card sits, as a fraction of the free space.
    property real placeX: 1
    property real placeY: 0.5
    readonly property real margin: Units.dp(24)

    visible: shown || card.opacity > 0
    screen: Quickshell.screens.find(entry => entry.name === monitorName) ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-muse-call"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: card }

    onShownChanged: if (shown && !card.dragging) monitorName = Hyprland.focusedMonitor?.name ?? monitorName
    Component.onCompleted: monitorName = Hyprland.focusedMonitor?.name ?? ""

    FileView {
        id: placeFile
        path: root.statePath
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                if (typeof saved.x === "number") root.placeX = Math.max(0, Math.min(1, saved.x));
                if (typeof saved.y === "number") root.placeY = Math.max(0, Math.min(1, saved.y));
            } catch (error) {}
        }
    }
    function savePlace() {
        const freeX = Math.max(1, width - card.width - margin * 2);
        const freeY = Math.max(1, height - Units.topBarHeight - card.height - margin * 2);
        placeX = Math.max(0, Math.min(1, (card.x - margin) / freeX));
        placeY = Math.max(0, Math.min(1, (card.y - Units.topBarHeight - margin) / freeY));
        Quickshell.execDetached(["mkdir", "-p", statePath.replace(/\/[^/]*$/, "")]);
        placeFile.setText(JSON.stringify({x: placeX, y: placeY}));
    }

    SurfaceElevation {
        x: card.x; y: card.y
        width: card.width; height: card.height
        scale: card.scale
        opacity: card.opacity
        radius: Units.dp(32)
        level: ElevationStyle.floatingSurfaceLevel
    }
    MuseCallCard {
        id: card
        objectName: "museCallWindowCard"
        // About a desktop widget's width: 300 x 600 on a 1080p screen.
        height: Math.min((root.height - Units.topBarHeight - root.margin * 2), Math.max(Units.dp(480), root.height * 0.56), Units.dp(600))
        width: height * 0.5
        dragTarget: card
        minX: root.margin
        maxX: root.width - width - root.margin
        minY: Units.topBarHeight + root.margin
        maxY: root.height - height - root.margin
        onDropped: root.savePlace()
        transformOrigin: Item.Center
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        // Sits at the saved place; while dragged it follows the pointer.
        Binding on x {
            when: !card.dragging
            restoreMode: Binding.RestoreNone
            value: root.margin + root.placeX * Math.max(0, root.width - card.width - root.margin * 2)
        }
        Binding on y {
            when: !card.dragging
            restoreMode: Binding.RestoreNone
            value: Units.topBarHeight + root.margin + root.placeY * Math.max(0, root.height - Units.topBarHeight - card.height - root.margin * 2)
        }
    }
}
