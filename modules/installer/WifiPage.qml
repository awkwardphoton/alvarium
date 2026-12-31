pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import "../.."
import "../../components" as UI

// The Alvarium ISO's network step: Arch and the Alvarium packages are downloaded
// while installing, so this computer needs to be online. A cable just works;
// Wi-Fi networks are listed here, strongest first.
ScrollPage {
    id: root
    property var installer
    readonly property var devices: Networking.devices.values || []
    readonly property var wifi: devices.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(device => device.type === DeviceType.Wired && device.connected) ?? null
    readonly property bool online: !!wired || devices.some(device => device.connected)
    readonly property var networks: wifi ? (wifi.networks.values || []).filter(network => network.name)
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    // The network whose password field is open.
    property string asking: ""
    property string failure: ""

    function strengthIcon(network) {
        const strength = Math.max(0, Math.min(1, network.signalStrength));
        return strength > 0.75 ? "signal_wifi_4_bar" : strength > 0.5 ? "network_wifi_3_bar" : strength > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar";
    }
    function secured(network) { return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe; }
    function choose(network) {
        failure = "";
        if (network.connected) { network.disconnect(); return; }
        if (network.known || !secured(network)) { network.connect(); asking = ""; return; }
        asking = asking === network.name ? "" : network.name;
    }

    Binding {
        when: root.visible && !!root.wifi
        target: root.wifi
        property: "scannerEnabled"
        value: true
        restoreMode: Binding.RestoreValue
    }

    icon: "wifi"
    art: "wifi"
    title: "Internet"
    subtitle: "Arch Linux and the Alvarium packages are downloaded while installing, so connect to the internet. A network cable works without setting anything up."

    UI.Card {
        Layout.fillWidth: true
        visible: root.online
        color: UI.Theme.primaryContainer
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon { icon: root.wired ? "lan" : "wifi"; color: UI.Theme.onPrimaryContainer }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.wired ? "Connected with a network cable." : "Connected. Press Next to go on."
                typescale: Typography.body.large
                color: UI.Theme.onPrimaryContainer
                wrapMode: Text.Wrap
            }
        }
    }

    UI.Card {
        Layout.fillWidth: true
        visible: !root.wifi && !root.online
        color: UI.Theme.surfaceContainerHigh
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon { icon: "wifi_off"; color: UI.Theme.onSurfaceVariant }
            UI.TypeText {
                Layout.fillWidth: true
                text: "No Wi-Fi was found on this computer. Plug in a network cable to go on."
                typescale: Typography.body.large
                wrapMode: Text.Wrap
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: !!root.wifi
        UI.SettingsRow {
            title: "Wi-Fi"
            description: !Networking.wifiHardwareEnabled ? "Switched off by a hardware switch or key" : Networking.wifiEnabled ? "On" : "Off"
            UI.Switch {
                checked: Networking.wifiEnabled
                enabled: Networking.wifiHardwareEnabled
                onToggled: Networking.wifiEnabled = checked
            }
        }
    }

    UI.TypeText {
        Layout.fillWidth: true
        visible: root.failure.length > 0
        text: root.failure
        typescale: Typography.body.large
        color: UI.Theme.error
        wrapMode: Text.Wrap
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: !!root.wifi && Networking.wifiEnabled
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.networks.length === 0
            text: "Looking for networks…"
            typescale: Typography.body.large
            color: UI.Theme.onSurfaceVariant
        }
        Repeater {
            model: root.networks
            ColumnLayout {
                id: entry
                required property var modelData
                readonly property bool asking: root.asking === modelData.name
                Layout.fillWidth: true
                spacing: Units.dp(8)
                Connections {
                    target: entry.modelData
                    function onConnectionFailed(reason) {
                        root.failure = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout
                            ? "Could not join " + entry.modelData.name + ". Check the password and try again."
                            : "Could not join " + entry.modelData.name + ".";
                        if (root.secured(entry.modelData)) { entry.modelData.forget(); root.asking = entry.modelData.name; }
                    }
                    function onConnectedChanged() { if (entry.modelData.connected) { root.asking = ""; root.failure = ""; } }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Units.dp(16)
                    UI.MaterialIcon { icon: root.strengthIcon(entry.modelData); color: entry.modelData.connected ? UI.Theme.primary : UI.Theme.onSurfaceVariant }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Units.dp(2)
                        UI.TypeText { Layout.fillWidth: true; text: entry.modelData.name; typescale: Typography.body.large; elide: Text.ElideRight }
                        UI.TypeText {
                            Layout.fillWidth: true
                            text: entry.modelData.connected ? "Connected" : entry.modelData.stateChanging ? "Connecting…"
                                : entry.modelData.known ? "Saved" : root.secured(entry.modelData) ? "Needs a password" : "Open"
                            typescale: Typography.body.medium
                            color: entry.modelData.connected ? UI.Theme.primary : UI.Theme.onSurfaceVariant
                        }
                    }
                    UI.MaterialIcon { visible: root.secured(entry.modelData); icon: "lock"; iconSize: Units.dp(18); color: UI.Theme.onSurfaceVariant }
                    UI.LoadingIndicator { visible: entry.modelData.stateChanging; size: Units.dp(24) }
                    UI.Button {
                        variant: entry.modelData.connected ? "outlined" : "tonal"
                        text: entry.modelData.connected ? "Disconnect" : "Connect"
                        enabled: !entry.modelData.stateChanging
                        onClicked: root.choose(entry.modelData)
                    }
                }
                UI.Reveal {
                    Layout.fillWidth: true
                    Layout.preferredHeight: shown ? implicitHeight : 0
                    Behavior on Layout.preferredHeight { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
                    implicitHeight: passwordRow.implicitHeight
                    shown: entry.asking
                    RowLayout {
                        id: passwordRow
                        width: parent.width
                        spacing: Units.dp(12)
                        UI.TextField {
                            id: password
                            Layout.fillWidth: true
                            label: "Password for " + entry.modelData.name
                            echoMode: TextInput.Password
                            onAccepted: join.clicked()
                            onVisibleChanged: if (visible && entry.asking) forceActiveFocus()
                        }
                        UI.Button {
                            id: join
                            variant: "filled"
                            text: "Join"
                            enabled: password.text.length >= 8
                            onClicked: { root.failure = ""; entry.modelData.connectWithPsk(password.text); password.text = ""; }
                        }
                    }
                }
            }
        }
    }
}
