import QtQuick
import "../.."
import "../../components" as UI

// The red hang-up pill of the Muse call screen; Close once the call is over.
Rectangle {
    id: root
    property bool active: true
    property bool compact: false
    signal clicked()
    implicitWidth: compact ? Units.dp(88) : Units.dp(112)
    implicitHeight: compact ? Units.dp(56) : Units.dp(56)
    radius: height / 2
    color: active ? (area.pressed ? Qt.darker(Colors.error, 1.15) : Colors.error) : Colors.secondaryContainer
    scale: area.pressed ? 0.96 : 1
    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3) } }
    Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    Accessible.role: Accessible.Button
    Accessible.name: active ? "Hang up" : "Close"
    UI.MaterialIcon {
        anchors.centerIn: parent
        icon: root.active ? "call_end" : "close"
        iconSize: Units.dp(28)
        color: root.active ? Colors.onError : Colors.onSecondaryContainer
    }
    MouseArea { id: area; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
