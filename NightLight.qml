pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property bool enabled: false
    property real strength: 50
    property bool available: false
    property string error: "Checking Night Light…"
    readonly property int temperature: Math.round(6500 - Math.max(0, Math.min(100, strength)) * 40)
    readonly property string helper: decodeURIComponent(Qt.resolvedUrl("scripts/night-light").toString().replace(/^file:\/\//, ""))
    onEnabledChanged: applyDelay.restart()
    onStrengthChanged: if (enabled) applyDelay.restart()
    Component.onCompleted: refresh()
    function refresh() {
        if (backend.running) return;
        backend.command = ["python3", helper, "status"];
        backend.running = true;
    }
    Timer { interval: 5000; repeat: true; running: !root.available; onTriggered: root.refresh() }
    Timer {
        id: applyDelay
        interval: 100
        onTriggered: {
            if (backend.running) { restart(); return; }
            backend.command = ["python3", root.helper, root.enabled ? "set" : "off", String(root.temperature)];
            backend.running = true;
        }
    }
    Process {
        id: backend
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    root.available = result.available;
                    root.error = result.error || "";
                } catch (_) { root.error = "Could not control Night Light."; }
            }
        }
    }
}
