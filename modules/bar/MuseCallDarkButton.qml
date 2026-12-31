import QtQuick
import "../.."
import "../../components" as UI

// A round button for the Muse video call's dark control bar.
Rectangle {
    id: root
    property string symbol
    property string accessibleName
    property bool checked: false
    signal clicked()
    implicitWidth: Units.dp(56)
    implicitHeight: Units.dp(56)
    radius: checked ? Units.dp(16) : height / 2
    color: checked ? "white" : Qt.rgba(1, 1, 1, area.containsMouse ? 0.22 : 0.14)
    opacity: enabled ? 1 : 0.38
    scale: area.pressed ? 0.94 : 1
    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3) } }
    Behavior on radius { NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3) } }
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    UI.MaterialIcon { anchors.centerIn: parent; icon: root.symbol; iconSize: Units.dp(24); color: root.checked ? "#202124" : "white" }
    MouseArea { id: area; anchors.fill: parent; enabled: root.enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
