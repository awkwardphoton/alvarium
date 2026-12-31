import QtQuick
import Quickshell
import Quickshell.Io

// Receives picture-in-picture drag state from hypr/pip.lua and shows the
// dismiss zone on the screen the window is being dragged on.
Scope {
    id: root
    property string dragScreen: ""
    property bool overTarget: false
    // Global pointer position while a drag is active, so the target can lean
    // toward the window. Read from Hyprland's socket rather than spawning hyprctl.
    property point cursor: Qt.point(-100000, -100000)

    IpcHandler {
        target: "pip"
        function dragStarted(monitor: string): void { root.dragScreen = monitor; }
        function targetHovered(over: bool): void { root.overTarget = over; }
        function dragEnded(dismissed: bool): void { root.dragScreen = ""; root.overTarget = false; }
    }

    Socket {
        id: hyprland
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        onConnectionStateChanged: {
            if (!connected) return;
            write("cursorpos");
            flush();
        }
        parser: SplitParser {
            splitMarker: ""
            onRead: data => {
                const parts = data.split(",");
                if (parts.length === 2) root.cursor = Qt.point(Number(parts[0]), Number(parts[1]));
                hyprland.connected = false;
            }
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: root.dragScreen !== ""
        onTriggered: if (!hyprland.connected) hyprland.connected = true
        onRunningChanged: if (!running) root.cursor = Qt.point(-100000, -100000)
    }

    Variants {
        model: Quickshell.screens
        delegate: PipDismissZone {
            required property var modelData
            screen: modelData
            dragging: root.dragScreen === modelData.name
            overTarget: dragging && root.overTarget
            cursor: root.cursor
        }
    }
}
