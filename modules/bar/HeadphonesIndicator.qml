import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../.."
import "../../components" as UI

Item {
    id: root
    property color foregroundColor: Colors.lightBackground
    property var devices: Bluetooth.devices.values
    readonly property var device: devices.find(device => device.connected
        && /pixel\s*buds/i.test(device.name + " " + device.deviceName)) ?? null
    readonly property bool hovered: hover.hovered
    readonly property bool connected: device !== null
    readonly property var webApp: DesktopEntries.byId("chrome-ckdjfcfapbgminighllemapmpdlpihia-Default")
    function openWebApp() {
        if (webApp) webApp.execute();
        else Quickshell.execDetached(["gio", "launch", Quickshell.env("HOME")
            + "/.local/share/applications/chrome-ckdjfcfapbgminighllemapmpdlpihia-Default.desktop"]);
    }
    readonly property string tooltipText: !device ? "" : device.name + " · "
        + (device.batteryAvailable ? Math.round(device.battery * 100) + "% battery" : "Connected")
    visible: implicitWidth > 0
    implicitWidth: connected ? Units.md.sys.shape.corner.largeIncreased : 0
    clip: true
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }
    implicitHeight: Units.md.sys.shape.corner.largeIncreased

    UI.MaterialIcon {
        layer.enabled: true
        layer.effect: TopBarElevation {}
        anchors.centerIn: parent
        width: Units.trayIconSize
        height: width
        icon: "headphones"
        iconSize: Units.trayIconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: root.connected ? 1 : 0
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        color: root.foregroundColor
    }
    activeFocusOnTab: root.connected
    Keys.onReturnPressed: root.openWebApp()
    Keys.onSpacePressed: root.openWebApp()
    Accessible.role: Accessible.Button
    Accessible.name: root.tooltipText
    Accessible.onPressAction: root.openWebApp()
    MouseArea {
        anchors.fill: parent
        enabled: root.connected
        cursorShape: Qt.PointingHandCursor
        onClicked: root.openWebApp()
    }
    HoverHandler { id: hover; blocking: false }
    StyledToolTip {
        topBar: true
        visible: root.visible && hover.hovered
        text: root.tooltipText
    }
}
