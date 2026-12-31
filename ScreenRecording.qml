pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    property var state: ({phase: "idle", available: false, regionAvailable: false, audioAvailable: false, startedAt: 0, countdown: 0, path: "", error: ""})
    readonly property string controller: decodeURIComponent(Qt.resolvedUrl("scripts/screen-record").toString().replace(/^file:\/\//, ""))
    property string error: ""
    property string directory: Quickshell.env("HOME") + "/Videos/Recordings"
    property int frameRate: 30
    readonly property bool active: ["selecting", "countdown", "recording", "stopping"].includes(state.phase)
    readonly property bool recording: state.phase === "recording"
    readonly property bool busy: commandProcess.running
    readonly property string elapsed: {
        const seconds = state.startedAt ? Math.max(0, Math.floor((clock.now - state.startedAt) / 1000)) : 0;
        return Math.floor(seconds / 60).toString().padStart(2, "0") + ":" + (seconds % 60).toString().padStart(2, "0");
    }
    readonly property string label: state.phase === "selecting" ? "Select region"
        : state.phase === "countdown" ? "Starting · " + state.countdown
        : state.phase === "stopping" ? "Saving…" : elapsed
    function refresh() { if (!statusProcess.running) statusProcess.running = true; }
    function start(mode, output, audio, delay, microphone = false, geometry = "") {
        if (busy || active) return;
        error = "";
        const args = ["python3", root.controller, "start",
            "--mode", mode, "--output", output || "", "--directory", directory,
            "--delay", String(delay), "--fps", String(frameRate)];
        if (audio) args.push("--audio");
        if (microphone) args.push("--microphone");
        if (geometry) args.push("--geometry", geometry);
        commandProcess.exec(args);
    }
    function stop() {
        if (!busy) commandProcess.exec(["python3", root.controller, "stop"]);
    }
    Component.onCompleted: refresh()
    property QtObject clock: QtObject { property double now: Date.now() }
    property Timer polling: Timer {
        interval: root.active || root.busy ? 500 : 3000
        repeat: true
        running: true
        onTriggered: { root.clock.now = Date.now(); root.refresh(); }
    }
    property Process statusProcess: Process {
        command: ["python3", root.controller, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.state = JSON.parse(text); } catch (e) { console.warn("Recording status:", e); }
            }
        }
    }
    property Process commandProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    if (!result.ok) root.error = result.error;
                    else root.state = result;
                } catch (e) { root.error = "Could not contact the recording service."; }
                root.refresh();
            }
        }
    }
}
