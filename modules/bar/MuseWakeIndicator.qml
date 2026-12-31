import QtQuick
import "../.."
import "../../components" as UI

// The top bar's sign that "Hey Muse" is listening (MuseCall.waiting), by
// the magic pointer's. Click it to stop listening.
Item {
    id: root
    property color hoverColor: Units.systemIconsHoverColor
    property color iconColor: Colors.onSurface
    readonly property bool shown: MuseCall.waiting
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
        opacity: area.containsMouse ? 0.25 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort2) } }
    }
    UI.MaterialIcon {
        objectName: "museWakeIndicator"
        x: Units.systemIconsPadding
        anchors.verticalCenter: parent.verticalCenter
        width: Units.trayIconSize
        height: width
        icon: "hearing"
        iconSize: Units.trayIconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.iconColor
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.shown
        hoverEnabled: true
        onClicked: Assistant.museWakeWord = false
    }
    StyledToolTip {
        visible: area.containsMouse
        text: "Listening for “Hey Muse” on this computer · click to stop"
    }
    Accessible.role: Accessible.Button
    Accessible.name: "Hey Muse is listening. Stop listening"
    Accessible.onPressAction: Assistant.museWakeWord = false
}
