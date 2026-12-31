pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property bool selecting: false
    readonly property string cacheDirectory: decodeURIComponent(
        Qt.resolvedUrl(".cache/").toString().replace(/^file:\/\//, ""))
    FileView {
        id: selectionFile
        path: root.cacheDirectory + "screenshot-selection.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const state = JSON.parse(text());
                root.selecting = state.selecting === true && state.expiresAt > Date.now();
                // All panels receive selectingChanged before acknowledging it.
                selectionAck.setText(JSON.stringify({request: state.request,
                    selecting: root.selecting}));
            } catch (error) { root.selecting = false; }
        }
        onLoadFailed: root.selecting = false
    }
    FileView {
        id: selectionAck
        path: root.cacheDirectory + "screenshot-selection-ack.json"
        printErrors: false
        blockWrites: true
    }
    IpcHandler {
        target: "screenshot"
        function beginRegion(): void { root.selecting = true; }
        function endRegion(): void { root.selecting = false; }
    }
}
