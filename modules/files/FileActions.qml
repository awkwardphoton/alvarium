import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property bool busy: worker.running
    signal finished(string operation, var request, var result)
    function run(operation, request) {
        if (busy) return false;
        worker.operation = operation; worker.request = request;
        worker.command = [Qt.resolvedUrl("../../scripts/file-actions").toString().replace("file://", ""), operation, JSON.stringify(request)];
        worker.running = true;
        return true;
    }
    Process {
        id: worker
        property string operation: ""
        property var request: ({})
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.finished(worker.operation, worker.request, JSON.parse(text)); }
                catch (error) { root.finished(worker.operation, worker.request, {ok:false,error:"Could not read the file operation response."}); }
            }
        }
        onExited: (code, status) => { if (code !== 0) root.finished(operation, request, {ok:false,error:"File operation failed to finish."}); }
    }
}
