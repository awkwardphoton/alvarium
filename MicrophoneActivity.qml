pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Scope {
    id: root
    readonly property var captureNodes: Pipewire.nodes.values.filter(node => node.type === PwNodeType.AudioInStream)
    readonly property var captureLinks: Pipewire.links.values.filter(link =>
        link.target && captureNodes.includes(link.target))
    // Registry removal signals can run while PipeWire is destroying objects.
    // Change subscriptions on the next event-loop turn, using fresh objects.
    PwObjectTracker { id: captureTracker; objects: [] }
    function updateTracking() {
        captureTracker.objects = root.captureNodes.concat(root.captureLinks);
    }
    onCaptureNodesChanged: Qt.callLater(updateTracking)
    onCaptureLinksChanged: Qt.callLater(updateTracking)
    Component.onCompleted: Qt.callLater(updateTracking)
    // A running capture link must originate at a source, not a speaker monitor.
    readonly property var activeNodes: captureNodes.filter(node => captureLinks.some(link =>
        link.target === node && link.state === PwLinkState.Active && link.source && !link.source.isSink))
    readonly property bool active: activeNodes.length > 0
    property var clients: []
    readonly property var appIds: Array.from(new Set(activeNodes.map(node => {
        const p = node.properties ?? ({});
        const client = clients.find(c => String(c.pid) === String(p["application.process.id"]));
        return client?.class || p["application.id"] || p["application.process.binary"] || p["application.name"] || node.name;
    })))
    readonly property string activeProcessIds: activeNodes.map(node =>
        String(node.properties?.["application.process.id"] ?? node.id)).sort().join(",")
    onActiveProcessIdsChanged: {
        if (activeProcessIds) clientDebounce.restart();
        else { clientDebounce.stop(); clients = []; }
    }
    Timer {
        id: clientDebounce
        interval: 100
        onTriggered: if (!clientQuery.running) clientQuery.running = true
    }
    Process {
        id: clientQuery
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.activeProcessIds) return;
                try { root.clients = JSON.parse(text); } catch (_) { root.clients = []; }
            }
        }
    }
}
