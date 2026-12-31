pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../.."
import "../../components" as UI

// The Alvarium ISO's first step: pair a Bluetooth mouse or keyboard, so the rest
// of the install can be done with it. Scans while the page is shown.
ScrollPage {
    id: root
    property var installer
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: !!adapter && adapter.enabled
    // Named devices: connected first, then paired, then the rest by name.
    readonly property var devices: (Bluetooth.devices.values || [])
        .filter(device => device.connected || device.paired || (device.name && device.name !== device.address.replace(/:/g, "-")))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))

    function symbol(device) {
        const icon = device.icon || "";
        if (icon.indexOf("mouse") >= 0) return "mouse";
        if (icon.indexOf("keyboard") >= 0) return "keyboard";
        if (icon.indexOf("gaming") >= 0) return "sports_esports";
        if (icon.indexOf("tablet") >= 0) return "stylus";
        if (icon.indexOf("headset") >= 0 || icon.indexOf("headphone") >= 0 || icon.indexOf("audio") >= 0) return "headphones";
        if (icon.indexOf("phone") >= 0) return "smartphone";
        return "bluetooth";
    }
    function status(device) {
        if (device.pairing) return "Pairing…";
        if (device.state === BluetoothDeviceState.Connecting) return "Connecting…";
        if (device.connected) return "Connected";
        if (device.paired) return "Paired";
        return "Not paired";
    }
    function use(device) {
        if (device.connected) { device.disconnect(); return; }
        // Trusted devices reconnect by themselves, such as after a restart.
        device.trusted = true;
        if (device.paired) device.connect();
        else device.pair();
    }

    // Scan only while this page is shown.
    Binding {
        when: root.visible && root.powered
        target: root.adapter
        property: "discovering"
        value: true
        restoreMode: Binding.RestoreValue
    }

    icon: "bluetooth"
    art: "bluetooth"
    title: "Bluetooth"
    subtitle: "Connect a Bluetooth mouse or keyboard now if you use one. Put it in pairing mode and choose it below. You can skip this step."

    UI.Card {
        Layout.fillWidth: true
        visible: !root.adapter
        color: UI.Theme.surfaceContainerHigh
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon { icon: "bluetooth_disabled"; color: UI.Theme.onSurfaceVariant }
            UI.TypeText {
                Layout.fillWidth: true
                text: "This computer has no Bluetooth, or it is switched off in the firmware. Press Next to go on."
                typescale: Typography.body.large
                wrapMode: Text.Wrap
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: !!root.adapter
        UI.SettingsRow {
            title: "Bluetooth"
            description: root.powered ? (root.adapter.discovering ? "Looking for devices…" : "On") : "Off"
            UI.LoadingIndicator {
                visible: root.powered && root.adapter.discovering
                size: Units.dp(24)
            }
            UI.Switch {
                objectName: "installerBluetoothSwitch"
                checked: root.powered
                onToggled: if (root.adapter) root.adapter.enabled = checked
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        visible: root.powered
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.devices.length === 0
            text: "No devices yet. Make sure yours is in pairing mode and close by."
            typescale: Typography.body.large
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
        Repeater {
            model: root.devices
            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: Units.dp(16)
                // Connect as soon as pairing finishes.
                Connections {
                    target: row.modelData
                    function onPairedChanged() { if (row.modelData.paired && !row.modelData.connected) row.modelData.connect(); }
                }
                UI.MaterialIcon { icon: root.symbol(row.modelData); color: row.modelData.connected ? UI.Theme.primary : UI.Theme.onSurfaceVariant }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Units.dp(2)
                    UI.TypeText { Layout.fillWidth: true; text: row.modelData.name; typescale: Typography.body.large; elide: Text.ElideRight }
                    UI.TypeText {
                        Layout.fillWidth: true
                        text: root.status(row.modelData) + (row.modelData.batteryAvailable ? " · " + Math.round(row.modelData.battery * 100) + "%" : "")
                        typescale: Typography.body.medium
                        color: row.modelData.connected ? UI.Theme.primary : UI.Theme.onSurfaceVariant
                    }
                }
                UI.LoadingIndicator {
                    visible: row.modelData.pairing || row.modelData.state === BluetoothDeviceState.Connecting
                    size: Units.dp(24)
                }
                UI.Button {
                    variant: row.modelData.connected ? "outlined" : "tonal"
                    text: row.modelData.connected ? "Disconnect" : row.modelData.paired ? "Connect" : "Pair"
                    enabled: !row.modelData.pairing
                    onClicked: root.use(row.modelData)
                }
            }
        }
    }
}
