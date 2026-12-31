pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: root
    property var previews: ({})
    property var layouts: ({})
    property bool switching: false
    property bool paused: false
    property bool locked: false
    function source(screenName, workspaceId) {
        const item = previews[screenName + ":" + workspaceId];
        return item ? "file://" + item.path + "?v=" + item.version : "";
    }
    function layout(screenName, workspaceId) {
        return layouts[screenName + ":" + workspaceId] || [];
    }
    function capture() {
        if (locked || paused || captureDelay.running || worker.running) return;
        worker.running = true;
    }
    Component.onCompleted: captureDelay.restart()
    Timer {
        id: captureDelay
        interval: Motion.durationExtraLong4
        onTriggered: root.capture()
    }
    Timer {
        interval: 3000
        running: !root.locked
        repeat: true
        onTriggered: root.capture()
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["workspace", "workspacev2", "activespecial", "activespecialv2", "focusedmon"].includes(event.name)) {
                root.switching = true;
                root.paused = false;
                captureDelay.restart();
            }
        }
    }
    Connections {
        target: ToolTipStyle
        function onHoveredTooltipChanged() {
            if (ToolTipStyle.hoveredTooltip) { root.paused = true; resumeDelay.stop(); }
            else resumeDelay.restart();
        }
    }
    Timer {
        id: resumeDelay
        interval: ToolTipStyle.dismissDelay + Motion.durationShort2 + 100
        onTriggered: { root.paused = false; root.capture(); }
    }
    Process {
        id: worker
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("scripts/workspace-previews").toString().replace(/^file:\/\//, ""))]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.previews = data.previews;
                    root.layouts = data.layouts;
                }
                catch (_) { /* Keep the last valid snapshots if capture is unavailable. */ }
            }
        }
        onExited: root.switching = false
    }
}
