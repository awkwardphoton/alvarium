import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import "../.."
import "../../components" as UI
import "../bar" as Bar

// Battery levels of this computer and its devices: UPower's, such as a mouse on
// a receiver, and connected Bluetooth devices that report a battery. Short and
// wide, the devices sit side by side; with height to spare they stack with
// their names.
Rectangle {
    id: root
    property int columns: 2
    property int rows: 2
    // Stands in for the live devices, for tests.
    property var sample: null
    readonly property var devices: sample ?? live()
    readonly property real padding: Spacing.space200
    readonly property real gap: Units.dp(4)
    radius: DesktopStyle.cardRadius
    color: Qt.rgba(UI.Theme.surfaceContainerLowest.r, UI.Theme.surfaceContainerLowest.g, UI.Theme.surfaceContainerLowest.b, 0.92)
    Accessible.role: Accessible.Grouping
    Accessible.name: devices.length ? "Battery levels" : "Battery levels, no devices"

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }

    readonly property var typeIcons: ({
        [UPowerDeviceType.Mouse]: "mouse", [UPowerDeviceType.Keyboard]: "keyboard", [UPowerDeviceType.Touchpad]: "touchpad_mouse",
        [UPowerDeviceType.Headset]: "headset_mic", [UPowerDeviceType.Headphones]: "headphones", [UPowerDeviceType.Speakers]: "speaker",
        [UPowerDeviceType.Phone]: "smartphone", [UPowerDeviceType.Tablet]: "tablet", [UPowerDeviceType.GamingInput]: "stadia_controller",
        [UPowerDeviceType.Pen]: "stylus", [UPowerDeviceType.Wearable]: "watch", [UPowerDeviceType.Computer]: "computer"
    })
    // Bluetooth reports freedesktop icon names.
    function bluetoothIcon(name) {
        if (/headset/.test(name)) return "headphones";
        if (/mouse/.test(name)) return "mouse";
        if (/keyboard/.test(name)) return "keyboard";
        if (/gaming|joystick/.test(name)) return "stadia_controller";
        if (/phone/.test(name)) return "smartphone";
        if (/audio|speaker/.test(name)) return "speaker";
        return "bluetooth";
    }
    function live() {
        const found = [];
        for (const device of UPower.devices.values) {
            if (!device.ready || device.type === UPowerDeviceType.LinePower) continue;
            if (!device.isLaptopBattery && (!device.isPresent && device.percentage <= 0)) continue;
            found.push({
                key: "upower:" + device.nativePath,
                name: device.isLaptopBattery ? "This computer" : device.model || UPowerDeviceType.toString(device.type),
                icon: device.isLaptopBattery ? "laptop" : typeIcons[device.type] ?? "battery_full",
                level: device.percentage,
                charging: device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.FullyCharged
                    || device.state === UPowerDeviceState.PendingCharge,
                laptop: device.isLaptopBattery
            });
        }
        // A device on both lists, like a Bluetooth mouse UPower also reads, counts once.
        const names = found.map(device => device.name.toLowerCase());
        for (const device of Bluetooth.devices.values) {
            if (!device.connected || !device.batteryAvailable) continue;
            const name = device.name || device.deviceName;
            if (names.some(known => known === name.toLowerCase())) continue;
            found.push({key: "bluetooth:" + device.address, name: name, icon: bluetoothIcon(device.icon), level: device.battery, charging: false, laptop: false});
        }
        return found.sort((a, b) => b.laptop - a.laptop || a.name.localeCompare(b.name));
    }
    readonly property var byKey: {
        const map = {};
        for (const device of devices) map[device.key] = device;
        return map;
    }
    // Only a change in which devices there are rebuilds the tiles; levels update in place.
    readonly property string keyList: devices.map(device => device.key).join("\n")
    readonly property var keys: keyList ? keyList.split("\n") : []

    // As many tiles stacked as fit at a comfortable height, then more side by side.
    readonly property real innerWidth: width - 2 * padding
    readonly property real innerHeight: height - 2 * padding
    readonly property int fitRows: Math.max(1, Math.floor((innerHeight + gap) / (Units.dp(40) + gap)))
    readonly property int gridColumns: Math.max(1, Math.ceil(keys.length / fitRows))
    readonly property int gridRows: Math.max(1, Math.ceil(keys.length / gridColumns))
    readonly property real tileWidth: (innerWidth - (gridColumns - 1) * gap) / gridColumns
    readonly property real tileHeight: (innerHeight - (gridRows - 1) * gap) / gridRows

    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial
    Repeater {
        model: root.keys
        delegate: BatteryTile {
            id: tile
            required property string modelData
            required property int index
            device: root.byKey[modelData] ?? ({})
            showName: root.tileWidth >= Units.dp(150)
            x: root.padding + (index % root.gridColumns) * (root.tileWidth + root.gap)
            y: root.padding + Math.floor(index / root.gridColumns) * (root.tileHeight + root.gap)
            width: root.tileWidth
            height: root.tileHeight
            Behavior on x { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
            Behavior on y { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
            Behavior on width { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
            Behavior on height { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
        }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - Units.dp(24)
        spacing: Units.dp(4)
        visible: root.keys.length === 0
        UI.MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.height >= Units.dp(120)
            icon: "battery_unknown"
            iconSize: Units.dp(32)
            color: UI.Theme.onSurfaceVariant
        }
        UI.TypeText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "No devices with a battery"
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
    }
}
