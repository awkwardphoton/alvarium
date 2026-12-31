pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: root
    property var filledScreens: []
    function refresh() { refreshDelay.restart(); }
    Component.onCompleted: refresh()
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["workspace", "workspacev2", "focusedmon", "focusedmonv2", "openwindow", "closewindow",
                "movewindow", "movewindowv2", "changefloatingmode", "fullscreen", "configreloaded",
                "monitoradded", "monitorremoved", "activespecial", "activespecialv2"].includes(event.name)) root.refresh();
        }
    }
    // Geometry changes from dragging/resizing are not all emitted as IPC events.
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.refresh() }
    Timer {
        id: refreshDelay
        interval: 80
        onTriggered: {
            if (query.running) { restart(); return; }
            query.running = true;
        }
    }
    Process {
        id: query
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("scripts/top-bar-window-state").toString().replace(/^file:\/\//, ""))]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.filledScreens = JSON.parse(text); }
                catch (error) { console.warn("Top bar window state:", error); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Top bar window state:", text.trim()); }
    }
}
