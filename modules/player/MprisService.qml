import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    required property string serviceName
    required property string identity
    required property string desktopEntry
    property var state: ({})
    property bool ready: false
    signal command(string name, var value)
    onStateChanged: if (!publishDelay.running) publishDelay.start()
    function publish() { if (ready && bridge.running) bridge.write(JSON.stringify(state) + "\n"); }
    Process {
        id: bridge
        running: true
        stdinEnabled: true
        command: [Qt.resolvedUrl("../../scripts/mpris-bridge").toString().replace("file://", ""), root.serviceName, root.identity, root.desktopEntry]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const message = JSON.parse(line);
                    if (message.event === "ready") { root.ready = true; root.publish(); }
                    else if (message.command) root.command(message.command, message.value);
                } catch (error) { console.warn("MPRIS bridge:", error); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("MPRIS:", text.trim()) }
        onExited: { root.ready = false; retry.start(); }
    }
    Timer { id: publishDelay; interval: 50; onTriggered: root.publish() }
    Timer { id: retry; interval: 3000; onTriggered: bridge.running = true }
}
