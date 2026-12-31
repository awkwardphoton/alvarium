import QtQuick
import "../.."
import "../../components" as UI

// One emoji in the picker's grid: hover or the keyboard highlights it, a click
// picks it.
Rectangle {
    id: root
    property var entry: []
    property bool current: false
    signal activated()
    signal hovered()
    radius: Units.md.sys.shape.corner.medium
    color: current ? UI.Theme.secondaryContainer : area.containsMouse ? UI.Theme.surfaceContainerHigh : "transparent"
    Accessible.role: Accessible.Button
    Accessible.name: (entry[1] ?? "") + ", copy"
    Accessible.onPressAction: root.activated()
    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3) } }
    Text {
        anchors.centerIn: parent
        text: root.entry[0] ?? ""
        font.family: "Noto Color Emoji"
        font.pixelSize: Units.dp(28)
        scale: area.pressed ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onContainsMouseChanged: if (containsMouse) root.hovered()
        onClicked: root.activated()
    }
}
