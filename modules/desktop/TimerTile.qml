import QtQuick
import "../.."
import "../../components" as UI

// A running timer: the time left over a fill that drains as it counts down.
// Click to pause or carry on; the cross cancels it.
Rectangle {
    id: root
    property var timer: ({})
    readonly property int secondsLeft: Timers.remaining(timer)
    readonly property bool paused: !timer.endsAt
    readonly property real fraction: timer.length > 0 ? secondsLeft / timer.length : 0
    objectName: "timerTile"
    radius: Math.min(width / 2, Units.md.sys.shape.corner.extraLarge)
    color: UI.Theme.surfaceContainerHighest
    clip: true
    Accessible.role: Accessible.Button
    Accessible.name: Timers.label(timer.length ?? 0) + " timer, " + Timers.clock(secondsLeft) + " left" + (paused ? ", paused" : "")
    Accessible.onPressAction: Timers.toggle(timer.id)

    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial
    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    scale: area.pressed ? 0.95 : 1
    Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }

    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * root.fraction
        radius: Math.min(root.radius, height / 2)
        Behavior on height { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
        color: root.paused ? UI.Theme.secondaryContainer : UI.Theme.primaryContainer
        Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    }
    Column {
        anchors.centerIn: parent
        spacing: Units.dp(2)
        UI.TypeText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Timers.clock(root.secondsLeft)
            typescale: Typography.emphasized.title.large
            color: UI.Theme.onSurface
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Units.dp(2)
            UI.MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                icon: root.paused ? "play_arrow" : "pause"
                fill: 1
                iconSize: Units.dp(16)
                color: UI.Theme.onSurfaceVariant
            }
            UI.TypeText {
                anchors.verticalCenter: parent.verticalCenter
                text: Timers.label(root.timer.length ?? 0)
                typescale: Typography.label.medium
                color: UI.Theme.onSurfaceVariant
            }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Timers.toggle(root.timer.id)
    }
    Rectangle {
        objectName: "timerCancel"
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: Units.dp(6) }
        width: Units.dp(24); height: width; radius: width / 2
        color: cancelArea.containsMouse ? UI.Theme.surfaceContainerLowest : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
        Accessible.role: Accessible.Button
        Accessible.name: "Cancel timer"
        Accessible.onPressAction: Timers.cancel(root.timer.id)
        UI.MaterialIcon { anchors.centerIn: parent; icon: "close"; iconSize: Units.dp(16); color: UI.Theme.onSurfaceVariant }
        MouseArea {
            id: cancelArea
            anchors { fill: parent; margins: -Units.dp(4) }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Timers.cancel(root.timer.id)
        }
    }
}
