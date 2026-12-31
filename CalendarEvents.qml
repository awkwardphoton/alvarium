pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The coming events from the .ics files in ~/.local/share/alvarium/calendar, via
// scripts/calendar-events. Google calendars (secret iCal addresses kept by
// scripts/calendar-secret) are downloaded into that folder first by
// scripts/calendar-sync: on each timer tick when the last try is older than
// syncInterval, and straight away from sync().
Scope {
    id: root
    property string folder: ""
    property int refreshInterval: 5 * 60 * 1000
    property int syncInterval: 15 * 60 * 1000
    property var result: ({ok: false, events: []})
    readonly property var events: result.events ?? []
    readonly property var next: events.length ? events[0] : null
    readonly property string scriptPath: script("calendar-events")
    readonly property string calendarFolder: result.folder ?? ""
    // {feeds, ok, error, synced}: how many Google calendars are set up and how the last download went.
    readonly property var google: result.google ?? ({feeds: 0, ok: true, error: "", synced: 0})
    readonly property bool syncing: worker.running && worker.forced
    property string secretBackend: ""

    function script(name) {
        return decodeURIComponent(Qt.resolvedUrl("scripts/" + name).toString().replace(/^file:\/\//, ""));
    }
    function refresh() { run(false); }
    // Downloads the Google calendars now, whatever the last try.
    function sync() { run(true); }
    function run(force) {
        if (worker.running) { pendingRefresh = true; pendingForce = pendingForce || force; return; }
        worker.forced = force;
        worker.command = ["python3", scriptPath].concat(folder ? ["--folder", folder] : [])
            .concat(["--sync-max-age", force ? "0" : String(Math.round(syncInterval / 1000))]);
        worker.running = true;
    }
    // Keeps the pasted secret addresses (one per line) and downloads them. The text goes to the
    // helper on stdin, never in argv.
    function setGoogleFeeds(text) {
        const feeds = String(text).split(/\s+/).filter(line => /^(https|webcal):\/\//i.test(line));
        if (!feeds.length) return false;
        store.pending = feeds.join("\n");
        store.stdinEnabled = true;
        store.running = true;
        return true;
    }
    function clearGoogleFeeds() { clear.running = true; }

    property bool pendingRefresh: false
    property bool pendingForce: false
    onFolderChanged: refresh()
    Component.onCompleted: { refresh(); backend.running = true; }
    Timer { interval: root.refreshInterval; running: true; repeat: true; onTriggered: root.refresh() }
    Process {
        id: worker
        property bool forced: false
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.result = JSON.parse(text); } catch (error) { console.warn("CalendarEvents:", error); }
            }
        }
        onExited: if (root.pendingRefresh) {
            const force = root.pendingForce;
            root.pendingRefresh = false;
            root.pendingForce = false;
            root.run(force);
        }
    }
    Process {
        id: store
        property string pending: ""
        command: ["bash", root.script("calendar-secret"), "store"]
        // Closing stdin after the write gives the helper its end of input.
        onStarted: { write(pending + "\n"); pending = ""; stdinEnabled = false; }
        onExited: root.sync()
    }
    Process {
        id: clear
        command: ["bash", root.script("calendar-secret"), "clear"]
        onExited: root.sync()
    }
    Process {
        id: backend
        command: ["bash", root.script("calendar-secret"), "backend"]
        stdout: StdioCollector { onStreamFinished: root.secretBackend = text.trim() }
    }
    IpcHandler {
        target: "calendar"
        function refresh(): void { root.refresh(); }
        function sync(): void { root.sync(); }
        function status(): string { return JSON.stringify(root.result); }
    }
}
