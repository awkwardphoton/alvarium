pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "LiveNotifications.js" as Live

// Live notifications: things in progress that are worth glancing at, such as a
// system update. Each has a chip in the top bar and a card at the top of the
// notification shade until it ends, when it becomes an ordinary notification.
// Anything can feed them over the `live` IPC target; see docs/LIVE-NOTIFICATIONS.md.
// Singleton rather than Scope, or PersistentProperties would forget on reload.
Singleton {
    id: root
    // Only shell.qml shows live notifications; standalone apps load this idle.
    property bool enabled: false
    // How long the chip says how it went.
    property int endedDuration: 4000
    // Posts the ordinary notification that follows; tests replace it.
    property var notify: (record, title, body) => Quickshell.execDetached(["notify-send", "--app-name=" + record.app,
        "--urgency=" + (record.state === "failed" ? "critical" : "normal"), "--", title, body])

    PersistentProperties {
        id: saved
        reloadableId: "alvariumLiveNotifications"
        property string recordsJson: "{}"
        // A reload drops the timers that take ended ones away.
        onLoaded: root.sweepEnded()
    }
    readonly property var records: JSON.parse(saved.recordsJson)
    // Newest first. Chips also show one that just ended; cards don't, as the
    // ordinary notification has taken over.
    readonly property var chipIds: ids(record => !record.dismissed)
    readonly property var cardIds: ids(record => !record.dismissed && record.state === "live")
    function ids(wanted) {
        return Object.values(records).filter(wanted).sort((a, b) => b.startedAt - a.startedAt).map(record => record.id);
    }
    function save(next) { saved.recordsJson = JSON.stringify(next); }
    function put(record) { const next = Object.assign({}, records); next[record.id] = record; save(next); }

    // Seconds since each was last heard from. Counted rather than read off the
    // clock, so waking from sleep doesn't time everything out.
    property var quiet: ({})

    // Each returns "ok", "dismissed" (kept, but the user put it away) or "error: …".
    function post(id, json) {
        const read = Live.parse(json);
        return read.error ? "error: " + read.error : apply(id, read.data);
    }
    function apply(id, data) {
        const made = Live.record(id, data, Date.now());
        if (made.error) return "error: " + made.error;
        const previous = records[id]?.state === "live" ? records[id] : null;
        const record = Object.assign(made.record, {source: data},
            previous ? {startedAt: previous.startedAt, dismissed: previous.dismissed} : {});
        quiet[id] = 0;
        put(record);
        return record.dismissed ? "dismissed" : "ok";
    }
    function update(id, json) {
        if (records[id]?.state !== "live") return "error: no live notification " + id;
        const read = Live.parse(json);
        return read.error ? "error: " + read.error : apply(id, Object.assign({}, records[id].source, read.data));
    }
    function end(id, json) {
        const read = Live.parse(json);
        if (read.error) return "error: " + read.error;
        const previous = records[id]?.state === "live" ? records[id] : null;
        const made = Live.record(id, Object.assign({}, previous?.source, read.data), Date.now());
        if (made.error) return "error: " + made.error;
        const record = Object.assign(made.record, {state: read.data.failed ? "failed" : "done"});
        if (previous && !previous.dismissed) {
            put(Object.assign(record, {startedAt: previous.startedAt, endedAt: Date.now()}));
            sweeper.restart();
        } else if (previous) remove(id);
        if (read.data.notify !== false) notify(record, record.title, record.text);
        return "ok";
    }
    function remove(id) {
        const next = Object.assign({}, records);
        delete next[id];
        delete quiet[id];
        save(next);
        return "ok";
    }
    // Put away by the user: later posts to it stay hidden until it ends.
    function dismiss(id) { if (records[id]) put(Object.assign({}, records[id], {dismissed: true})); }
    function run(command) {
        if (!command.length) return;
        PanelEffects.closeRequested();
        Quickshell.execDetached(command);
    }

    function sweepEnded() {
        const next = {};
        let waiting = false;
        for (const record of Object.values(records)) {
            const left = record.state === "live" ? 1 : record.endedAt + endedDuration - Date.now();
            if (left > 0 && left <= endedDuration) next[record.id] = record;
            waiting = waiting || (record.state !== "live" && left > 0);
        }
        if (Object.keys(next).length !== Object.keys(records).length) save(next);
        if (waiting) sweeper.restart();
    }
    Timer { id: sweeper; interval: root.endedDuration + 50; onTriggered: root.sweepEnded() }
    Timer {
        interval: 5000
        repeat: true
        running: root.enabled && Object.values(root.records).some(record => record.state === "live" && record.timeout > 0)
        onTriggered: root.tick(interval / 1000)
    }
    function tick(seconds) {
        for (const record of Object.values(records)) {
            if (record.state !== "live" || record.timeout <= 0) continue;
            quiet[record.id] = (quiet[record.id] ?? 0) + seconds;
            if (quiet[record.id] >= record.timeout) remove(record.id);
        }
    }

    IpcHandler {
        target: "live"
        enabled: root.enabled
        function post(id: string, json: string): string { return root.post(id, json); }
        function update(id: string, json: string): string { return root.update(id, json); }
        function end(id: string, json: string): string { return root.end(id, json); }
        function remove(id: string): string { return root.remove(id); }
        function list(): string { return JSON.stringify(Object.values(root.records).map(record => Object.assign({}, record, {source: undefined}))); }
    }
}
