import QtQuick
import "../.."
import "../../components" as UI

// A light icon button over the media card's artwork, filled while `active`.
Item {
    id: root
    property string symbol: ""
    property string name: ""
    property bool active: false
    property color color: "white"
    signal clicked()
    implicitWidth: Units.dp(36)
    implicitHeight: Units.dp(36)
    opacity: enabled ? 1 : 0.5
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: root.clicked()

    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.color
        opacity: root.active ? 0.3 : area.containsMouse ? 0.16 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
    }
    UI.MaterialIcon {
        anchors.centerIn: parent
        icon: root.symbol
        iconSize: Units.dp(22)
        fill: root.active ? 1 : 0
        color: root.color
        scale: area.pressed ? 0.85 : 1
        Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
