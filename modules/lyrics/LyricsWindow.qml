pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../bar"
import "../../components" as UI

// The floating lyrics viewer: `lyrics toggle` IPC or the lyrics button on the
// now-playing card. A transparent full-screen layer above windows; only the
// card takes input, so it can be dragged anywhere. Where it was left is kept
// in ~/.local/state/alvarium/lyrics-viewer.json.
PanelWindow {
    id: root
    property string monitorName: ""
    readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
        + "/alvarium/lyrics-viewer.json"
    // Card position as a fraction of the free space, so it survives other screen sizes.
    property real placeX: 1
    property real placeY: 0.82
    property bool placeLoaded: false

    visible: Lyrics.viewerOpen || card.visible
    screen: Quickshell.screens.find(entry => entry.name === monitorName) ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-lyrics"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: card }

    Connections {
        target: Lyrics
        function onViewerOpenChanged() {
            if (Lyrics.viewerOpen) root.monitorName = Hyprland.focusedMonitor?.name ?? root.monitorName;
        }
    }
    Component.onCompleted: if (Lyrics.viewerOpen) monitorName = Hyprland.focusedMonitor?.name ?? ""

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
            root.placeLoaded = true;
        }
        onLoadFailed: root.placeLoaded = true
    }
    function savePlace() {
        const freeX = Math.max(1, width - card.width - margin * 2);
        const freeY = Math.max(1, height - card.height - margin * 2);
        placeX = Math.max(0, Math.min(1, (card.x - margin) / freeX));
        placeY = Math.max(0, Math.min(1, (card.y - margin) / freeY));
        Quickshell.execDetached(["mkdir", "-p", statePath.replace(/\/[^/]*$/, "")]);
        placeFile.setText(JSON.stringify({x: placeX, y: placeY}));
    }
    readonly property real margin: Units.dp(24)

    SurfaceElevation {
        x: card.x; y: card.y
        width: card.width; height: card.height
        scale: card.scale
        opacity: card.opacity
        visible: card.visible
        radius: card.radius
        level: ElevationStyle.floatingSurfaceLevel
    }

    LyricsCard {
        id: card
        minX: root.margin
        maxX: root.width - width - root.margin
        minY: root.margin
        maxY: root.height - height - root.margin
        onDropped: root.savePlace()
        // Sits at the saved place; while dragged it follows the pointer.
        Binding on x {
            when: !card.dragging
            restoreMode: Binding.RestoreNone
            value: root.margin + root.placeX * Math.max(0, root.width - card.width - root.margin * 2)
        }
        Binding on y {
            when: !card.dragging
            restoreMode: Binding.RestoreNone
            value: root.margin + root.placeY * Math.max(0, root.height - card.height - root.margin * 2)
        }
    }
}
