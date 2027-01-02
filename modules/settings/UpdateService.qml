import QtQuick
import Quickshell
import Quickshell.Io

// Settings › System update's data, through scripts/alvarium-update: what the
// base system (pacman, AUR) and Alvarium (GitHub releases) have waiting, and the
// progress of an update. Updates run in their own session and report through
// state files, so they carry on while the shell reloads.
Scope {
    id: root
    // Overridable so tests can run the helper against a throwaway checkout.
    property var helper: [decodeURIComponent(Qt.resolvedUrl("../../scripts/alvarium-update").toString().replace(/^file:\/\//, ""))]
    property string stateDirectory: Quickshell.env("ALVARIUM_UPDATE_STATE") || (Quickshell.env("HOME") + "/.local/state/alvarium")
    // How Settings opens a terminal, for AUR updates and the GitHub sign-in.
    property var terminal: ["kitty", "--hold"]

    property var system: null
    property var alvarium: null
    property bool checkingSystem: systemChecker.running
    property bool checkingAlvarium: alvariumChecker.running
    // The latest update of each kind, as its state file says ({} for none).
    property var systemUpdate: ({})
    property var alvariumUpdate: ({})
    readonly property bool systemRunning: systemUpdate.state === "running"
    readonly property bool alvariumRunning: alvariumUpdate.state === "running"
    property string startError: ""

    function checkSystem() { if (!systemChecker.running) systemChecker.running = true; }
    function checkAlvarium() { if (!alvariumChecker.running) alvariumChecker.running = true; }
    function check() { checkSystem(); checkAlvarium(); }
    function updateSystem() { start(["system"]); }
    function updateAlvarium(tag) { start(["alvarium", tag]); }
    function updateAur() {
        const helperName = system?.aurHelper;
        if (helperName) Quickshell.execDetached(terminal.concat([helperName, "-Sua"]));
    }
    function signIn() { Quickshell.execDetached(terminal.concat(["gh", "auth", "login", "--hostname", "github.com", "--git-protocol", "https", "--web"])); }
    function start(arguments_) {
        if (starter.running) return;
        startError = "";
        starter.output = "";
        starter.command = helper.concat(["start"]).concat(arguments_);
        starter.running = true;
    }
    function readState() { systemFile.reload(); alvariumFile.reload(); }
    function parse(text) { try { return JSON.parse(text) || {}; } catch (error) { return {}; } }

    Process {
        id: systemChecker
        command: root.helper.concat(["system-status"])
        stdout: StdioCollector { onStreamFinished: root.system = root.parse(text) }
    }
    Process {
        id: alvariumChecker
        command: root.helper.concat(["alvarium-status"])
        stdout: StdioCollector { onStreamFinished: root.alvarium = root.parse(text) }
    }
    Process {
        id: starter
        property string output: ""
        stderr: SplitParser { onRead: line => starter.output += line + "\n" }
        onExited: code => {
            if (code !== 0) root.startError = starter.output.trim() || "The update couldn't start.";
            root.readState();
        }
    }
    FileView {
        id: systemFile
        path: root.stateDirectory + "/update-system.json"
        printErrors: false
        onLoaded: root.systemUpdate = root.parse(text())
        onLoadFailed: root.systemUpdate = ({})
    }
    FileView {
        id: alvariumFile
        path: root.stateDirectory + "/update-alvarium.json"
        printErrors: false
        onLoaded: root.alvariumUpdate = root.parse(text())
        onLoadFailed: root.alvariumUpdate = ({})
    }
    // While an update runs, follow its state file; check again once it ends.
    Timer {
        interval: 500
        repeat: true
        running: root.systemRunning || root.alvariumRunning || starter.running
        onTriggered: root.readState()
    }
    // Once an update finishes (even one too quick to be seen running), check
    // again; one that finished before Settings looked doesn't count.
    property var seenFinish: ({})
    function finishedSince(kind, update) {
        // With the pid, as two quick updates can finish within the same second.
        const finished = update.state !== "running" && update.finishedAt ? update.finishedAt + ":" + update.pid : "";
        const before = seenFinish[kind];
        seenFinish[kind] = finished;
        return before !== undefined && finished !== "" && finished !== before;
    }
    onSystemUpdateChanged: if (finishedSince("system", systemUpdate)) checkSystem()
    onAlvariumUpdateChanged: if (finishedSince("alvarium", alvariumUpdate)) checkAlvarium()
}
