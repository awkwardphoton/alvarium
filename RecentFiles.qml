pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Recently used files from recently-used.xbel, via scripts/recent-files.
// Refreshes whenever the bookmark file changes.
Scope {
    id: root
    property var files: []
    readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("scripts/recent-files").toString().replace(/^file:\/\//, ""))
    readonly property string bookmarks: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/recently-used.xbel"

    function refresh() {
        if (worker.running) { pendingRefresh = true; return; }
        worker.running = true;
    }
    property bool pendingRefresh: false
    Component.onCompleted: refresh()
    FileView {
        path: root.bookmarks
        watchChanges: true
        printErrors: false
        onFileChanged: settle.restart()
    }
    // Applications rewrite the file in bursts.
    Timer { id: settle; interval: 1000; onTriggered: root.refresh() }
    Process {
        id: worker
        command: ["python3", root.scriptPath, "--path", root.bookmarks]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.files = JSON.parse(text).files ?? []; } catch (error) { console.warn("RecentFiles:", error); }
            }
        }
        onExited: if (root.pendingRefresh) { root.pendingRefresh = false; root.refresh(); }
    }
}
