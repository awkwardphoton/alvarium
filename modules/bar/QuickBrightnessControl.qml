import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

ColumnLayout {
    id: root
    property var state: ({available: false, value: 0, error: "Checking brightness…"})
    property int pendingValue: -1
    property real displayedValue: 0
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../../scripts/screen-brightness").toString().replace(/^file:\/\//, ""))
    function refresh() { if (!backend.running && pendingValue < 0 && !slider.pressed) { backend.command = [root.script, "status", "--bus", root.state.bus ?? ""]; backend.running = true; } }
    function applyPending() {
        if (backend.running || pendingValue < 0) return;
        backend.command = [root.script, "set", String(pendingValue), "--maximum", String(root.state.maximum ?? 100), "--bus", root.state.bus ?? ""];
        pendingValue = -1;
        backend.running = true;
    }
    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()
    Process {
        id: backend
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.state = JSON.parse(text);
                    if (!slider.pressed && root.pendingValue < 0 && root.state.available) root.displayedValue = root.state.value;
                } catch (error) { root.state = {available: false, value: 0, error: "Brightness control unavailable."}; }
            }
        }
        onExited: root.applyPending()
    }
    Timer { id: throttle; interval: 40; onTriggered: root.applyPending() }
    Timer { interval: 15000; repeat: true; running: root.visible; onTriggered: root.refresh() }
    spacing: Units.dp(5)

    RowLayout {
        spacing: Spacing.space125
        UI.Sliders {
                size: UI.Sliders.Medium
            id: slider
            insetIcon: "brightness_medium"
            insetIconOnActiveTrack: false // inactive
            Layout.fillWidth: true
            enabled: root.state.available
            from: 1
            to: 100
            value: root.displayedValue
            onMoved: {
                root.displayedValue = value;
                root.pendingValue = Math.round(value);
                if (!throttle.running) throttle.start();
            }
            onPressedChanged: if (!pressed) { throttle.stop(); root.applyPending(); }
            Accessible.name: "Screen brightness"
        }
        
    }
}
