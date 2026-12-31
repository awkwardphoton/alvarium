import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.Slider {
    id: root
    implicitWidth: Theme.controlWidth
    implicitHeight: Theme.controlHeight
    leftPadding: Spacing.space125
    rightPadding: Spacing.space125
    opacity: enabled ? 1 : Theme.disabledOpacity
    background: Rectangle {
        x: root.leftPadding
        y: root.topPadding + (root.availableHeight - height) / 2
        width: root.availableWidth
        height: Units.dp(6)
        radius: height / 2
        color: Theme.secondaryContainer
        Rectangle {
            x: root.mirrored ? parent.width - width : 0
            width: root.position * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.primary
        }
    }
    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: root.topPadding + (root.availableHeight - height) / 2
        width: Units.dp(20)
        height: width
        radius: width / 2
        color: Theme.primary
        FocusRing { targetRadius: parent.radius; shown: root.visualFocus }
        Rectangle {
            anchors.centerIn: parent
            width: Units.dp(36)
            height: width
            radius: width / 2
            color: Theme.primary
            opacity: root.pressed ? StateLayer.dragged : root.hovered ? StateLayer.hovered : 0
            Behavior on opacity {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
    }
}
