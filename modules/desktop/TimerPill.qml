import QtQuick
import "../.."
import "../../components" as UI

// A rounded button in the timers widget: a preset length, or an icon.
Rectangle {
    id: root
    property string text: ""
    property string symbol: ""
    property string name: text
    property bool accent: false
    property real iconSize: Units.dp(28)
    signal clicked()
    radius: Math.min(width, height) / 2
    color: accent ? UI.Theme.primaryContainer : UI.Theme.surfaceContainerHighest
    opacity: enabled ? 1 : 0.5
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: root.clicked()

    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial
    scale: area.pressed ? 0.94 : 1
    Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }
    // Hover lightens the button a touch.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.accent ? UI.Theme.onPrimaryContainer : UI.Theme.onSurface
        opacity: area.containsMouse ? StateLayer.hovered : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
    }
    UI.TypeText {
        anchors.centerIn: parent
        visible: root.text !== ""
        text: root.text
        typescale: Typography.title.large
        color: root.accent ? UI.Theme.onPrimaryContainer : UI.Theme.onSurface
    }
    UI.MaterialIcon {
        anchors.centerIn: parent
        visible: root.symbol !== ""
        icon: root.symbol
        iconSize: root.iconSize
        color: root.accent ? UI.Theme.onPrimaryContainer : UI.Theme.onSurface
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
