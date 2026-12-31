pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property var devices: []
    property bool available: false
    property string error: ""
    property string message: ""
    property string pendingAction: ""
    property int pendingFileCount: 0
    signal feedback(string text)
    function notify(text) { message=text; feedback(text); }
    readonly property bool busy: action.running
    readonly property int connectedCount: devices.filter(d => d.paired && d.online).length
    function request(name, id, files) {
        if (busy) return;
        message = "";
        pendingAction=name; pendingFileCount=(files ?? []).length;
        action.command = [Qt.resolvedUrl("scripts/kde-connect").toString().replace("file://", ""), JSON.stringify({action:name, id:id ?? "", files:files ?? []})];
        action.running = true;
    }
    Process {
        id: watch
        command: [Qt.resolvedUrl("scripts/kde-connect").toString().replace("file://", ""), "watch"]
        running: true
        stdout: SplitParser { onRead: line => {
            try { const result=JSON.parse(line); root.devices=result.devices; root.available=result.available; root.error=result.error; } catch(e) { console.warn("KDE Connect: invalid status response"); }
        } }
        onExited: { root.available=false; root.devices=[]; restart.restart(); }
    }
    Timer { id:restart; interval:5000; onTriggered:watch.running=true }
    Process {
        id: action
        stdout: SplitParser { onRead: line => {
            try {
                const result=JSON.parse(line);
                let text=result.message;
                if(result.ok) {
                    if(root.pendingAction==="share") text="Sent " + root.pendingFileCount + (root.pendingFileCount===1 ? " file" : " files") + " to KDE Connect for transfer.";
                    else if(root.pendingAction==="ring") text="Find phone request sent.";
                    else if(root.pendingAction==="pair") text="Pairing request sent. Confirm it on your device.";
                    else if(root.pendingAction==="refresh") text="Searching for devices…";
                }
                root.notify(text);
            } catch(e) { root.notify("The request could not be completed."); }
        } }
    }
}
