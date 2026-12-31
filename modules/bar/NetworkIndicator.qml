import QtQuick
import Quickshell.Networking
import Quickshell.Io
import "../../components" as UI

UI.MaterialIcon {
    id: root
    readonly property bool hovered: hover.hovered
    property var primary: ({available: false})
    readonly property var connectedDevices: Networking.devices.values.filter(device => device.connected)
    readonly property var fallbackDevice: connectedDevices.find(device => device.type === DeviceType.Wired)
        ?? connectedDevices.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property string connectionKind: primary.available ? primary.kind
        : !fallbackDevice ? "none" : fallbackDevice.type === DeviceType.Wired ? "ethernet" : "wifi"
    readonly property bool connected: primary.available ? primary.connected : fallbackDevice !== null
    readonly property var wifiDevice: connectionKind === "wifi" ? connectedDevices.find(
        device => device.type === DeviceType.Wifi && device.name === primary.interface)
        ?? connectedDevices.find(device => device.type === DeviceType.Wifi) ?? null : null
    readonly property var activeNetwork: wifiDevice
        ? wifiDevice.networks.values.find(network => network.connected) ?? null : null
    readonly property real strength: activeNetwork ? Math.max(0, Math.min(1, activeNetwork.signalStrength)) : 0
    readonly property string connectionLabel: !connected ? "No network connection"
        : connectionKind === "wifi" ? "Wi-Fi" : primary.available ? primary.label : "Ethernet"
    readonly property string description: !connected ? connectionLabel
        : connectionKind === "wifi" && activeNetwork
            ? `Wi-Fi connected to ${activeNetwork.name}, ${Math.round(strength * 100)}% signal`
            : connectionLabel + " connected" + (primary.name ? " · " + primary.name : "")

    function refresh() {
        if (!query.running) query.running = true;
        else refreshDelay.restart();
    }
    Component.onCompleted: refresh()
    icon: {
        if (!connected) return "signal_wifi_off";
        if (connectionKind !== "wifi") return primary.available ? primary.icon : "settings_ethernet";
        if (!activeNetwork) return "wifi";
        if (strength < 0.25) return "network_wifi_1_bar";
        if (strength < 0.5) return "network_wifi_2_bar";
        if (strength < 0.75) return "network_wifi_3_bar";
        return "wifi";
    }
    opacity: connected ? 1 : 0.5
    Accessible.role: Accessible.StaticText
    Accessible.name: description

    Process {
        id: query
        command: [Qt.resolvedUrl("../../scripts/network-status").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.primary = JSON.parse(text); }
                catch (error) { root.primary = {available: false}; }
            }
        }
        onExited: (code, status) => { if (code !== 0) root.primary = {available: false}; }
    }
    Process {
        id: monitor
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: data => refreshDelay.restart() }
        onExited: monitorRetry.restart()
    }
    Timer { id: refreshDelay; interval: 200; onTriggered: root.refresh() }
    Timer { id: monitorRetry; interval: 15000; onTriggered: monitor.running = true }
    Timer { interval: 15000; running: true; repeat: true; onTriggered: root.refresh() }
    Connections { target: Networking; function onConnectivityChanged() { refreshDelay.restart(); } }
    HoverHandler { id: hover; blocking: false }
    StyledToolTip { topBar: true; visible: hover.hovered; text: root.description }
}
