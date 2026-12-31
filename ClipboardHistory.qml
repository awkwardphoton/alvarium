pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The clipboard history kept by scripts/clipboard-history: text and images
// copied recently, pinned ones first. The shell sets watching, which stores
// each new copy; every process sees the same list.
Scope {
    id: root
    property bool watching: false
    property var entries: []
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("scripts/clipboard-history").toString().replace(/^file:\/\//, ""))
    // Tests point this somewhere else.
    property string folder: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/alvarium/clipboard"

    function refresh() { lister.running = false; lister.running = true; }
    function run(args) { Quickshell.execDetached({command: [script].concat(args), environment: {ALVARIUM_CLIPBOARD: folder}}); }
    function copy(id) { run(["copy", id]); }
    function pin(id, pinned) { run([pinned ? "pin" : "unpin", id]); }
    function remove(id) { run(["delete", id]); }
    function clear() { run(["clear"]); }

    Process {
        running: root.watching
        command: [root.script, "watch"]
        environment: ({ALVARIUM_CLIPBOARD: root.folder})
    }
    Process {
        id: lister
        command: [root.script, "list"]
        environment: ({ALVARIUM_CLIPBOARD: root.folder})
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.entries = JSON.parse(text); } catch (error) {}
            }
        }
    }
    // Any change to the history, from any process, reloads the list.
    FileView {
        path: root.folder + "/index.json"
        watchChanges: true
        printErrors: false
        onFileChanged: root.refresh()
        onLoaded: root.refresh()
    }
}
