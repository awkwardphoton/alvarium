import QtQuick
import "../.."

// The top bar's sign that the magic pointer is out: its cursor, left of the
// bell. Click it to turn the mode off.
Item {
    id: root
    property color hoverColor: Units.systemIconsHoverColor
    readonly property bool shown: MagicPointerState.active
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    width: shown ? Units.trayIconSize + Units.systemIconsPadding * 2 : 0
    height: parent.height
    clip: true
    Behavior on width {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Units.trayIconSize + Units.systemIconsPadding * 2
        height: Units.systemIconsBackgroundHeight
        radius: height / 2
        color: root.hoverColor
        opacity: pointer.containsMouse ? 0.25 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort2) } }
    }
    Image {
        objectName: "magicPointerIndicator"
        x: Units.systemIconsPadding
        anchors.verticalCenter: parent.verticalCenter
        width: Units.trayIconSize
        height: width
        source: Qt.resolvedUrl("../../assets/cursor/arrow-magic.svg")
        sourceSize: Qt.size(width * 2, height * 2)
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.shown
        hoverEnabled: true
        onClicked: MagicPointerState.cancel()
    }
    StyledToolTip {
        visible: pointer.containsMouse
        text: "Magic pointer · wiggle to point at something · click to turn off"
    }
    Accessible.role: Accessible.Button
    Accessible.name: "Magic pointer mode is on. Turn it off"
    Accessible.onPressAction: MagicPointerState.cancel()
}
