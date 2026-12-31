pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Photos for the lock screensaver from LockScreenStyle's album link and folder,
// via scripts/screensaver-photos. The album is re-synced every few hours.
Scope {
    id: root
    property var photos: []
    property string status: ""
    readonly property bool available: photos.length > 0
    readonly property bool syncing: syncer.running
    property int syncInterval: 6 * 60 * 60 * 1000
    readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("scripts/screensaver-photos").toString().replace(/^file:\/\//, ""))
    readonly property var sourceArguments: ["--album", LockScreenStyle.screensaverAlbum, "--folder", LockScreenStyle.screensaverFolder]

    function refresh() {
        if (lister.running) { pendingList = true; return; }
        lister.command = ["python3", scriptPath, "list"].concat(sourceArguments);
        lister.running = true;
    }
    function sync() {
        if (syncer.running) { pendingSync = true; return; }
        status = LockScreenStyle.screensaverAlbum ? "Syncing album…" : "";
        syncer.command = ["python3", scriptPath, "sync"].concat(sourceArguments);
        syncer.running = true;
    }
    property bool pendingList: false
    property bool pendingSync: false
    onSourceArgumentsChanged: settle.restart()
    Component.onCompleted: settle.restart()
    Timer {
        id: settle
        interval: 1000
        onTriggered: { root.refresh(); root.sync(); }
    }
    Timer {
        interval: root.syncInterval
        running: true
        repeat: true
        onTriggered: root.sync()
    }

    // A shuffled queue, so every photo is shown before any repeats.
    property var queue: []
    function portrait(photo) { return photo.height > photo.width; }
    function take(predicate) {
        if (!photos.length) return null;
        let index = queue.findIndex(predicate);
        if (index < 0) {
            const shuffled = photos.slice();
            for (let i = shuffled.length - 1; i > 0; i--) {
                const j = Math.floor(Math.random() * (i + 1));
                [shuffled[i], shuffled[j]] = [shuffled[j], shuffled[i]];
            }
            queue = shuffled;
            index = queue.findIndex(predicate);
            if (index < 0) return null;
        }
        const next = queue.slice();
        const photo = next.splice(index, 1)[0];
        queue = next;
        return photo;
    }
    // Any photos, landscape or portrait.
    function pick(count) {
        const picked = [];
        for (let i = 0; i < count; i++) {
            const photo = take(candidate => !picked.some(other => other.source === candidate.source));
            if (photo) picked.push(photo);
        }
        return picked;
    }
    // One landscape photo, or two portrait photos side by side.
    function next() {
        const first = take(() => true);
        if (!first || !portrait(first)) return first ? [first] : [];
        const second = take(photo => portrait(photo) && photo.source !== first.source);
        return second ? [first, second] : [first];
    }

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    root.photos = result.photos || [];
                    root.queue = [];
                } catch (error) { console.warn("ScreensaverPhotos:", error); }
            }
        }
        onExited: if (root.pendingList) { root.pendingList = false; root.refresh(); }
    }
    Process {
        id: syncer
        stderr: StdioCollector { onStreamFinished: root.status = text.trim() }
        onExited: {
            root.refresh();
            if (root.pendingSync) { root.pendingSync = false; root.sync(); }
        }
    }
    IpcHandler {
        target: "screensaverPhotos"
        function sync(): void { root.sync(); }
        function count(): int { return root.photos.length; }
        function status(): string {
            return JSON.stringify({album: LockScreenStyle.screensaverAlbum, folder: LockScreenStyle.screensaverFolder,
                photos: root.photos.length, syncing: root.syncing, status: root.status});
        }
    }
}
