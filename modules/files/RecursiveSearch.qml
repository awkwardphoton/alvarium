import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property string folder: ""
    property string query: ""
    property bool hidden: false
    property string sortBy: "name"
    property bool reverse: false
    property var entries: []
    property string error: ""
    property bool truncated: false
    property int skipped: 0
    property int generation: 0
    readonly property bool busy: debounce.running || worker.running
    readonly property alias model: matches
    function refresh() {
        generation++;
        entries = []; matches.clear(); error = ""; truncated = false; skipped = 0;
        worker.running = false;
        if (query.trim()) debounce.restart(); else debounce.stop();
    }
    onFolderChanged: refresh()
    onQueryChanged: refresh()
    onHiddenChanged: refresh()
    function applyEntries(values) {
        const key = entry => sortBy === "size" ? entry.fileSize : sortBy === "modified" ? new Date(entry.fileModified).getTime() : sortBy === "type" ? (entry.fileName.lastIndexOf(".") > 0 ? entry.fileName.slice(entry.fileName.lastIndexOf(".") + 1).toLowerCase() : "") : entry.fileName.toLowerCase();
        const descending = (sortBy === "size" || sortBy === "modified") ? !reverse : reverse;
        const sorted = values.slice().sort((a,b) => {
            if (a.fileIsDir !== b.fileIsDir) return a.fileIsDir ? -1 : 1;
            const left = key(a), right = key(b);
            const order = left < right ? -1 : left > right ? 1 : a.relativePath.localeCompare(b.relativePath);
            return descending ? -order : order;
        });
        entries = sorted;
        matches.clear();
        for (const entry of sorted) matches.append({fileName:entry.fileName, fileUrl:entry.fileUrl, fileIsDir:entry.fileIsDir, fileSize:entry.fileSize, fileModified:new Date(entry.fileModified)});
    }
    onSortByChanged: applyEntries(entries)
    onReverseChanged: applyEntries(entries)
    ListModel { id: matches }
    Timer {
        id: debounce
        interval: 200
        onTriggered: {
            if (worker.running) { restart(); return; }
            worker.generation = root.generation;
            worker.command = [Qt.resolvedUrl("../../scripts/file-search").toString().replace("file://", ""), JSON.stringify({folder:root.folder, query:root.query, hidden:root.hidden, sortBy:root.sortBy, reverse:root.reverse})];
            worker.running = true;
        }
    }
    Process {
        id: worker
        property int generation: -1
        stdout: StdioCollector {
            onStreamFinished: {
                if (worker.generation !== root.generation) return;
                try {
                    const data = JSON.parse(text);
                    root.applyEntries(data.entries);
                    root.error = data.error || ""; root.truncated = data.truncated; root.skipped = data.skipped;

                } catch (error) { root.error = "Could not read search results."; }
            }
        }
        onExited: (code, status) => { if (generation === root.generation && code !== 0) root.error = "File search could not finish."; }
    }
}
