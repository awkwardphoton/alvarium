import QtQuick
import Quickshell
import Quickshell.Io

// Talks to scripts/alvarium-install: `check` for what is on this computer, and
// `run` to carry out a plan, whose JSON lines fill `tasks` and `log`.
Scope {
    id: root
    // ALVARIUM_INSTALLER_DRY_RUN=1 changes nothing; ALVARIUM_INSTALLER_PREFIX=DIR
    // writes your files under DIR and never touches the system.
    readonly property bool dryRun: Quickshell.env("ALVARIUM_INSTALLER_DRY_RUN") === "1"
    readonly property string prefix: Quickshell.env("ALVARIUM_INSTALLER_PREFIX") || ""
    // Overridable so tests can stand in for the real backend.
    // alvarium-install, or alvarium-install-system on the Alvarium install ISO.
    property string script: "alvarium-install"
    property var command: [Quickshell.env("ALVARIUM_INSTALLER_BACKEND") || decodeURIComponent(Qt.resolvedUrl("../../scripts/" + script).toString().replace(/^file:\/\//, ""))]
    readonly property var flags: (dryRun ? ["--dry-run"] : []).concat(prefix ? ["--prefix", prefix] : [])
    // The system installer's plan holds a password, so it goes in on stdin
    // rather than on the command line.
    property bool planOnStdin: false

    property var report: null
    property string checkError: ""
    readonly property bool checking: checker.running
    // [{id, title, root, state}] where state is pending, running, done or failed.
    property var tasks: []
    property var logLines: []
    property bool running: runner.running
    property bool finished: false
    property bool succeeded: false
    property string message: ""
    property string failedTask: ""
    readonly property int doneCount: tasks.filter(task => task.state === "done").length
    readonly property var lastPlan: runner.plan

    function refresh() {
        checkError = "";
        checker.running = true;
    }
    function run(plan) {
        if (runner.running) return;
        start(plan, []);
    }
    // Runs the same plan again, skipping what already finished.
    function retry() {
        if (runner.running || !runner.plan) return;
        start(runner.plan, tasks.filter(task => task.state === "done").map(task => task.id));
    }
    // Clears the last run, so nothing stale shows while a new one starts.
    function reset() {
        if (runner.running) return;
        finished = false;
        succeeded = false;
        message = "";
        failedTask = "";
        tasks = [];
        logLines = [];
    }
    function start(plan, skip) {
        finished = false;
        succeeded = false;
        message = "";
        failedTask = "";
        if (!skip.length) { tasks = []; logLines = []; }
        runner.plan = plan;
        runner.pendingInput = planOnStdin ? JSON.stringify(plan) + "\n" : "";
        runner.stdinEnabled = planOnStdin;
        runner.command = command.concat(["run", "--plan", planOnStdin ? "-" : JSON.stringify(plan)], flags,
            skip.length ? ["--skip", skip.join(",")] : []);
        runner.running = true;
    }
    function setState(id, state) {
        tasks = tasks.map(task => task.id === id ? Object.assign({}, task, {state: state}) : task);
        if (state === "failed") failedTask = id;
    }
    function addLog(id, text) {
        // Keep the last few hundred lines; the full log is in the terminal.
        logLines = logLines.concat([{id: id, text: text}]).slice(-400);
    }
    function receive(line) {
        let event;
        try { event = JSON.parse(line); } catch (error) { addLog("", line); return; }
        if (event.type === "plan") {
            const previous = {};
            for (const task of tasks) previous[task.id] = task.state;
            tasks = event.tasks.map(task => Object.assign({}, task, {state: previous[task.id] === "done" ? "done" : "pending"}));
        } else if (event.type === "task") {
            setState(event.id, event.state);
        } else if (event.type === "log") {
            addLog(event.id, event.text);
        } else if (event.type === "finished") {
            succeeded = event.ok;
            message = event.message || "";
        }
    }

    Process {
        id: checker
        command: root.command.concat(["check"], root.prefix ? ["--prefix", root.prefix] : [])
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.report = JSON.parse(text); }
                catch (error) { root.checkError = "Could not check this computer: " + (text.trim() || error); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("alvarium-install check:", text.trim()) }
    }
    Process {
        id: runner
        property var plan: null
        property string pendingInput: ""
        onStarted: {
            if (!pendingInput) return;
            write(pendingInput);
            pendingInput = "";
            // Closes stdin, so the backend knows the plan is complete.
            stdinEnabled = false;
        }
        stdout: SplitParser { onRead: line => root.receive(line) }
        stderr: SplitParser { onRead: line => { console.warn("alvarium-install:", line); root.addLog("", line); } }
        onExited: code => {
            if (code !== 0 && root.succeeded) root.succeeded = false;
            if (code !== 0 && !root.message) root.message = "The installer stopped unexpectedly (exit " + code + ").";
            // A failure before any task started belongs to the first one left.
            if (!root.succeeded && !root.failedTask) {
                const next = root.tasks.find(task => task.state !== "done");
                if (next) root.setState(next.id, "failed");
            }
            root.finished = true;
        }
    }
    Component.onCompleted: refresh()
}
